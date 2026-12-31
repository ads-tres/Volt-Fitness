import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/money/money.dart';
import '../../../../core/time/date_text.dart';
import '../../../core/form_sheet.dart';
import '../../../core/paged_list.dart';
import '../../../core/sale_price.dart';
import '../../desk/data/new_member_repository.dart';
import '../../payments/data/desk_payments_repository.dart';
import '../../payments/presentation/take_payment_sheet.dart';
import '../../plans/data/desk_plans_repository.dart';
import '../../plans/presentation/sell_plan_sheet.dart';
import '../data/desk_memberships_repository.dart';
import 'give_back_sheet.dart';

/// Changes [membership] to another plan, then takes what is left to pay, or
/// records what is given back. [onChanged] runs after each.
Future<void> changePlan(
  BuildContext context,
  PayingMember member,
  DeskMembership membership, {
  required VoidCallback onChanged,
}) async {
  final made = await showFormSheet<_Made>(context, _ChangePlanSheet(member: member, membership: membership));
  if (made == null) return;
  onChanged();
  if (!context.mounted) return;
  final (:sold, :toGiveBack) = made;
  final dates = ProviderScope.containerOf(context, listen: false).read(dateTextProvider);
  final done = context.l10n.deskChangeDone(sold.planName, dates.date(sold.endsOn));
  if (sold.balanceDue.amountMinor > 0) {
    await showTakePaymentSheet(context, member, onPaid: onChanged, payFor: (DueKind.membership, sold.id), note: done);
    return;
  }
  final givenBack =
      toGiveBack.amountMinor > 0 &&
      await giveMoneyBack(
        context,
        memberName: member.name,
        membershipId: membership.id,
        planName: membership.planName,
        left: toGiveBack,
        onDone: onChanged,
      );
  if (givenBack || !context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(done)));
}

typedef _Made = ({SoldMembership sold, Money toGiveBack});

class _ChangePlanSheet extends ConsumerStatefulWidget {
  const _ChangePlanSheet({required this.member, required this.membership});

  final PayingMember member;
  final DeskMembership membership;

  @override
  ConsumerState<_ChangePlanSheet> createState() => _ChangePlanSheetState();
}

class _ChangePlanSheetState extends ConsumerState<_ChangePlanSheet> {
  final _price = SalePriceEntry();
  Timer? _debounce;
  int? _planId;

  /// What the change comes to with what is chosen now; null while it isn't
  /// known, and then it can't be made.
  PlanChangeQuote? _quote;

  /// Counts the sums asked for, so a slow answer to an earlier one is
  /// dropped.
  var _asked = 0;
  var _isAsking = false;
  var _saving = false;
  Map<String, List<String>> _fieldErrors = const {};
  String? _error;

  @override
  void dispose() {
    _debounce?.cancel();
    _price.dispose();
    super.dispose();
  }

  void _choose(int planId) {
    _debounce?.cancel();
    _planId = planId;
    unawaited(_ask());
  }

  /// The price is being typed: ask once it stops.
  void _onPriceTyped() {
    _debounce?.cancel();
    setState(() {
      _quote = null;
      _fieldErrors = const {};
      _error = null;
      _asked++;
      _isAsking = _planId != null;
    });
    if (_planId == null) return;
    _debounce = Timer(const Duration(milliseconds: 600), () => unawaited(_ask()));
  }

  void _refused(Failure failure) {
    final fields = failure is ValidationFailure ? failure.fieldErrors : const <String, List<String>>{};
    _fieldErrors = fields;
    // The price's refusals show under their own fields.
    _error = fields.keys.any(SalePriceEntry.fields.contains) ? null : refusalMessage(context.l10n, failure);
  }

  Future<void> _ask() async {
    final asked = ++_asked;
    setState(() {
      _quote = null;
      _fieldErrors = const {};
      _error = null;
      _isAsking = true;
    });
    try {
      final quote = await ref
          .read(deskMembershipsRepositoryProvider)
          .quoteChange(
            widget.membership.id,
            _planId!,
            promoCode: _price.promoCode.text,
            discount: _price.discount.text,
            discountReason: _price.discountReason.text,
          );
      if (!mounted || asked != _asked) return;
      setState(() {
        _quote = quote;
        _isAsking = false;
      });
    } on Failure catch (failure) {
      if (!mounted || asked != _asked) return;
      setState(() {
        _isAsking = false;
        _refused(failure);
      });
    }
  }

