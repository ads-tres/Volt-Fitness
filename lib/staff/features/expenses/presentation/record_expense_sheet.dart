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
import '../../../../core/money/payment_methods.dart';
import '../../../../core/photos/photo_picker.dart';
import '../../../../core/time/clock.dart' as clock;
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../../../core/desk_session.dart';
import '../../desk/data/new_member_repository.dart';
import '../../gym/data/branches_repository.dart';
import '../../payments/data/desk_payments_repository.dart';
import '../data/expenses_repository.dart';

/// Opens [sheet] the way the desk's sheets open: from the bottom, as tall
/// as it needs.
Future<T?> showDeskSheet<T>(BuildContext context, Widget sheet) {
  ScaffoldMessenger.of(context).removeCurrentSnackBar();
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.card))),
    builder: (context) => sheet,
  );
}

/// Money typed as "4,000" or "4000.50", or null when it isn't an amount.
Money? typedMoney(String text) {
  final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(text.trim().replaceAll(',', ''));
  if (match == null) return null;
  return Money(int.parse(match.group(1)!) * 100 + int.parse((match.group(2) ?? '0').padRight(2, '0')), 'ETB');
}

/// The fields an expense and a repeating expense share: category, amount,
/// method, branch (or the whole gym), payee and note. Errors from the API
/// show under the field they are about.
class ExpenseFields extends ConsumerWidget {
  const ExpenseFields({
    super.key,
    required this.form,
    required this.busy,
    required this.fieldErrors,
    required this.onChanged,
  });

  final ExpenseForm form;
  final bool busy;
  final Map<String, List<String>> fieldErrors;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final roles = ref.watch(deskRolesProvider);
    Widget error(String field) => switch (fieldErrors[field]?.firstOrNull) {
      final String message => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text(message, style: textTheme.bodySmall?.copyWith(color: AppColors.danger)),
      ),
      null => const SizedBox.shrink(),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.expenseCategory, style: textTheme.titleSmall),
        const SizedBox(height: 8),
        switch (ref.watch(expenseCategoriesProvider)) {
          AsyncData(value: final categories) => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final category in categories)
                ChoiceChip(
                  key: Key('expense-category-${category.id}'),
                  label: Text(category.name),
                  selected: form.categoryId == category.id,
                  onSelected: busy
                      ? null
                      : (_) {
                          form.categoryId = category.id;
                          onChanged();
                        },
                ),
            ],
          ),
          AsyncError(:final error) => LoadFailedCard(
            failure: error is Failure ? error : const UnexpectedFailure(),
            onRetry: () => ref.invalidate(expenseCategoriesProvider),
          ),
          _ => const LinearProgressIndicator(),
        },
        error('expense_category_id'),
        const SizedBox(height: 16),
        TextField(
          key: const Key('expense-amount'),
          controller: form.amount,
          enabled: !busy,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[\d.,]'))],
          onChanged: (_) => onChanged(),
          decoration: InputDecoration(
            labelText: l10n.expenseAmount,
            suffixText: 'ETB',
            prefixIcon: const Icon(Icons.payments_outlined),
            errorText: fieldErrors['amount']?.firstOrNull,
          ),
        ),
        const SizedBox(height: 16),
        Text(l10n.expenseMethod, style: textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final method in DeskPaymentMethod.values)
              ChoiceChip(
                label: Text(paymentMethodName(l10n, method.api)),
                selected: form.method == method,
                onSelected: busy
                    ? null
                    : (_) {
                        form.method = method;
                        onChanged();
                      },
              ),
          ],
        ),
        error('method'),
        const SizedBox(height: 16),
        Text(l10n.expenseBranch, style: textTheme.titleSmall),
        const SizedBox(height: 8),
        switch (ref.watch(deskBranchesProvider)) {
          AsyncData(value: final branches) => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final branch in branches)
                ChoiceChip(
                  key: Key('expense-branch-${branch.id}'),
                  label: Text(branch.name),
                  selected: form.branchId == branch.id,
                  onSelected: busy
                      ? null
                      : (_) {
                          form.branchId = branch.id;
                          onChanged();
                        },
                ),
              if (roles.maySpendForWholeGym)
                ChoiceChip(
                  key: const Key('expense-branch-gym'),
                  label: Text(l10n.expensesWholeGym),
                  selected: form.branchId == null,
                  onSelected: busy
                      ? null
                      : (_) {
                          form.branchId = null;
                          onChanged();
                        },
                ),
            ],
          ),
          AsyncError(:final error) => LoadFailedCard(
            failure: error is Failure ? error : const UnexpectedFailure(),
            onRetry: () => ref.invalidate(deskBranchesProvider),
          ),
          _ => const LinearProgressIndicator(),
        },
        error('branch_id'),
        const SizedBox(height: 16),
        TextField(
          key: const Key('expense-payee'),
          controller: form.payee,
          enabled: !busy,
          maxLength: 255,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(
            labelText: l10n.expensePayee,
            counterText: '',
            prefixIcon: const Icon(Icons.storefront_outlined),
            errorText: fieldErrors['payee']?.firstOrNull,
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('expense-note'),
          controller: form.note,
          enabled: !busy,
          maxLength: 1000,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: l10n.expenseNote,
            counterText: '',
            prefixIcon: const Icon(Icons.notes_rounded),
            errorText: fieldErrors['note']?.firstOrNull,
          ),
        ),
      ],
    );
  }
}

