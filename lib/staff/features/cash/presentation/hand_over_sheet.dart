import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/photos/photo_picker.dart';
import '../../../core/form_sheet.dart';
import '../../../core/paged_list.dart';
import '../../payments/data/desk_payments_repository.dart';
import '../data/cash_counts_repository.dart';
import '../data/drawer_repository.dart';
import '../domain/drawer.dart';
import 'drawer_fields.dart';

/// Takes cash out of the staff member's [drawer]: handed to an owner, a
/// manager or an accountant, or banked. Answers the handover, or null when
/// none was recorded.
Future<CashHandover?> showHandOverSheet(BuildContext context, ExpectedCash drawer) =>
    showFormSheet<CashHandover>(context, _HandOverSheet(drawer: drawer));

class _HandOverSheet extends ConsumerStatefulWidget {
  const _HandOverSheet({required this.drawer});

  final ExpectedCash drawer;

  @override
  ConsumerState<_HandOverSheet> createState() => _HandOverSheetState();
}

class _HandOverSheetState extends ConsumerState<_HandOverSheet> {
  static const _shownByField = {'amount', 'to_staff_id', 'bank_reference', 'slip'};

  final _amount = TextEditingController();
  final _reference = TextEditingController();
  final _note = TextEditingController();
  var _toTheBank = false;
  int? _staffId;
  PickedPhoto? _slip;
  var _saving = false;
  Map<String, List<String>> _fieldErrors = const {};
  String? _error;

  @override
  void dispose() {
    for (final controller in [_amount, _reference, _note]) {
      controller.dispose();
    }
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
    final drawer = widget.drawer;
    final amount = DeskPaymentsRepository.typedAmount(_amount.text, currency: drawer.expected.currency);
    if (amount == null) {
      setState(
        () => _fieldErrors = {
          'amount': [l10n.payAmountInvalid],
        },
      );
      return;
    }
    _change(() => _saving = true);
    final cash = ref.read(drawerRepositoryProvider);
    try {
      navigator.pop(
        _toTheBank
            ? await cash.bank(
                branchId: drawer.branchId,
                amount: amount,
                reference: _reference.text,
                note: _note.text,
                slip: _slip,
              )
            : await cash.handTo(_staffId!, branchId: drawer.branchId, amount: amount, note: _note.text),
      );
    } on Failure catch (failure) {
      if (!mounted) return;
      final fields = failure is ValidationFailure ? failure.fieldErrors : const <String, List<String>>{};
      setState(() {
        _saving = false;
        _fieldErrors = fields;
        _error = fields.keys.any(_shownByField.contains) ? null : refusalMessage(l10n, failure);
      });
    }
  }

  List<Widget> _toAPerson(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return switch (ref.watch(cashRecipientsProvider)) {
      AsyncData(:final value) => [
        if (value.people.isNotEmpty)
          FormChoice<int?>(
            title: l10n.cashHandedTo,
            options: [for (final person in value.people) (person.id, person.name)],
            selected: _staffId,
            onSelected: _saving ? null : (id) => _change(() => _staffId = id),
            error: _fieldErrors['to_staff_id']?.firstOrNull,
          )
        else if (value.isEveryone)
          Text(l10n.cashNobodyToHandTo, style: textTheme.bodyMedium),
        if (!value.isEveryone) ...[
          const SizedBox(height: 6),
          Text(l10n.cashRecipientsKnown, style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
        ],
      ],
      AsyncError(:final error) => [
        LoadFailedCard(
          failure: error is Failure ? error : const UnexpectedFailure(),
          onRetry: () => ref.invalidate(cashRecipientsProvider),
        ),
      ],
      _ => const [listLoading],
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return FormSheet(
      name: 'handover',
      title: l10n.cashHandOver,
      body: l10n.cashHandOverBody(widget.drawer.branchName),
      saveLabel: _toTheBank ? l10n.cashBankSave : l10n.cashHandOverSave,
      isSaving: _saving,
      onSave: _toTheBank || _staffId != null ? _save : null,
      error: _error,
      children: [
        FormChoice<bool>(
          title: l10n.cashHandOverTo,
          options: [(false, l10n.cashToAPerson), (true, l10n.cashToTheBank)],
          selected: _toTheBank,
          onSelected: _saving ? null : (bank) => _change(() => _toTheBank = bank),
        ),
        const SizedBox(height: 12),
        if (_toTheBank)
          FieldLabel(
            l10n.cashBankReference,
            child: TextField(
              key: const Key('bank-reference'),
              controller: _reference,
              enabled: !_saving,
              maxLength: 100,
              onChanged: (_) => _change(() {}),
              decoration: InputDecoration(
                hintText: 'FT26350ABCDE',
                counterText: '',
                errorText: _fieldErrors['bank_reference']?.firstOrNull,
                errorMaxLines: 3,
              ),
            ),
          )
        else
          ..._toAPerson(context),
        const SizedBox(height: 12),
        DrawerAmountField(
          controller: _amount,
          drawer: widget.drawer,
          enabled: !_saving,
          onChanged: () => _change(() {}),
          error: _fieldErrors['amount']?.firstOrNull,
        ),
        const SizedBox(height: 12),
        FieldLabel(
          l10n.cashNoteOptional,
          child: TextField(
            key: const Key('handover-note'),
            controller: _note,
            enabled: !_saving,
            maxLength: 1000,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => _change(() {}),
            decoration: InputDecoration(counterText: ''),
          ),
        ),
        if (_toTheBank) ...[
          const SizedBox(height: 16),
          PhotoField(
            label: l10n.cashSlipPhoto,
            photo: _slip,
            onChanged: _saving ? null : (photo) => _change(() => _slip = photo),
            error: _fieldErrors['slip']?.firstOrNull,
          ),
        ],
      ],
    );
  }
}