  Future<void> _change(PlanChangeQuote quote) async {
    final navigator = Navigator.of(context);
    setState(() {
      _saving = true;
      _fieldErrors = const {};
      _error = null;
    });
    try {
      final sold = await ref
          .read(deskMembershipsRepositoryProvider)
          .changePlan(
            widget.membership.id,
            _planId!,
            promoCode: _price.promoCode.text,
            discount: _price.discount.text,
            discountReason: _price.discountReason.text,
          );
      navigator.pop((sold: sold, toGiveBack: quote.toGiveBack));
    } on Failure catch (failure) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _refused(failure);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final membership = widget.membership;
    final quote = _quote;
    return FormSheet(
      name: 'plan-change',
      title: l10n.deskChangePlanTitle(widget.member.name),
      body: l10n.deskChangePlanBody(membership.planName, ref.watch(dateTextProvider).date(membership.endsOn)),
      saveLabel: l10n.deskChangePlan,
      isSaving: _saving,
      onSave: quote != null && quote.mayMake ? () => _change(quote) : null,
      error: _error,
      children: switch (ref.watch(deskPlansProvider)) {
        AsyncData(:final value) => switch ([
          for (final plan in value)
            if (plan.id != membership.planId) plan,
        ]) {
          [] => [Text(l10n.deskChangeNone, style: textTheme.bodyMedium)],
          final plans => [
            Text(l10n.deskNewPlan, style: textTheme.titleSmall),
            const SizedBox(height: 8),
            for (final plan in plans)
              SaleChoice(
                key: Key('change-to-${plan.id}'),
                name: plan.name,
                details: [
                  deskPlanLength(l10n, plan),
                  if (plan.branches.isNotEmpty) plan.branches.map((branch) => branch.name).join(', '),
                ].join(' · '),
                price: plan.price,
                selected: plan.id == _planId,
                onTap: _saving ? null : () => _choose(plan.id),
              ),
            const SizedBox(height: 8),
            SalePriceFields(
              entry: _price,
              enabled: !_saving,
              mayDiscount: ref.watch(deskRolesProvider).mayCancel,
              errors: _fieldErrors,
              onChanged: _onPriceTyped,
            ),
            if (_isAsking) listLoading,
            if (quote != null) ...[
              const SizedBox(height: 20),
              Text(l10n.deskChangeComesTo, style: textTheme.titleSmall),
              const SizedBox(height: 8),
              _QuoteSummary(quote: quote, oldPlanName: membership.planName),
            ],
          ],
        },
        AsyncError(:final error) => [
          LoadFailedCard(
            failure: error is Failure ? error : const UnexpectedFailure(),
            onRetry: () => ref.invalidate(deskPlansProvider),
          ),
        ],
        _ => const [listLoading],
      },
    );
  }
}

/// What a change comes to, line by line, to tell the member before making it.
class _QuoteSummary extends ConsumerWidget {
  const _QuoteSummary({required this.quote, required this.oldPlanName});

  final PlanChangeQuote quote;
  final String oldPlanName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final languageCode = ref.watch(languageCodeProvider);
    String format(Money money) => money.format(languageCode);

    Widget row(String label, String value, {String? detail, bool strong = false, Color? color}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: strong ? textTheme.titleSmall : textTheme.bodyMedium),
                if (detail != null) Text(detail, style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(value, style: (strong ? textTheme.titleMedium : textTheme.bodyMedium)?.copyWith(color: color)),
        ],
      ),
    );

    return Column(
      key: const Key('plan-change-quote'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row(
          l10n.deskChangeUnused(oldPlanName),
          format(quote.unusedValue),
          detail: [
            l10n.deskChangeUnusedDays(quote.unusedDaysLeft, quote.unusedDays),
            if ((quote.visits, quote.visitsLeft) case (final visits?, final left?))
              l10n.deskChangeUnusedVisits(left, visits),
          ].join(' · '),
        ),
        const Divider(height: 20, color: AppColors.line),
        row(quote.planName, format(quote.price), detail: '${dates.date(quote.startsOn)} – ${dates.date(quote.endsOn)}'),
        if (quote.credit.amountMinor > 0) row(l10n.deskChangeCredit, '− ${format(quote.credit)}'),
        row(l10n.deskChangeToPay, format(quote.toPay), strong: true),
        if (quote.toGiveBack.amountMinor > 0)
          row(l10n.deskChangeToGiveBack, format(quote.toGiveBack), strong: true, color: AppColors.attention),
        if (quote.stillOwed.amountMinor > 0) row(l10n.deskChangeStillOwed(oldPlanName), format(quote.stillOwed)),
        for (final note in [
          if (quote.membershipsMoved > 0) l10n.deskChangeQueued(quote.membershipsMoved),
          if (quote.placesLost.isNotEmpty) l10n.deskChangePlacesLost,
          for (final place in quote.placesLost)
            '· ${place.className}, ${dates.weekdayDate(place.startsAt.date)}, ${dates.time(place.startsAt.wallClock)}, '
                '${place.branchName}',
        ])
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(note, style: textTheme.bodySmall),
          ),
        if (!quote.mayMake)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(l10n.deskChangeNeedsManager, style: textTheme.bodyMedium?.copyWith(color: AppColors.attention)),
          ),
      ],
    );
  }
}
