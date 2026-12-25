import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/money/money.dart';
import '../../../app/staff_routes.dart';
import '../../desk/data/new_member_repository.dart';
import '../../scan/presentation/check_in_result.dart';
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
    final textTheme = Theme.of(context).textTheme;
    final roles = ref.watch(deskRolesProvider);
    final expected = ref.watch(expectedCashProvider);
    final counts = ref.watch(cashCountsProvider(_onlyToCheck));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.cashTitle)),
      body: RefreshIndicator(
        onRefresh: () async => _reload(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            // Not loaded, it is left out: the message about it says so too.
            if (ref.watch(handoversToConfirmProvider).value case final count? when count > 0)
              Card(
                margin: const EdgeInsets.only(bottom: 16),
                color: AppColors.canvasTop,
                elevation: 0,
                child: ListTile(
                  key: const Key('handovers-to-confirm'),
                  leading: const Icon(Icons.payments_rounded),
                  title: Text(l10n.cashToConfirm(count)),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => unawaited(context.push(StaffRoutes.cashHandovers)),
                ),
              ),
            Text(l10n.cashCloseTitle, style: textTheme.titleMedium),
            Text(l10n.cashCloseBody, style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
            switch (expected) {
              AsyncData(value: final branches) => Column(
                children: [for (final branch in branches) _CloseCard(key: Key('close-${branch.branchId}'), expected: branch, onClosed: _reload)],
              ),
              AsyncError(:final error) => LoadFailedCard(
                failure: error is Failure ? error : const UnexpectedFailure(),
                onRetry: () => ref.invalidate(expectedCashProvider),
              ),
              _ => const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator(strokeWidth: 2.4))),
            },
            const SizedBox(height: 12),
            for (final (key, icon, label, route) in [
              ('cash-handovers', Icons.swap_horiz_rounded, l10n.cashHandovers, StaffRoutes.cashHandovers),
              ('cash-spent', Icons.shopping_bag_outlined, l10n.cashSpent, StaffRoutes.cashSpent),
            ])
              ListTile(
                key: Key(key),
                contentPadding: EdgeInsets.zero,
                leading: Icon(icon),
                title: Text(label),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => unawaited(context.push(route)),
              ),
            const SizedBox(height: 12),
            Text(l10n.cashCountsTitle, style: textTheme.titleMedium),
            if (roles.mayCheckCash)
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: Text(l10n.cashAll),
                    selected: !_onlyToCheck,
                    onSelected: (_) => setState(() => _onlyToCheck = false),
                  ),
                  ChoiceChip(
                    key: const Key('to-check'),
                    label: Text(l10n.cashToCheck),
                    selected: _onlyToCheck,
                    onSelected: (_) => setState(() => _onlyToCheck = true),
                  ),
                ],
              ),
            switch (counts) {
              AsyncData(value: []) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(l10n.cashNoCounts, style: textTheme.bodyMedium),
              ),
              AsyncData(value: final list) => Column(
                children: [
                  for (final count in list)
                    _CountTile(count: count, showStaff: roles.maySeeEveryonesCash, mayCheck: roles.mayCheckCash, onChecked: _reload),
                ],
              ),
              AsyncError(:final error) => LoadFailedCard(
                failure: error is Failure ? error : const UnexpectedFailure(),
                onRetry: () => ref.invalidate(cashCountsProvider),
              ),
              _ => const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator(strokeWidth: 2.4))),
            },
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
class _CloseCard extends ConsumerStatefulWidget {
  const _CloseCard({super.key, required this.expected, required this.onClosed});

  final ExpectedCash expected;
  final VoidCallback onClosed;

  @override
  ConsumerState<_CloseCard> createState() => _CloseCardState();
}

