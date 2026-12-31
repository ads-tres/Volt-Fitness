import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/end_row.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/money/money.dart';
import '../../../app/staff_routes.dart';
import '../../../core/page_bar.dart';
import '../../desk/data/new_member_repository.dart';
import '../data/cash_counts_repository.dart';
import '../data/drawer_repository.dart';
import 'hand_over_sheet.dart';
import 'pay_from_drawer_sheet.dart';

/// The staff member's cash drawer at each branch: what it should hold, cash
/// paid out of it or handed over, and closing its count (the API's ADR
/// 0046, 0067 and 0070). Counts are listed; owners and managers check them.
class CashPage extends ConsumerStatefulWidget {
  const CashPage({super.key});

  @override
  ConsumerState<CashPage> createState() => _CashPageState();
}

class _CashPageState extends ConsumerState<CashPage> {
  var _onlyToCheck = false;

  void _reload() => reloadCash(ref.invalidate);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final roles = ref.watch(deskRolesProvider);
    final expected = ref.watch(expectedCashProvider);
    final counts = ref.watch(cashCountsProvider(_onlyToCheck));
    return Scaffold(
      appBar: PageBar(title: l10n.cashTitle),
      body: RefreshIndicator(
        onRefresh: () async => _reload(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            // Not loaded, it is left out: the message about it says so too.
            if (ref.watch(handoversToConfirmProvider).value case final count? when count > 0) ...[
              NoticeBlock(
                icon: VoltIcons.cash,
                title: l10n.cashToConfirm(count),
                action: PrimaryButton(
                  key: const Key('handovers-to-confirm'),
                  label: l10n.seeAll,
                  tone: ButtonTone.second,
                  compact: true,
                  onPressed: () => unawaited(context.push(StaffRoutes.cashHandovers)),
                ),
              ),
              const SizedBox(height: 18),
            ],
            switch (expected) {
              AsyncData(value: final branches) => Column(
                spacing: AppSpace.section,
                children: [
                  for (final branch in branches)
                    _Drawer(
                      key: Key('close-${branch.branchId}'),
                      expected: branch,
                      showBranch: branches.length > 1,
                      onClosed: _reload,
                    ),
                ],
              ),
              AsyncError(:final error) => LoadFailedCard(
                failure: error is Failure ? error : const UnexpectedFailure(),
                onRetry: () => ref.invalidate(expectedCashProvider),
              ),
              _ => const LoadingNote(),
            },
            const SizedBox(height: AppSpace.section),
            SectionHeader(l10n.cashCountsTitle, space: roles.mayCheckCash ? 12 : 4),
            if (roles.mayCheckCash) ...[
              SegmentBar<bool>(
                name: 'counts',
                options: [(false, l10n.cashAll), (true, l10n.cashToCheck)],
                selected: _onlyToCheck,
                onSelected: (onlyToCheck) => setState(() => _onlyToCheck = onlyToCheck),
              ),
              const SizedBox(height: 4),
            ],
            switch (counts) {
              AsyncData(value: []) => EmptyNote(l10n.cashNoCounts),
              AsyncData(value: final list) => Column(
                children: [
                  for (final count in list)
                    _CountTile(
                      count: count,
                      showStaff: roles.maySeeEveryonesCash,
                      mayCheck: roles.mayCheckCash,
                      onChecked: _reload,
                    ),
                ],
              ),
              AsyncError(:final error) => LoadFailedCard(
                failure: error is Failure ? error : const UnexpectedFailure(),
                onRetry: () => ref.invalidate(cashCountsProvider),
              ),
              _ => const LoadingNote(),
            },
            const SizedBox(height: 22),
            SettingRow(
              key: const Key('cash-handovers'),
              icon: VoltIcons.handOver,
              label: l10n.cashHandovers,
              lineAbove: true,
              onTap: () => unawaited(context.push(StaffRoutes.cashHandovers)),
            ),
            SettingRow(
              key: const Key('cash-spent'),
              icon: VoltIcons.bag,
              label: l10n.cashSpent,
              onTap: () => unawaited(context.push(StaffRoutes.cashSpent)),
            ),
          ],
        ),
      ),
    );
  }
}

/// "50.00 ETB short", "20.00 ETB over" or "Matches".
String _differenceText(BuildContext context, Money difference, String languageCode) {
  final l10n = context.l10n;
  final amount = Money(difference.amountMinor.abs(), difference.currency).format(languageCode);
  return switch (difference.amountMinor) {
    0 => l10n.cashMatches,
    < 0 => l10n.cashShort(amount),
    _ => l10n.cashOver(amount),
  };
}

/// One branch's drawer: what the staff member should have, and their count.
class _Drawer extends ConsumerStatefulWidget {
  const _Drawer({super.key, required this.expected, required this.showBranch, required this.onClosed});

  final ExpectedCash expected;