/// What is typed into [ExpenseFields], kept by the sheet that shows them.
final class ExpenseForm {
  ExpenseForm({this.branchId});

  int? categoryId;
  var method = DeskPaymentMethod.cash;

  /// Null for the whole gym.
  int? branchId;
  final amount = TextEditingController();
  final payee = TextEditingController();
  final note = TextEditingController();

  void dispose() {
    amount.dispose();
    payee.dispose();
    note.dispose();
  }

  /// The expense, or the field that is missing or wrong, with its message.
  ({NewExpense? expense, String? field}) build({LocalDate? paidOn, String? reference}) {
    final money = typedMoney(amount.text);
    if (categoryId == null) return (expense: null, field: 'expense_category_id');
    if (money == null) return (expense: null, field: 'amount');
    return (
      expense: NewExpense(
        categoryId: categoryId!,
        amount: money,
        method: method,
        branchId: branchId,
        paidOn: paidOn,
        payee: payee.text,
        reference: reference,
        note: note.text,
      ),
      field: null,
    );
  }
}

/// Records what the gym spent, with a photo of its receipt. [onRecorded]
/// runs once the API has it.
class RecordExpenseSheet extends ConsumerStatefulWidget {
  const RecordExpenseSheet({super.key, required this.onRecorded});

  final VoidCallback onRecorded;

  @override
  ConsumerState<RecordExpenseSheet> createState() => _RecordExpenseSheetState();
}

class _RecordExpenseSheetState extends ConsumerState<RecordExpenseSheet> {
  late final _form = ExpenseForm(
    branchId: switch (ref.read(deskSessionProvider)) {
      DeskSignedIn(branch: final branch?) => branch.id,
      _ => null,
    },
  );
  final _reference = TextEditingController();
  LocalDate? _paidOn;
  PickedPhoto? _receipt;
  var _busy = false;
  Map<String, List<String>> _fieldErrors = const {};
  String? _error;

  static const _shownByField = {'expense_category_id', 'amount', 'method', 'branch_id', 'payee', 'reference', 'note', 'paid_on', 'receipt'};

  @override
  void dispose() {
    _form.dispose();
    _reference.dispose();
    super.dispose();
  }

  Future<void> _pickDay() async {
    final today = ref.read(clock.todayProvider);
    final picked = await showDatePicker(
      context: context,
      initialDate: (_paidOn ?? today).toDateTime(),
      firstDate: today.addDays(-365).toDateTime(),
      lastDate: today.toDateTime(),
    );
    if (picked == null || !mounted) return;
    final day = LocalDate.of(picked);
    setState(() => _paidOn = day == today ? null : day);
  }