class _CloseCardState extends ConsumerState<_CloseCard> {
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
      setState(() => _fieldErrors = {'counted': [l10n.payAmountInvalid]});
      return;
    }
    setState(() {
      _closing = true;
      _fieldErrors = const {};
    });
    try {
      final count = await ref.read(cashCountsRepositoryProvider).close(widget.expected.branchId, counted: counted, note: _note.text);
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
              l10n.cashClosed(count.counted.format(languageCode), _differenceText(context, count.difference, languageCode)),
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
        _fieldErrors = {'counted': [failureMessage(l10n, failure)]};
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
    return Card(
      margin: const EdgeInsets.only(top: 12),
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.control),
        side: const BorderSide(color: AppColors.line),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.expected.branchName, style: textTheme.titleSmall?.copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 4),
            Text(l10n.cashShouldHave(expected.format(languageCode)), style: textTheme.titleMedium),
            if (drawer.hasParts) ...[
              const SizedBox(height: 8),
              for (final (label, amount, sign) in [
                if (drawer.float.amountMinor != 0) (l10n.cashFloat, drawer.float, ''),
                (l10n.cashTaken, drawer.taken, drawer.taken.amountMinor < 0 ? '' : '+ '),
                if (drawer.paidOut.amountMinor != 0) (l10n.cashPaidOut, drawer.paidOut, '− '),
                if (drawer.handedOver.amountMinor != 0) (l10n.cashHandedOver, drawer.handedOver, '− '),
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Expanded(child: Text(label, style: textTheme.bodySmall)),
                      Text('$sign${amount.format(languageCode)}', style: textTheme.bodySmall),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 4),
            Wrap(
              spacing: 16,
              children: [
                TextButton.icon(
                  key: Key('pay-${drawer.branchId}'),
                  onPressed: _closing ? null : _pay,
                  icon: const Icon(Icons.shopping_bag_outlined, size: 18),
                  label: Text(l10n.cashPay),
                ),
                TextButton.icon(
                  key: Key('hand-over-${drawer.branchId}'),
                  onPressed: _closing ? null : _handOver,
                  icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                  label: Text(l10n.cashHandOver),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              key: Key('counted-${widget.expected.branchId}'),
              controller: _counted,
              enabled: !_closing,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'))],
              onChanged: (_) => setState(() => _fieldErrors = const {}),
              decoration: InputDecoration(
                labelText: l10n.cashCounted,
                suffixText: expected.currency,
                errorText: _fieldErrors['counted']?.firstOrNull,
                errorMaxLines: 3,
              ),
            ),
            if (difference != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  _differenceText(context, difference, languageCode),
                  key: Key('difference-${widget.expected.branchId}'),
                  style: textTheme.titleSmall?.copyWith(color: off ? AppColors.danger : CheckInResultView.letInColor),
                ),
              ),
            const SizedBox(height: 12),
            TextField(
              key: Key('cash-note-${widget.expected.branchId}'),
              controller: _note,
              enabled: !_closing,
              maxLength: 1000,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() => _fieldErrors = const {}),
              decoration: InputDecoration(
                labelText: off ? l10n.cashNoteNeeded : l10n.cashNote,
                counterText: '',
                errorText: _fieldErrors['note']?.firstOrNull,
                errorMaxLines: 3,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: Key('close-cash-${widget.expected.branchId}'),
              onPressed: _closing ? null : _close,
              icon: const Icon(Icons.point_of_sale_rounded),
              label: Text(l10n.cashClose),
            ),
          ],
        ),
      ),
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
    return ListTile(
      key: Key('count-${count.id}'),
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        count.checked ? Icons.verified_rounded : Icons.point_of_sale_rounded,
        color: count.checked ? CheckInResultView.letInColor : AppColors.textSecondary,
      ),
      title: Text([if (showStaff) count.staffName, count.branchName, when].join(' · ')),
      subtitle: Text(
        [
          l10n.cashCountedOf(count.counted.format(languageCode), count.expected.format(languageCode)),
          if ([count.float, count.paidOut, count.handedOver].any((part) => part.amountMinor != 0))
            l10n.cashCountParts(
              count.float.format(languageCode),
              count.paidOut.format(languageCode),
              count.handedOver.format(languageCode),
            ),
          ?count.note,
          if (count.checked) count.checkNote == null ? l10n.cashChecked : '${l10n.cashChecked}: ${count.checkNote}',
        ].join('\n'),
      ),
      trailing: Text(
        _differenceText(context, count.difference, languageCode),
        style: textTheme.labelMedium?.copyWith(color: off ? AppColors.danger : CheckInResultView.letInColor),
      ),
      onTap: mayCheck && !count.checked
          ? () async {
              final checked = await showDialog<bool>(context: context, builder: (context) => _CheckDialog(count: count));
              if (checked == true) onChecked();
            }
          : null,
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
      icon: const Icon(Icons.verified_outlined),
      title: Text(l10n.cashCheckTitle(widget.count.staffName)),
      content: TextField(
        key: const Key('check-note'),
        controller: _note,
        enabled: !_checking,
        maxLength: 1000,
        decoration: InputDecoration(labelText: l10n.cashCheckNote, counterText: '', errorText: _error, errorMaxLines: 3),
      ),
      actions: [
        TextButton(onPressed: _checking ? null : () => Navigator.of(context).pop(false), child: Text(l10n.cancel)),
        FilledButton(key: const Key('confirm-check'), onPressed: _checking ? null : _check, child: Text(l10n.cashCheck)),
      ],
    );
  }
}