  /// For staff with a drawer at more than one.
  final bool showBranch;
  final VoidCallback onClosed;

  @override
  ConsumerState<_Drawer> createState() => _DrawerState();
}

class _DrawerState extends ConsumerState<_Drawer> {
  final _counted = TextEditingController();
  final _note = TextEditingController();
  var _closing = false;
  Map<String, List<String>> _fieldErrors = const {};

  @override
  void dispose() {
    _counted.dispose();
    _note.dispose();
    super.dispose();
  }

  Money? get _typed {
    final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(_counted.text.trim().replaceAll(',', ''));
    if (match == null) return null;
    final minor = int.parse(match.group(1)!) * 100 + int.parse((match.group(2) ?? '0').padRight(2, '0'));
    return Money(minor, widget.expected.expected.currency);
  }

  Future<void> _close() async {
    final l10n = context.l10n;
    final languageCode = ref.read(languageCodeProvider);
    final messenger = ScaffoldMessenger.of(context);
    final counted = _typed;
    if (counted == null) {
      setState(
        () => _fieldErrors = {
          'counted': [l10n.payAmountInvalid],
        },
      );
      return;
    }
    setState(() {
      _closing = true;
      _fieldErrors = const {};
    });
    try {
      final count = await ref
          .read(cashCountsRepositoryProvider)
          .close(widget.expected.branchId, counted: counted, note: _note.text);
      if (!mounted) return;
      _counted.clear();
      _note.clear();
      setState(() => _closing = false);
      widget.onClosed();
      messenger
        ..removeCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              l10n.cashClosed(
                count.counted.format(languageCode),
                _differenceText(context, count.difference, languageCode),
              ),
            ),
          ),
        );
    } on ValidationFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _closing = false;
        _fieldErrors = failure.fieldErrors;
      });
    } on Failure catch (failure) {
      if (!mounted) return;
      setState(() {
        _closing = false;
        _fieldErrors = {
          'counted': [failureMessage(l10n, failure)],
        };
      });
    }
  }

  void _say(String message) {
    widget.onClosed();
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pay() async {
    final expense = await showPayFromDrawerSheet(context, widget.expected);
    if (expense == null || !mounted) return;
    _say(context.l10n.cashExpenseRecorded(expense.amount.format(ref.read(languageCodeProvider))));
  }

  Future<void> _handOver() async {
    final handover = await showHandOverSheet(context, widget.expected);
    if (handover == null || !mounted) return;
    final amount = handover.amount.format(ref.read(languageCodeProvider));
    _say(switch (handover.to) {
      final to? => context.l10n.cashHandOverDone(amount, to.name),
      null => context.l10n.cashBankDone(amount),
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    final drawer = widget.expected;
    final expected = drawer.expected;
    final typed = _typed;
    final difference = typed == null ? null : Money(typed.amountMinor - expected.amountMinor, expected.currency);
    final off = difference != null && difference.amountMinor != 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text([l10n.cashShouldHold, if (widget.showBranch) drawer.branchName].join(' · '), style: textTheme.bodySmall),
        const SizedBox(height: 2),
        BigAmount(
          key: Key('expected-${drawer.branchId}'),
          number: expected.number(languageCode),
          unit: expected.unit(languageCode),
        ),
        if (drawer.hasParts) ...[
          const SizedBox(height: 12),
          for (final (label, amount, sign) in [
            if (drawer.float.amountMinor != 0) (l10n.cashFloat, drawer.float, ''),
            (l10n.cashTaken, drawer.taken, drawer.taken.amountMinor < 0 ? '' : '+ '),
            if (drawer.paidOut.amountMinor != 0) (l10n.cashPaidOut, drawer.paidOut, '− '),
            if (drawer.handedOver.amountMinor != 0) (l10n.cashHandedOver, drawer.handedOver, '− '),
          ])
            DetailRow(label: label, value: '$sign${amount.format(languageCode)}'),
        ],
        const SizedBox(height: 14),
        PairGrid(
          children: [
            PrimaryButton(
              key: Key('pay-${drawer.branchId}'),
              label: l10n.cashPay,
              tone: ButtonTone.quiet,
              compact: true,
              onPressed: _closing ? null : _pay,
            ),
            PrimaryButton(
              key: Key('hand-over-${drawer.branchId}'),
              label: l10n.cashHandOver,
              tone: ButtonTone.quiet,
              compact: true,
              onPressed: _closing ? null : _handOver,
            ),
          ],
        ),
        const SizedBox(height: AppSpace.section),
        SectionHeader(l10n.cashCloseTitle, space: 2),
        Text(l10n.cashCloseBody, style: textTheme.bodySmall),
        const SizedBox(height: 14),
        FieldLabel(
          l10n.cashCounted,
          child: TextField(
            key: Key('counted-${drawer.branchId}'),
            controller: _counted,
            enabled: !_closing,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'))],
            onChanged: (_) => setState(() => _fieldErrors = const {}),
            decoration: InputDecoration(
              suffixText: expected.unit(languageCode),
              errorText: _fieldErrors['counted']?.firstOrNull,
              errorMaxLines: 3,
            ),
          ),
        ),
        if (difference != null) ...[
          const SizedBox(height: 8),
          StatusText(
            _differenceText(context, difference, languageCode),
            key: Key('difference-${drawer.branchId}'),
            icon: off ? VoltIcons.alert : VoltIcons.check,
            color: off ? AppColors.attention : AppColors.success,
          ),
        ],
        const SizedBox(height: 14),
        FieldLabel(
          off ? l10n.cashNoteNeeded : l10n.cashNote,
          child: TextField(
            key: Key('cash-note-${drawer.branchId}'),
            controller: _note,
            enabled: !_closing,
            maxLength: 1000,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() => _fieldErrors = const {}),
            decoration: InputDecoration(
              counterText: '',
              errorText: _fieldErrors['note']?.firstOrNull,
              errorMaxLines: 3,
            ),
          ),
        ),
        const SizedBox(height: 18),
        PrimaryButton(
          key: Key('close-cash-${drawer.branchId}'),
          label: l10n.cashClose,
          isLoading: _closing,
          onPressed: _close,
        ),
      ],
    );
  }
}

