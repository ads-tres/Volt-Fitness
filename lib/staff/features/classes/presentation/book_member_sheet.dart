import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/utils/ethiopian_phone.dart';
import '../../../core/desk_settings.dart';
import '../../../core/paged_list.dart';
import '../../class_passes/presentation/sell_class_pass_sheet.dart';
import '../../desk/data/member_search.dart';
import '../../desk/data/new_member_repository.dart';
import '../data/desk_classes_repository.dart';
import '../domain/desk_class.dart';
import '../../../../core/design/widgets/sheet.dart';

/// Finds a member and books them on [groupClass], or puts them on its
/// waiting list when it is full. Their new place, or null when nobody was
/// booked.
Future<DeskPlace?> showBookMemberSheet(BuildContext context, DeskClass groupClass) {
  ScaffoldMessenger.of(context).removeCurrentSnackBar();
  return showAppSheet<DeskPlace>(context, builder: (context) => _BookMemberSheet(classId: groupClass.id));
}

class _BookMemberSheet extends ConsumerStatefulWidget {
  const _BookMemberSheet({required this.classId});

  final int classId;

  @override
  ConsumerState<_BookMemberSheet> createState() => _BookMemberSheetState();
}

class _BookMemberSheetState extends ConsumerState<_BookMemberSheet> {
  final _search = TextEditingController();
  var _typed = '';
  Timer? _debounce;
  int? _booking;

  /// Why the API wouldn't book a member. When it is about the member and
  /// not the class, a class pass may be what they need.
  ({int memberId, String message, bool aboutMember})? _refused;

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

  Future<void> _book(DeskMember member) async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    FocusScope.of(context).unfocus();
    setState(() {
      _booking = member.id;
      _refused = null;
    });
    try {
      final booked = await ref.read(deskClassProvider(widget.classId).notifier).book(member.id);
      navigator.pop(booked.placeOf(member.id));
    } on Failure catch (failure) {
      if (!mounted) return;
      setState(() {
        _booking = null;
        _refused = (
          memberId: member.id,
          message: refusalMessage(l10n, failure),
          aboutMember: failure is ValidationFailure && failure.fieldErrors.containsKey('member_id'),
        );
      });
    }
  }

  /// Sells the pass, takes the money, then books the class it was for.
  Future<void> _sellPass(DeskMember member, DeskClass groupClass) async {
    final sold = await showSellClassPassSheet(context, (
      id: member.id,
      name: member.name,
      phone: member.phone,
    ), forClassType: groupClass.typeId);
    if (sold && mounted) await _book(member);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final groupClass = ref.watch(deskClassProvider(widget.classId)).value;
    final results = ref.watch(memberSearchProvider(_typed));
    if (groupClass == null) return const SizedBox.shrink();
    return SheetFrame(
      title: l10n.deskClassBookTitle(groupClass.name),
      children: [
        Text(
          groupClass.isFull ? l10n.deskClassBookFull : l10n.deskClassBookBody,
          style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 16),
        FieldLabel(
          l10n.deskSearchMembers,
          child: TextField(
            key: const Key('book-search'),
            controller: _search,
            autofocus: true,
            enabled: _booking == null,
            onChanged: _onTyped,
            decoration: InputDecoration(prefixIcon: const Icon(VoltIcons.search)),
          ),
        ),
        const SizedBox(height: 8),
        ...switch (results) {
          AsyncData(value: []) when _typed.trim().length >= 2 => [
            Text(l10n.deskNoMembersFound, style: textTheme.bodyMedium),
          ],
          AsyncData(:final value) => [for (final member in value) _result(member, groupClass)],
          AsyncError(:final error) => [
            LoadFailedCard(
              failure: error is Failure ? error : const UnexpectedFailure(),
              onRetry: () => ref.invalidate(memberSearchProvider(_typed)),
            ),
          ],
          _ => const [listLoading],
        },
      ],
    );
  }

  Widget _result(DeskMember member, DeskClass groupClass) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final already = groupClass.placeOf(member.id) != null;
    final refused = _refused?.memberId == member.id ? _refused : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TileLine(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(member.name),
            subtitle: Text(
              [
                EthiopianPhone.format(member.phone),
                if (already) l10n.deskClassAlreadyIn else ?member.planName,
              ].join(' · '),
            ),
            trailing: already
                ? const Icon(VoltIcons.check)
                : _booking == member.id
                ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.4))
                : FilledButton(
                    key: Key('book-${member.id}'),
                    // The theme's buttons are full width; this one sits in a row.
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 40)),
                    onPressed: _booking == null ? () => _book(member) : null,
                    child: Text(l10n.deskClassBook),
                  ),
          ),
        ),
        if (refused != null) ...[
          Text(refused.message, style: textTheme.bodyMedium?.copyWith(color: AppColors.attention)),
          if (refused.aboutMember &&
              ref.watch(deskRolesProvider).maySell &&
              ref.watch(deskPackageProvider).starts(DeskFeature.classes))
            PrimaryButton(
              key: Key('sell-pass-${member.id}'),
              label: l10n.deskSellClassPass,
              icon: VoltIcons.ticket,
              tone: ButtonTone.quiet,
              compact: true,
              onPressed: () => _sellPass(member, groupClass),
            ),
        ],
      ],
    );
  }
}
