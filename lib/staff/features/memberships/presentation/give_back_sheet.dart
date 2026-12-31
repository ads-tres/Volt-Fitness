import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/money/money.dart';
import '../../../../core/money/payment_methods.dart';
import '../../../core/form_sheet.dart';
import '../../payments/data/desk_payments_repository.dart';
import '../data/desk_memberships_repository.dart';

/// Records money given back to [memberName] on a membership changed to a
/// cheaper plan, up to what is [left]. Says so, and runs [onDone] then.
/// False when nothing was recorded: it can be later, on the member's page.
Future<bool> giveMoneyBack(
  BuildContext context, {
  required String memberName,
  required int membershipId,
  required String planName,
  required Money left,
  required VoidCallback onDone,
}) async {
  final given = await showFormSheet<RecordedPayment>(
    context,
    _GiveBackSheet(memberName: memberName, membershipId: membershipId, planName: planName, left: left),
  );
  if (given == null) return false;
  onDone();
  if (!context.mounted) return true;
  final languageCode = ProviderScope.containerOf(context, listen: false).read(languageCodeProvider);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(context.l10n.deskGivenBack(given.amount.format(languageCode), given.receiptNumber))),
    );
  return true;
}

class _GiveBackSheet extends ConsumerStatefulWidget {
  const _GiveBackSheet({
    required this.memberName,
    required this.membershipId,
    required this.planName,
    required this.left,
  });

  final String memberName;
  final int membershipId;
  final String planName;
  final Money left;

  @override
  ConsumerState<_GiveBackSheet> createState() => _GiveBackSheetState();
}

class _GiveBackSheetState extends ConsumerState<_GiveBackSheet> {
  late final _amount = TextEditingController(text: DeskPaymentsRepository.amountText(widget.left));
  final _reference = TextEditingController();
  var _method = DeskPaymentMethod.cash;
  var _saving = false;
  Map<String, List<String>> _fieldErrors = const {};
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _reference.dispose();
    super.dispose();
  }

  void _change(VoidCallback change) => setState(() {
    change();
    _fieldErrors = const {};
    _error = null;
  });

  Future<void> _save() async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    final amount = DeskPaymentsRepository.typedAmount(_amount.text, currency: widget.left.currency);
    if (amount == null) {
      setState(
        () => _fieldErrors = {
          'amount': [l10n.payAmountInvalid],
        },
      );
      return;
    }
    _change(() => _saving = true);
    try {
      navigator.pop(
        await ref
            .read(deskMembershipsRepositoryProvider)
            .giveBack(widget.membershipId, amount: amount, method: _method, reference: _reference.text),
      );
    } on Failure catch (failure) {
      if (!mounted) return;
      final fields = failure is ValidationFailure ? failure.fieldErrors : const <String, List<String>>{};
      setState(() {
        _saving = false;
        _fieldErrors = fields;
        _error = fields.keys.any(const {'amount', 'reference'}.contains) ? null : refusalMessage(l10n, failure);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return FormSheet(
      name: 'give-back',
      title: l10n.deskGiveBackTitle(widget.memberName),
      body: l10n.deskGiveBackBody(widget.planName),
      saveLabel: l10n.deskGiveBackSave,
      isSaving: _saving,
      onSave: _save,
      error: _error,
      children: [
        FieldLabel(
          l10n.payAmountLabel,
          child: TextField(
            key: const Key('give-back-amount'),
            controller: _amount,
            enabled: !_saving,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'))],
            onChanged: (_) => _change(() {}),
            decoration: InputDecoration(
              suffixText: widget.left.unit(ref.watch(languageCodeProvider)),
              helperText: l10n.deskLeftToGiveBack(widget.left.format(ref.watch(languageCodeProvider))),
              errorText: _fieldErrors['amount']?.firstOrNull,
              errorMaxLines: 3,
            ),
          ),
        ),
        const SizedBox(height: 16),
        FormChoice<DeskPaymentMethod>(
          title: l10n.deskGiveBackHow,
          options: [for (final method in DeskPaymentMethod.values) (method, paymentMethodName(l10n, method.api))],
          selected: _method,
          onSelected: _saving ? null : (method) => _change(() => _method = method),
        ),
        if (_method.hasReference) ...[
          const SizedBox(height: 12),
          FieldLabel(
            l10n.payReference,
            child: TextField(
              key: const Key('give-back-reference'),
              controller: _reference,
              enabled: !_saving,
              maxLength: 100,
              textCapitalization: TextCapitalization.characters,
              onChanged: (_) => _change(() {}),
              decoration: InputDecoration(
                helperText: l10n.payReferenceHelp,
                counterText: '',
                prefixIcon: const Icon(VoltIcons.number),
                errorText: _fieldErrors['reference']?.firstOrNull,
                errorMaxLines: 3,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
