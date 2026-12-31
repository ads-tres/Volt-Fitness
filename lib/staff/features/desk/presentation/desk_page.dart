import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/design/widgets/member_photo.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/utils/ethiopian_phone.dart';
import '../../../app/staff_routes.dart';
import '../../../core/desk_settings.dart';
import '../../leads/presentation/lead_form_sheet.dart';
import '../../memberships/presentation/membership_sheet.dart';
import '../../payments/presentation/take_payment_sheet.dart';
import '../../plans/presentation/sell_plan_sheet.dart';
import '../../scan/data/check_in_repository.dart';
import '../../scan/data/scan_outbox.dart';
import '../../scan/presentation/check_in_result.dart';
import '../../scan/presentation/desk_app_bar.dart';
import '../../scan/presentation/scan_page.dart';
import '../../shop/presentation/sell_products_sheet.dart';
import '../data/member_search.dart';
import '../data/new_member_repository.dart';
import 'member_photo_sheet.dart';
import 'new_member_sheet.dart';
import 'welcome_member_sheet.dart';

/// Checking in a member without their phone: find them by name or phone,
/// then tap to check them in at the desk's branch. The same rules apply as
/// at the scanner, and the same answer fills the screen.
class DeskPage extends ConsumerStatefulWidget {
  const DeskPage({super.key});

  @override
  ConsumerState<DeskPage> createState() => _DeskPageState();
}

class _DeskPageState extends ConsumerState<DeskPage> {
  final _search = TextEditingController();
  var _typed = '';
  Timer? _debounce;
  int? _checkingIn;

