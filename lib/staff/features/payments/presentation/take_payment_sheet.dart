import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/money/money.dart';
import '../../../../core/time/clock.dart' as clock;
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../../../../core/utils/ethiopian_phone.dart';
import '../../../core/desk_session.dart';
import '../data/desk_payments_repository.dart';

/// Who is paying: enough to find their memberships and to name them.
typedef PayingMember = ({int id, String name, String phone});

/// Takes money from [member] at the desk: cash or a transfer recorded on
/// what they owe (a membership, training, a class pass or an invoice), or a
/// pay-online link texted to them. [onPaid] runs once the API has taken it,
/// so the caller can refresh. [payFor] is chosen first when it has money
/// due, as after a sale, and [note] says what just happened.
Future<void> showTakePaymentSheet(
  BuildContext context,
  PayingMember member, {
  required VoidCallback onPaid,
  (DueKind, int)? payFor,
  String? note,
}) {
  ScaffoldMessenger.of(context).removeCurrentSnackBar();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.card))),
    builder: (context) => TakePaymentSheet(member: member, onPaid: onPaid, payFor: payFor, note: note),
  );
}

class TakePaymentSheet extends ConsumerStatefulWidget {
  const TakePaymentSheet({super.key, required this.member, required this.onPaid, this.payFor, this.note});

  final PayingMember member;
  final VoidCallback onPaid;
  final (DueKind, int)? payFor;
  final String? note;

  @override
  ConsumerState<TakePaymentSheet> createState() => _TakePaymentSheetState();
}

