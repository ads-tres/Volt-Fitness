import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/widgets/controls.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../core/desk_session.dart';
import '../../../core/form_sheet.dart';
import '../data/pay_repository.dart';
import '../domain/staff_pay.dart';

/// Enters the bank account the staff member's own pay goes to, with the
/// number typed twice. True once entered.
Future<bool> showEnterAccountSheet(BuildContext context, List<Bank> banks) async =>
    await showFormSheet<bool>(context, _EnterAccountSheet(banks: banks)) ?? false;

class _EnterAccountSheet extends ConsumerStatefulWidget {
  const _EnterAccountSheet({required this.banks});

  final List<Bank> banks;

  @override
  ConsumerState<_EnterAccountSheet> createState() => _EnterAccountSheetState();
}

class _EnterAccountSheetState extends ConsumerState<_EnterAccountSheet> {
  /// The bank whose name is typed.
  static const _other = 'other';

  final _otherBank = TextEditingController();
  late final _holder = TextEditingController(
    text: switch (ref.read(deskSessionProvider)) {
      DeskSignedIn(:final name) => name,
      _ => '',
    },
  );
  final _number = TextEditingController();
  final _again = TextEditingController();
  String? _bank;
  var _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final field in [_otherBank, _holder, _number, _again]) {
      field.dispose();
    }
    super.dispose();
  }

  Future<void> _save(String bank) async {
    final l10n = context.l10n;
    // Closed before the answer came, the page behind still loads again.
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(payRepositoryProvider)
          .enterAccount(
            bank: bank,
            otherBank: bank == _other ? _otherBank.text : null,
            holderName: _holder.text,
            number: _number.text,
            numberAgain: _again.text,
          );
      reloadPayAccounts(container.invalidate);
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) Navigator.of(context).pop(true);
    } on Failure catch (failure) {
      // It may have been entered although the answer was lost.
      if (failure is NetworkFailure) reloadPayAccounts(container.invalidate);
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
    final bank = _bank;
    final (number, again) = (digitsOf(_number.text), digitsOf(_again.text));
    // Said only once as much is typed again as the first time.
    final differs = again.isNotEmpty && again.length >= number.length && again != number;
    final isReady =
        bank != null &&
        (bank != _other || _otherBank.text.trim().isNotEmpty) &&
        _holder.text.trim().isNotEmpty &&
        number.isNotEmpty &&
        number == again;
    Widget field(
      String name,
      TextEditingController controller,
      String label, {
      String? help,
      String? error,
      int? maxLength,
      bool isNumber = false,
    }) => Padding(
      padding: const EdgeInsets.only(top: 14),
      child: FieldLabel(
        label,
        child: TextField(
          key: Key(name),
          controller: controller,
          enabled: !_saving,
          maxLength: maxLength,
          autocorrect: false,
          enableSuggestions: false,
          keyboardType: isNumber ? TextInputType.number : null,
          inputFormatters: [if (isNumber) FilteringTextInputFormatter.allow(RegExp(r'[\d\s-]'))],
          textCapitalization: isNumber ? TextCapitalization.none : TextCapitalization.words,
          onChanged: (_) => setState(() => _error = null),
          decoration: InputDecoration(helperText: help, helperMaxLines: 2, errorText: error, counterText: ''),
        ),
      ),
    );
    return FormSheet(
      name: 'account',
      title: l10n.payAccountSheetTitle,
      body: ref.watch(payRightsProvider).isOwner ? l10n.payAccountSheetOwner : l10n.payAccountSheetBody,
      saveLabel: l10n.payAccountEnter,
      isSaving: _saving,
      onSave: isReady ? () => _save(bank) : null,
      error: _error,
      children: [
        FieldLabel(
          l10n.payAccountBank,
          child: DropdownButtonFormField<String>(
            key: const Key('account-bank'),
            initialValue: bank,
            isExpanded: true,
            menuMaxHeight: 420,
            decoration: InputDecoration(),
            items: [for (final each in widget.banks) DropdownMenuItem(value: each.value, child: Text(each.name))],
            onChanged: _saving
                ? null
                : (chosen) => setState(() {
                    _bank = chosen;
                    _error = null;
                  }),
          ),
        ),
        if (bank == _other) field('account-other-bank', _otherBank, l10n.payAccountOtherBank, maxLength: 60),
        field('account-holder', _holder, l10n.payAccountHolder, help: l10n.payAccountHolderHelp, maxLength: 100),
        field('account-number', _number, l10n.payAccountNumber, maxLength: 40, isNumber: true),
        field(
          'account-number-again',
          _again,
          l10n.payAccountNumberAgain,
          maxLength: 40,
          isNumber: true,
          error: differs ? l10n.payAccountNotTheSame : null,
        ),
      ],
    );
  }
}