  /// Whose actions are out, of several found.
  int? _open;

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _onTyped(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _typed = text);
    });
  }

  Future<void> _checkIn(DeskMember member) async {
    setState(() => _checkingIn = member.id);
    try {
      final checkIn = await ref.read(checkInRepositoryProvider).atDesk(member.id);
      unawaited(ref.read(scanOutboxProvider.notifier).flush());
      if (!mounted) return;
      setState(() => _checkingIn = null);
      final navigator = Navigator.of(context);
      final hide = Timer(ScanPage.resultShownFor, () {
        if (navigator.canPop()) navigator.pop();
      });
      var takePayment = false;
      var renew = false;
      var endFreeze = false;
      var openMember = false;
      await showGeneralDialog<void>(
        context: context,
        pageBuilder: (context, _, _) => CheckInResultView(
          checkIn: checkIn,
          onDone: () => Navigator.of(context).pop(),
          onTakePayment: () {
            takePayment = true;
            Navigator.of(context).pop();
          },
          onRenew: ref.read(deskRolesProvider).maySell
              ? () {
                  renew = true;
                  Navigator.of(context).pop();
                }
              : null,
          onOpenMember: () {
            openMember = true;
            Navigator.of(context).pop();
          },
          onEndFreeze: ref.read(deskRolesProvider).mayFreeze
              ? () {
                  endFreeze = true;
                  Navigator.of(context).pop();
                }
              : null,
        ),
      );
      hide.cancel();
      if (openMember && mounted) await _openMember(member.id);
      if (endFreeze && mounted) {
        await showMembershipSheet(context, (
          id: member.id,
          name: member.name,
          phone: member.phone,
        ), onChanged: () => ref.invalidate(memberSearchProvider(_typed)));
      }
      if (renew && mounted) {
        await showSellPlanSheet(
          context,
          (id: member.id, name: member.name, phone: member.phone),
          currentPlanName: member.planName,
          onSold: () => ref.invalidate(memberSearchProvider(_typed)),
        );
      }
      if (takePayment && mounted) {
        await showTakePaymentSheet(
          context,
          (id: member.id, name: member.name, phone: member.phone),
          payFor: checkIn.late.firstOrNull?.payFor,
          onPaid: () => ref.invalidate(memberSearchProvider(_typed)),
        );
      }
    } on Failure catch (failure) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failureMessage(context.l10n, failure))));
      }
    } finally {
      if (mounted) setState(() => _checkingIn = null);
    }
  }

  /// Shows [text] in search at once, without waiting for the debounce.
  void _searchFor(String text) {
    _debounce?.cancel();
    _search.text = text;
    setState(() => _typed = text);
  }

  /// Opens the member's page, and shows what changed there on return.
  Future<void> _openMember(int memberId) async {
    await context.push(StaffRoutes.member(memberId));
    if (mounted) ref.invalidate(memberSearchProvider(_typed));
  }

  Future<void> _addMember() async {
    final outcome = await showNewMemberSheet(context, typed: _search.text);
    if (outcome == null || !mounted) return;
    if (outcome.findPhone case final phone?) {
      _searchFor(phone);
      return;
    }
    final member = outcome.added!;
    _searchFor(member.name);
    await welcomeNewMember(context, member, onChanged: () => ref.invalidate(memberSearchProvider(_typed)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final results = ref.watch(memberSearchProvider(_typed));
    final roles = ref.watch(deskRolesProvider);
    final mayAdd = roles.mayAddMembers;
    final mayAddLead = roles.mayWorkWithLeads && ref.watch(deskPackageProvider).starts(DeskFeature.leads);
    return Scaffold(
      appBar: const DeskAppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          TextField(
            controller: _search,
            autofocus: true,
            onChanged: _onTyped,
            decoration: InputDecoration(
              hintText: l10n.deskSearchMembers,
              prefixIcon: const Icon(VoltIcons.search, size: 22),
            ),
          ),
          if (mayAdd || mayAddLead) ...[
            const SizedBox(height: 14),
            Row(
              spacing: 8,
              children: [
                if (mayAdd)
                  Expanded(
                    child: PrimaryButton(
                      key: const Key('add-member'),
                      label: l10n.deskAddMember,
                      icon: VoltIcons.plus,
                      tone: ButtonTone.second,
                      compact: true,
                      onPressed: _addMember,
                    ),
                  ),
                if (mayAddLead)
                  Expanded(
                    child: PrimaryButton(
                      key: const Key('add-lead'),
                      label: l10n.leadAdd,
                      icon: VoltIcons.lead,
                      tone: ButtonTone.quiet,
                      compact: true,
                      onPressed: () => unawaited(addLead(context, typed: _search.text)),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          switch (results) {
            AsyncData(value: []) when _typed.trim().length >= 2 => EmptyNote(l10n.deskNoMembersFound),
            AsyncData(value: []) => EmptyNote(l10n.deskSearchHint),
            AsyncData(:final value) => Column(
              children: [
                for (final member in value)
                  _MemberRow(
                    member: member,
                    // Only one found is the one meant.
                    isOpen: value.length == 1 || _open == member.id,
                    // Again, or when only one was found: their page.
                    onTap: () => value.length == 1 || _open == member.id
                        ? _openMember(member.id)
                        : setState(() => _open = member.id),
                    isCheckingIn: _checkingIn == member.id,
                    onCheckIn: _checkingIn == null ? () => _checkIn(member) : null,
                    onOpenPage: () => _openMember(member.id),
                    onChanged: () => ref.invalidate(memberSearchProvider(_typed)),
                  ),
              ],
            ),
            AsyncError(:final error) => LoadFailedCard(
              failure: error is Failure ? error : const UnexpectedFailure(),
              onRetry: () => ref.invalidate(memberSearchProvider(_typed)),
            ),
            _ => const LoadingNote(),
          },
        ],
      ),
    );
  }
}

/// A member found: a button to check them in, and once tapped, what else the
/// desk may do for them. Tapped again it opens their page.
class _MemberRow extends ConsumerWidget {
  const _MemberRow({
    required this.member,
    required this.isOpen,
    required this.onTap,
    required this.isCheckingIn,
    required this.onCheckIn,
    required this.onOpenPage,
    required this.onChanged,
  });

  final DeskMember member;
  final bool isOpen;
  final VoidCallback onTap;
  final bool isCheckingIn;
  final VoidCallback? onCheckIn;
  final VoidCallback onOpenPage;

  /// Something about them changed: their plan, what they owe or their photo.
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final roles = ref.watch(deskRolesProvider);
    final owed = switch (member.balanceDue) {
      final owed? when owed.amountMinor > 0 => owed.format(ref.watch(languageCodeProvider)),
      _ => null,
    };
    final PayingMember paying = (id: member.id, name: member.name, phone: member.phone);

    Widget action(String key, IconData icon, String label, VoidCallback onPressed) => PrimaryButton(
      key: Key('$key-${member.id}'),
      icon: icon,
      label: label,
      tone: ButtonTone.quiet,
      compact: true,
      onPressed: onPressed,
    );
    final actions = [
      if (owed != null)
        action(
          'take-payment',
          VoltIcons.cash,
          l10n.deskTakePayment,
          () => showTakePaymentSheet(context, paying, onPaid: onChanged),
        ),
      if (roles.maySell)
        action(
          'sell-plan',
          VoltIcons.card,
          l10n.deskSellPlan,
          () => showSellPlanSheet(context, paying, currentPlanName: member.planName, onSold: onChanged),
        ),
      action('open-member', VoltIcons.person, l10n.memberOpenPage, onOpenPage),
      if (roles.maySeePayments && ref.watch(deskPackageProvider).starts(DeskFeature.shop))
        action(
          'sell-products',
          VoltIcons.bag,
          l10n.shopSell,
          () => unawaited(sellProducts(context, member: paying, onSold: onChanged)),
        ),
      if (roles.mayFreeze)
        action(
          'membership',
          VoltIcons.freeze,
          l10n.deskMembershipAction,
          () => showMembershipSheet(context, paying, onChanged: onChanged),
        ),
    ];

    return LineRow(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Semantics(
                button: true,
                label: l10n.deskMemberPhoto(member.name),
                excludeSemantics: true,
                child: InkWell(
                  key: Key('member-photo-${member.id}'),
                  customBorder: const CircleBorder(),
                  onTap: () => showMemberPhotoSheet(context, member, onChanged: onChanged),
                  child: MemberPhoto(
                    url: member.photoUrl,
                    size: 46,
                    fallback: Initials(name: member.name, size: 46),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Semantics(
                  button: true,
                  expanded: isOpen,
                  child: InkWell(
                    key: Key('member-${member.id}'),
                    onTap: onTap,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(member.name, style: textTheme.titleMedium),
                        Text(EthiopianPhone.format(member.phone), style: textTheme.bodySmall),
                        if (member.planName case final plan?) Text(plan, style: textTheme.bodySmall),
                        if (owed != null)
                          Text(l10n.deskOwes(owed), style: textTheme.bodySmall?.copyWith(color: AppColors.attention)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              PrimaryButton(label: l10n.deskCheckIn, compact: true, isLoading: isCheckingIn, onPressed: onCheckIn),
            ],
          ),
          if (isOpen) ...[const SizedBox(height: 14), PairGrid(children: actions)],
        ],
      ),
    );
  }
}