class _TakePaymentSheetState extends ConsumerState<TakePaymentSheet> {
  final _amount = TextEditingController();
  final _reference = TextEditingController();
  List<DueItem>? _owing;
  Failure? _loadFailure;
  DueItem? _due;
  var _method = DeskPaymentMethod.cash;
  LocalDate? _paidOn;
  var _busy = false;
  Map<String, List<String>> _fieldErrors = const {};
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _amount.dispose();
    _reference.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _owing = null;
      _loadFailure = null;
    });
    try {
      final owing = await ref.read(deskPaymentsRepositoryProvider).owing(widget.member.id);
      if (!mounted) return;
      setState(() {
        _owing = owing;
        if (owing.isNotEmpty) {
          _choose(owing.where((each) => (each.kind, each.id) == widget.payFor).firstOrNull ?? owing.first);
        }
      });
    } on Failure catch (failure) {
      if (mounted) setState(() => _loadFailure = failure);
    }
  }

  void _choose(DueItem due) {
    _due = due;
    _amount.text = DeskPaymentsRepository.amountText(due.balanceDue);
    _fieldErrors = const {};
    _error = null;
  }

  /// What was typed, as money, or null when it isn't an amount.
  Money? get _typedAmount => switch (_due) {
    final due? => DeskPaymentsRepository.typedAmount(_amount.text, currency: due.balanceDue.currency),
    null => null,
  };

  bool get _mayBackdate => switch (ref.read(deskSessionProvider)) {
    DeskSignedIn(gym: final gym?) => gym.role != 'receptionist',
    _ => false,
  };

  String _methodName(DeskPaymentMethod method) {
    final l10n = context.l10n;
    return switch (method) {
      DeskPaymentMethod.cash => l10n.payCash,
      DeskPaymentMethod.telebirr => l10n.payTelebirr,
      DeskPaymentMethod.cbeBirr => l10n.payCbeBirr,
      DeskPaymentMethod.bankTransfer => l10n.payBankTransfer,
    };
  }

  /// Runs [action] against the API; on success closes the sheet and says
  /// [done], otherwise shows why under the field it is about.
  Future<void> _send(Future<String> Function(DeskPaymentsRepository payments) action) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() {
      _busy = true;
      _fieldErrors = const {};
      _error = null;
    });
    try {
      final done = await action(ref.read(deskPaymentsRepositoryProvider));
      widget.onPaid();
      navigator.pop();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(done)));
    } on ValidationFailure catch (failure) {
      if (!mounted) return;
      const shownByField = {'amount', 'reference', 'paid_on'};
      final general = failure.fieldErrors.entries.where((entry) => !shownByField.contains(entry.key)).firstOrNull;
      setState(() {
        _busy = false;
        _fieldErrors = failure.fieldErrors;
        _error = general?.value.firstOrNull ??
            (failure.fieldErrors.keys.any(shownByField.contains) ? null : failureMessage(l10n, failure));
      });
    } on Failure catch (failure) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = failureMessage(l10n, failure);
      });
    }
  }

  void _record() {
    final l10n = context.l10n;
    final languageCode = ref.read(languageCodeProvider);
    final amount = _typedAmount;
    final due = _due!;
    if (amount == null) {
      setState(() => _fieldErrors = {'amount': [l10n.payAmountInvalid]});
      return;
    }
    unawaited(
      _send((payments) async {
        final receipt = await payments.record(
          due.kind,
          due.id,
          amount: amount,
          method: _method,
          reference: _reference.text,
          paidOn: _paidOn,
        );
        return l10n.payRecorded(receipt.receiptNumber, receipt.amount.format(languageCode));
      }),
    );
  }

  void _textLink() {
    final l10n = context.l10n;
    final amount = _typedAmount;
    final due = _due!;
    if (amount == null) {
      setState(() => _fieldErrors = {'amount': [l10n.payAmountInvalid]});
      return;
    }
    final texted = l10n.payLinkTexted(EthiopianPhone.format(widget.member.phone));
    unawaited(
      _send((payments) async {
        if (due.openLinkId case final linkId?) {
          await payments.textLink(linkId);
        } else {
          await payments.textNewLink(due.kind, due.id, amount: amount);
        }
        return texted;
      }),
    );
  }

  Future<void> _pickDay() async {
    final today = ref.read(clock.todayProvider);
    final picked = await showDatePicker(
      context: context,
      initialDate: (_paidOn ?? today).toDateTime(),
      firstDate: today.addDays(-90).toDateTime(),
      lastDate: today.toDateTime(),
    );
    if (picked == null || !mounted) return;
    final day = LocalDate.of(picked);
    setState(() => _paidOn = day == today ? null : day);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    final dates = ref.watch(dateTextProvider);
    final owing = _owing;
    final due = _due;

    final List<Widget> body;
    if (_loadFailure case final failure?) {
      body = [LoadFailedCard(failure: failure, onRetry: _load)];
    } else if (owing == null) {
      body = [
        const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator(strokeWidth: 2.4, color: AppColors.ink)),
        ),
      ];
    } else if (owing.isEmpty || due == null) {
      body = [Text(l10n.payNothingDue(widget.member.name), style: textTheme.bodyMedium)];
    } else {
      final amount = _typedAmount;
      final left = amount == null ? null : due.balanceDue.amountMinor - amount.amountMinor;
      body = [
        if (owing.length > 1) ...[
          Text(l10n.payWhat, style: textTheme.titleSmall),
          const SizedBox(height: 8),
        ],
        // The one thing due is shown too: what it is for matters now that it
        // can be an invoice.
        for (final each in owing)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _DueRow(
              key: Key('due-${each.kind.name}-${each.id}'),
              due: each,
              selected: owing.length > 1 ? each == due : null,
              onTap: _busy || owing.length == 1 ? null : () => setState(() => _choose(each)),
            ),
          ),
        const SizedBox(height: 8),
        TextField(
          key: const Key('pay-amount'),
          controller: _amount,
          enabled: !_busy,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'))],
          onChanged: (_) => setState(() => _fieldErrors = const {}),
          decoration: InputDecoration(
            labelText: l10n.payAmountLabel,
            suffixText: due.balanceDue.currency,
            helperText: l10n.payAmountHelp(due.balanceDue.format(languageCode)),
            errorText: _fieldErrors['amount']?.firstOrNull,
          ),
        ),
        const SizedBox(height: 16),
        Text(l10n.payMethod, style: textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final method in DeskPaymentMethod.values)
              ChoiceChip(
                label: Text(_methodName(method)),
                selected: _method == method,
                onSelected: _busy
                    ? null
                    : (_) => setState(() {
                        _method = method;
                        _fieldErrors = const {};
                      }),
              ),
          ],
        ),
        if (_method.hasReference) ...[
          const SizedBox(height: 16),
          TextField(
            key: const Key('pay-reference'),
            controller: _reference,
            enabled: !_busy,
            maxLength: 100,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              labelText: l10n.payReference,
              helperText: l10n.payReferenceHelp,
              counterText: '',
              prefixIcon: const Icon(Icons.tag_rounded),
              errorText: _fieldErrors['reference']?.firstOrNull,
            ),
          ),
        ],
        if (_mayBackdate) ...[
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.event_rounded),
            title: Text(l10n.payPaidOn),
            subtitle: _fieldErrors['paid_on'] == null
                ? null
                : Text(_fieldErrors['paid_on']!.first, style: textTheme.bodySmall?.copyWith(color: AppColors.danger)),
            trailing: Text(_paidOn == null ? l10n.payToday : dates.date(_paidOn!), style: textTheme.titleSmall),
            onTap: _busy ? null : _pickDay,
          ),
        ],
        const SizedBox(height: 12),
        if (amount != null && left != null && left >= 0)
          Text(
            left == 0
                ? l10n.paySummaryPaidOff(amount.format(languageCode), _methodName(_method), widget.member.name)
                : l10n.paySummary(
                    amount.format(languageCode),
                    _methodName(_method),
                    widget.member.name,
                    Money(left, amount.currency).format(languageCode),
                  ),
            style: textTheme.titleSmall,
          ),
        if (_error case final error?) ...[
          const SizedBox(height: 12),
          Text(error, style: textTheme.bodyMedium?.copyWith(color: AppColors.danger)),
        ],
        const SizedBox(height: 20),
        PrimaryButton(label: l10n.payRecord, isLoading: _busy, onPressed: _busy ? null : _record),
        const SizedBox(height: 8),
        if (due.openLinkId != null)
          Text(l10n.payLinkOpen, style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
        TextButton.icon(
          onPressed: _busy ? null : _textLink,
          icon: const Icon(Icons.sms_rounded),
          label: Text(due.openLinkId == null ? l10n.payTextLink : l10n.payTextAgain),
        ),
      ];
    }

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.payments_rounded),
                  const SizedBox(width: 10),
                  Expanded(child: Text(l10n.payTitle(widget.member.name), style: textTheme.titleLarge)),
                ],
              ),
              const SizedBox(height: 6),
              Text(l10n.payBody, style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
              if (widget.note case final note?) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.check_circle_rounded, size: 20, color: Color(0xFF12805C)),
                    const SizedBox(width: 8),
                    Expanded(child: Text(note, style: textTheme.titleSmall)),
                  ],
                ),
              ],
              const SizedBox(height: 20),
              ...body,
            ],
          ),
        ),
      ),
    );
  }
}

