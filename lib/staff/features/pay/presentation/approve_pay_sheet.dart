import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/time/local_date.dart';
import '../../../core/form_sheet.dart';
import '../data/pay_repository.dart';
import '../domain/staff_pay.dart';
import 'pay_text.dart';
import 'pay_widgets.dart';

/// Shows an owner what [pay] comes to in [month] and approves just that.
/// Answers what to say afterwards: that it is approved, or, when it changed
/// meanwhile, why it isn't. Null when nothing was done.
Future<String?> showApprovePaySheet(BuildContext context, PersonPay pay, LocalDate month) =>
    showFormSheet<String>(context, _ApprovePaySheet(pay: pay, month: month));

class _ApprovePaySheet extends ConsumerStatefulWidget {
  const _ApprovePaySheet({required this.pay, required this.month});

  final PersonPay pay;
  final LocalDate month;

  @override
  ConsumerState<_ApprovePaySheet> createState() => _ApprovePaySheetState();
}

class _ApprovePaySheetState extends ConsumerState<_ApprovePaySheet> {
  var _agreed = false;
  var _approving = false;
  String? _error;

  Future<void> _approve() async {
    final l10n = context.l10n;
    final container = ProviderScope.containerOf(context, listen: false);
    final languageCode = ref.read(languageCodeProvider);
    final pay = widget.pay;
    void close(String said) {
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) Navigator.of(context).pop(said);
    }

    setState(() {
      _approving = true;
      _error = null;
    });
    try {
      await ref
          .read(payRepositoryProvider)
          .approve(pay.person.id, widget.month, net: pay.sums.net, agreedInWriting: pay.needsAgreement && _agreed);
      reloadPay(container.invalidate);
      close(l10n.staffPayApproveDone(pay.sums.net.format(languageCode), pay.person.name));
    } on ValidationFailure catch (failure) {
      // What they saw no longer holds: the page shows what does.
      reloadPay(container.invalidate);
      close(refusalMessage(l10n, failure));
    } on Failure catch (failure) {
      // It may have been approved although the answer was lost.
      if (failure is NetworkFailure) reloadPay(container.invalidate);
      if (!mounted) return;
      setState(() {
        _approving = false;
        _error = refusalMessage(l10n, failure);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final languageCode = ref.watch(languageCodeProvider);
    final (pay, month) = (widget.pay, widget.month);
    final lastDay = LocalDate.of(DateTime(month.year, month.month + 1, 0));
    final isOver = ref.watch(todayProvider).compareTo(lastDay) > 0;
    return FormSheet(
      name: 'approval',
      title: l10n.staffPayApproveTitle(pay.person.name, payMonthText(month, languageCode)),
      body: isOver ? l10n.staffPayApproveBody : l10n.staffPayApproveEarly,
      saveLabel: l10n.requestApprove,
      isSaving: _approving,
      onSave: pay.needsAgreement && !_agreed ? null : _approve,
      error: _error,
      children: [
        PayRow(label: l10n.staffPayEarned, amount: pay.sums.earned.format(languageCode)),
        PayRow(label: l10n.staffPayDeductions, amount: pay.sums.takenOff.format(languageCode)),
        PayRow(label: l10n.staffPayToPay, amount: pay.sums.net.format(languageCode), isTotal: true),
        const SizedBox(height: 6),
        for (final warning in payWarnings(l10n, pay, languageCode)) PayWarning(text: warning),
        if (pay.needsAgreement)
          TileLine(
            child: CheckboxListTile(
              key: const Key('agreed'),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(l10n.staffPayAgreed),
              value: _agreed,
              onChanged: _approving ? null : (agreed) => setState(() => _agreed = agreed ?? false),
            ),
          ),
      ],
    );
  }
}