  Future<void> _pickReceipt({required bool camera}) async {
    final picker = ref.read(photoPickerProvider);
    final photo = camera ? await picker.take() : await picker.choose();
    if (photo == null || !mounted) return;
    setState(() => _receipt = photo);
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final languageCode = ref.read(languageCodeProvider);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final built = _form.build(paidOn: _paidOn, reference: _reference.text);
    final expense = built.expense;
    if (expense == null) {
      setState(
        () => _fieldErrors = {
          built.field!: [built.field == 'amount' ? l10n.payAmountInvalid : l10n.expenseChooseCategory],
        },
      );
      return;
    }
    setState(() {
      _busy = true;
      _fieldErrors = const {};
      _error = null;
    });
    try {
      final recorded = await ref.read(expensesRepositoryProvider).record(expense, receipt: _receipt);
      widget.onRecorded();
      navigator.pop();
      messenger
        ..removeCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.expenseRecorded(recorded.amount.format(languageCode), recorded.categoryName))));
    } on ValidationFailure catch (failure) {
      if (!mounted) return;
      final general = failure.fieldErrors.entries.where((entry) => !_shownByField.contains(entry.key)).firstOrNull;
      setState(() {
        _busy = false;
        _fieldErrors = failure.fieldErrors;
        _error = general?.value.firstOrNull ?? (failure.fieldErrors.keys.any(_shownByField.contains) ? null : failureMessage(l10n, failure));
      });
    } on Failure catch (failure) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = failureMessage(l10n, failure);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final receipt = _receipt;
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
                  const Icon(Icons.receipt_long_rounded),
                  const SizedBox(width: 10),
                  Expanded(child: Text(l10n.expenseTitle, style: textTheme.titleLarge)),
                ],
              ),
              const SizedBox(height: 6),
              Text(l10n.expenseBody, style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
              const SizedBox(height: 20),
              ExpenseFields(
                form: _form,
                busy: _busy,
                fieldErrors: _fieldErrors,
                onChanged: () => setState(() => _fieldErrors = const {}),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('expense-reference'),
                controller: _reference,
                enabled: !_busy,
                maxLength: 100,
                decoration: InputDecoration(
                  labelText: l10n.expenseReference,
                  counterText: '',
                  prefixIcon: const Icon(Icons.tag_rounded),
                  errorText: _fieldErrors['reference']?.firstOrNull,
                ),
              ),
              ListTile(
                key: const Key('expense-paid-on'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_rounded),
                title: Text(l10n.expensePaidOn),
                subtitle: _fieldErrors['paid_on'] == null
                    ? null
                    : Text(_fieldErrors['paid_on']!.first, style: textTheme.bodySmall?.copyWith(color: AppColors.danger)),
                trailing: Text(_paidOn == null ? l10n.payToday : dates.date(_paidOn!), style: textTheme.titleSmall),
                onTap: _busy ? null : _pickDay,
              ),
              const SizedBox(height: 8),
              Text(l10n.expenseReceipt, style: textTheme.titleSmall),
              const SizedBox(height: 8),
              if (receipt == null)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      key: const Key('expense-receipt-take'),
                      onPressed: _busy ? null : () => _pickReceipt(camera: true),
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: Text(l10n.expenseTakePhoto),
                    ),
                    OutlinedButton.icon(
                      key: const Key('expense-receipt-choose'),
                      onPressed: _busy ? null : () => _pickReceipt(camera: false),
                      icon: const Icon(Icons.photo_library_outlined),
                      label: Text(l10n.expenseChoosePhoto),
                    ),
                  ],
                )
              else
                ListTile(
                  key: const Key('expense-receipt'),
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.receipt_rounded, color: AppColors.ink),
                  title: Text(l10n.expenseReceiptAttached(receipt.name)),
                  trailing: TextButton(
                    onPressed: _busy ? null : () => setState(() => _receipt = null),
                    child: Text(l10n.expenseRemoveReceipt),
                  ),
                ),
              if (_fieldErrors['receipt']?.firstOrNull case final message?)
                Text(message, style: textTheme.bodySmall?.copyWith(color: AppColors.danger)),
              if (_error case final error?) ...[
                const SizedBox(height: 12),
                Text(error, style: textTheme.bodyMedium?.copyWith(color: AppColors.danger)),
              ],
              const SizedBox(height: 20),
              PrimaryButton(key: const Key('save-expense'), label: l10n.expenseSave, isLoading: _busy, onPressed: _busy ? null : _save),
            ],
          ),
        ),
      ),
    );
  }
}