class _CountTile extends ConsumerWidget {
  const _CountTile({required this.count, required this.showStaff, required this.mayCheck, required this.onChecked});

  final CashCount count;
  final bool showStaff;
  final bool mayCheck;
  final VoidCallback onChecked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    final off = count.difference.amountMinor != 0;
    final when = DateFormat.MMMd(languageCode).add_Hm().format(count.closedAt.toLocal());
    final about = [
      l10n.cashCountedOf(count.counted.format(languageCode), count.expected.format(languageCode)),
      if ([count.float, count.paidOut, count.handedOver].any((part) => part.amountMinor != 0))
        l10n.cashCountParts(
          count.float.format(languageCode),
          count.paidOut.format(languageCode),
          count.handedOver.format(languageCode),
        ),
      ?count.note,
    ];
    return LineRow(
      key: Key('count-${count.id}'),
      onTap: mayCheck && !count.checked
          ? () async {
              final checked = await showDialog<bool>(
                context: context,
                builder: (context) => _CheckDialog(count: count),
              );
              if (checked == true) onChecked();
            }
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EndRow(
            start: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(showStaff ? count.staffName : when, style: textTheme.titleSmall),
                Text([if (showStaff) when, count.branchName].join(' · '), style: textTheme.bodySmall),
              ],
            ),
            end: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(count.counted.format(languageCode), textAlign: TextAlign.end, style: textTheme.titleSmall),
                StatusText(
                  _differenceText(context, count.difference, languageCode),
                  color: off ? AppColors.attention : AppColors.success,
                  textAlign: TextAlign.end,
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          for (final line in about) Text(line, style: textTheme.bodySmall),
          if (count.checked)
            StatusText.success(
              count.checkNote == null ? l10n.cashChecked : '${l10n.cashChecked}: ${count.checkNote}',
              icon: VoltIcons.check,
            ),
        ],
      ),
    );
  }
}

/// Marks a count checked, with an optional note; the API's refusal shows.
class _CheckDialog extends ConsumerStatefulWidget {
  const _CheckDialog({required this.count});

  final CashCount count;

  @override
  ConsumerState<_CheckDialog> createState() => _CheckDialogState();
}

class _CheckDialogState extends ConsumerState<_CheckDialog> {
  final _note = TextEditingController();
  var _checking = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    setState(() {
      _checking = true;
      _error = null;
    });
    try {
      await ref.read(cashCountsRepositoryProvider).check(widget.count.id, note: _note.text);
      navigator.pop(true);
    } on ValidationFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _error = failure.fieldErrors.values.firstOrNull?.firstOrNull ?? failureMessage(l10n, failure);
      });
    } on Failure catch (failure) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _error = failureMessage(l10n, failure);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      icon: const Icon(VoltIcons.checkCircle),
      title: Text(l10n.cashCheckTitle(widget.count.staffName)),
      content: FieldLabel(
        l10n.cashCheckNote,
        child: TextField(
          key: const Key('check-note'),
          controller: _note,
          enabled: !_checking,
          maxLength: 1000,
          decoration: InputDecoration(counterText: '', errorText: _error, errorMaxLines: 3),
        ),
      ),
      actions: [
        TextButton(onPressed: _checking ? null : () => Navigator.of(context).pop(false), child: Text(l10n.cancel)),
        FilledButton(
          key: const Key('confirm-check'),
          onPressed: _checking ? null : _check,
          child: Text(l10n.cashCheck),
        ),
      ],
    );
  }
}
