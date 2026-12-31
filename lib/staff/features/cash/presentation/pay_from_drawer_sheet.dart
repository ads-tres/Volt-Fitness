import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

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

/// Records cash paid today from the staff member's [drawer] for something
/// the gym needs. Answers the expense, or null when none was recorded.
Future<CashExpense?> showPayFromDrawerSheet(BuildContext context, ExpectedCash drawer) =>
    showFormSheet<CashExpense>(context, _PayFromDrawerSheet(drawer: drawer));

class _PayFromDrawerSheet extends ConsumerStatefulWidget {
  const _PayFromDrawerSheet({required this.drawer});

  final ExpectedCash drawer;

  @override
  ConsumerState<_PayFromDrawerSheet> createState() => _PayFromDrawerSheetState();
}

class _PayFromDrawerSheetState extends ConsumerState<_PayFromDrawerSheet> {
  final _amount = TextEditingController();
  final _payee = TextEditingController();
  final _note = TextEditingController();
  int? _categoryId;
  PickedPhoto? _receipt;
  var _saving = false;
  Map<String, List<String>> _fieldErrors = const {};
  String? _error;

  @override
  void dispose() {
    for (final controller in [_amount, _payee, _note]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _change(VoidCallback change) => setState(() {
    change();
    _fieldErrors = const {};
    _error = null;
  });

  Future<void> _save(int categoryId) async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    final amount = DeskPaymentsRepository.typedAmount(_amount.text, currency: widget.drawer.expected.currency);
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
            .read(drawerRepositoryProvider)
            .pay(
              branchId: widget.drawer.branchId,
              categoryId: categoryId,
              amount: amount,
              payee: _payee.text,
              note: _note.text,
              receipt: _receipt,
            ),
      );
    } on Failure catch (failure) {
      if (!mounted) return;
      final fields = failure is ValidationFailure ? failure.fieldErrors : const <String, List<String>>{};
      setState(() {
        _saving = false;
        _fieldErrors = fields;
        _error = fields.keys.any(const {'expense_category_id', 'amount', 'receipt'}.contains)
            ? null
            : refusalMessage(l10n, failure);
      });
    }
  }

  Widget _text(TextEditingController controller, String key, String label, int maxLength) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: FieldLabel(
      label,
      child: TextField(
        key: Key(key),
        controller: controller,
        enabled: !_saving,
        maxLength: maxLength,
        textCapitalization: TextCapitalization.sentences,
        onChanged: (_) => _change(() {}),
        decoration: InputDecoration(counterText: ''),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final categories = ref.watch(expenseCategoriesProvider);
    final categoryId = _categoryId;
    return FormSheet(
      name: 'expense',
      title: l10n.cashPay,
      body: l10n.cashPayBody(widget.drawer.branchName),
      saveLabel: l10n.cashRecordExpense,
      isSaving: _saving,
      onSave: categoryId == null ? null : () => _save(categoryId),
      error: _error,
      children: switch (categories) {
        AsyncData(value: []) => [Text(l10n.cashNoCategories, style: Theme.of(context).textTheme.bodyMedium)],
        AsyncData(:final value) => [
          FormChoice<int?>(
            title: l10n.cashPayFor,
            options: [for (final category in value) (category.id, category.name)],
            selected: categoryId,
            onSelected: _saving ? null : (id) => _change(() => _categoryId = id),
            error: _fieldErrors['expense_category_id']?.firstOrNull,
          ),
          const SizedBox(height: 12),
          DrawerAmountField(
            controller: _amount,
            drawer: widget.drawer,
            enabled: !_saving,
            onChanged: () => _change(() {}),
            error: _fieldErrors['amount']?.firstOrNull,
          ),
          _text(_payee, 'expense-payee', l10n.cashPayee, 255),
          _text(_note, 'expense-note', l10n.cashNoteOptional, 1000),
          const SizedBox(height: 16),
          PhotoField(
            label: l10n.cashReceiptPhoto,
            photo: _receipt,
            onChanged: _saving ? null : (photo) => _change(() => _receipt = photo),
            error: _fieldErrors['receipt']?.firstOrNull,
          ),
        ],
        AsyncError(:final error) => [
          LoadFailedCard(
            failure: error is Failure ? error : const UnexpectedFailure(),
            onRetry: () => ref.invalidate(expenseCategoriesProvider),
          ),
        ],
        _ => const [listLoading],
      },
    );
  }
}
