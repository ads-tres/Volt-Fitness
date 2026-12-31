import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/money/payment_methods.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../../../core/day_field.dart';
import '../../../core/form_sheet.dart';
import '../../payments/data/desk_payments_repository.dart';
import '../data/pay_repository.dart';
import '../domain/staff_pay.dart';
import 'pay_text.dart';

/// Records that the approved [pay] of [month] was paid out, when and how.
/// Answers what to say afterwards, or null when nothing was done.
Future<String?> showMarkPaidSheet(BuildContext context, PersonPay pay, LocalDate month) =>
    showFormSheet<String>(context, _MarkPaidSheet(pay: pay, month: month));

class _MarkPaidSheet extends ConsumerStatefulWidget {
  const _MarkPaidSheet({required this.pay, required this.month});

  final PersonPay pay;
  final LocalDate month;

  @override
  ConsumerState<_MarkPaidSheet> createState() => _MarkPaidSheetState();
}

class _MarkPaidSheetState extends ConsumerState<_MarkPaidSheet> {
  final _reference = TextEditingController();

  /// Chosen each time, so that none is recorded by mistake.
  DeskPaymentMethod? _method;
  late LocalDate _paidOn = ref.read(todayProvider);
  var _saving = false;
  String? _error;

  /// Nothing is paid out when an advance took it all.
  bool get _paysOut => widget.pay.sums.net.amountMinor > 0;

  @override
  void dispose() {
    _reference.dispose();
    super.dispose();
  }

  void _change(VoidCallback change) => setState(() {
    _error = null;
    change();
  });

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _paidOn.toDateTime(),
      // Pay may be handed over before its month ends, not before it starts.
      firstDate: widget.month.toDateTime(),
      lastDate: ref.read(todayProvider).toDateTime(),
    );
    if (picked != null && mounted) _change(() => _paidOn = LocalDate.of(picked));
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final container = ProviderScope.containerOf(context, listen: false);
    final languageCode = ref.read(languageCodeProvider);
    final pay = widget.pay;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(payRepositoryProvider)
          .markPaid(
            pay.person.id,
            widget.month,
            method: _paysOut ? _method : null,
            paidOn: _paidOn,
            reference: _reference.text,
          );
      reloadPay(container.invalidate);
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
        Navigator.of(context).pop(l10n.staffPayMarkDone(pay.sums.net.format(languageCode), pay.person.name));
      }
    } on Failure catch (failure) {
      // It may have been marked although the answer was lost, or by someone
      // else, or it is in a bank file.
      if (failure is NetworkFailure || failure is ValidationFailure) reloadPay(container.invalidate);
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = refusalMessage(l10n, failure);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    final pay = widget.pay;
    return FormSheet(
      name: 'paid',
      title: l10n.staffPayMarkTitle(pay.person.name, payMonthText(widget.month, languageCode)),
      body: _paysOut ? l10n.staffPayMarkBody(pay.sums.net.format(languageCode)) : l10n.staffPayMarkNothing,
      saveLabel: l10n.staffPayMarkPaid,
      isSaving: _saving,
      onSave: _paysOut && _method == null ? null : _save,
      error: _error,
      children: [
        if (_paysOut) ...[
          FormChoice<DeskPaymentMethod?>(
            title: l10n.staffPayHow,
            options: [for (final method in DeskPaymentMethod.values) (method, paymentMethodName(l10n, method.api))],
            selected: _method,
            onSelected: _saving ? null : (method) => _change(() => _method = method),
          ),
          if (_method?.hasReference ?? false) ...[
            const SizedBox(height: 14),
            FieldLabel(
              l10n.payReference,
              child: TextField(
                key: const Key('paid-reference'),
                controller: _reference,
                enabled: !_saving,
                maxLength: 100,
                autocorrect: false,
                textCapitalization: TextCapitalization.characters,
                onChanged: (_) => _change(() {}),
                decoration: InputDecoration(
                  helperText: l10n.payReferenceHelp,
                  counterText: '',
                  prefixIcon: const Icon(VoltIcons.number),
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          Text(l10n.payPaidOn, style: textTheme.titleSmall),
          const SizedBox(height: 6),
          DayField(
            key: const Key('paid-day'),
            text: ref.watch(dateTextProvider).weekdayDate(_paidOn),
            onTap: _saving ? null : _pickDay,
          ),
        ],
      ],
    );
  }
}