/// One thing the member owes on, with its days or due date and what is left
/// to pay. [selected] is null when there is nothing else to choose.
class _DueRow extends ConsumerWidget {
  const _DueRow({super.key, required this.due, required this.selected, required this.onTap});

  final DueItem due;
  final bool? selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final chosen = selected ?? false;
    final when = switch (due) {
      DueItem(kind: DueKind.invoice, :final dueOn?) => l10n.dueOn(dates.date(dueOn)),
      DueItem(kind: DueKind.invoice) => l10n.deskInvoiceNoDueDate,
      DueItem(:final startsOn?, :final endsOn?) => '${dates.date(startsOn)} – ${dates.date(endsOn)}',
      _ => null,
    };
    return Material(
      color: chosen ? AppColors.canvasTop : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadii.control),
        side: BorderSide(color: chosen ? AppColors.ink : AppColors.line, width: chosen ? 2 : 1),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.control),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              if (selected != null) ...[
                Icon(
                  chosen ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded,
                  color: chosen ? AppColors.ink : AppColors.textSecondary,
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      due.kind == DueKind.invoice ? l10n.invoiceTitle(due.name) : due.name,
                      style: textTheme.titleSmall,
                    ),
                    if (when != null)
                      Text(
                        [if (due.overdue) l10n.invoiceOverdue, when].join(' · '),
                        style: textTheme.bodySmall?.copyWith(color: due.overdue ? AppColors.danger : null),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(due.balanceDue.format(ref.watch(languageCodeProvider)), style: textTheme.titleSmall),
            ],
          ),
        ),
      ),
    );
  }
}
