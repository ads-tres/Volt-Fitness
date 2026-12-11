import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/money/payment_methods.dart';
import '../../../../core/photos/photo_picker.dart';
import '../../../../core/time/clock.dart' as clock;
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../../gym/data/branches_repository.dart';
import '../data/expenses_repository.dart';
import 'record_expense_sheet.dart';
import 'repeating_expenses.dart';

/// What the gym spent (the API's ADR 0047), for owners, accountants and
/// managers: the days' expenses and their total, filtered by category and
/// branch, recorded and voided here.
class ExpensesPage extends ConsumerStatefulWidget {
  const ExpensesPage({super.key});

  @override
  ConsumerState<ExpensesPage> createState() => _ExpensesPageState();
}

enum _Range { thisMonth, lastMonth, chosen }

class _ExpensesPageState extends ConsumerState<ExpensesPage> with SingleTickerProviderStateMixin {
  late final _tabs = TabController(length: 2, vsync: this)..addListener(() => setState(() {}));
  late ExpenseQuery _query = _month(ref.read(clock.todayProvider), 0);
  var _range = _Range.thisMonth;

  /// The month [back] months before today's, up to today at most.
  static ExpenseQuery _month(LocalDate today, int back) {
    final first = DateTime(today.year, today.month - back);
    final last = DateTime(first.year, first.month + 1, 0);
    return ExpenseQuery(from: LocalDate.of(first), to: back == 0 ? today : LocalDate.of(last));
  }

  void _reload() => ref.invalidate(expensesProvider);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _chooseDays() async {
    final today = ref.read(clock.todayProvider);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: today.addDays(-3 * 365).toDateTime(),
      lastDate: today.toDateTime(),
      initialDateRange: DateTimeRange(start: _query.from.toDateTime(), end: _query.to.toDateTime()),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _range = _Range.chosen;
      _query = _query.copyWith(from: LocalDate.of(picked.start), to: LocalDate.of(picked.end));
    });
  }

  void _setRange(_Range range) {
    final today = ref.read(clock.todayProvider);
    final month = _month(today, range == _Range.lastMonth ? 1 : 0);
    setState(() {
      _range = range;
      _query = _query.copyWith(from: month.from, to: month.to);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.expensesTitle),
        bottom: TabBar(
          controller: _tabs,
          tabs: [
            Tab(key: const Key('expenses-tab-spent'), text: l10n.expensesTabSpent),
            Tab(key: const Key('expenses-tab-repeating'), text: l10n.expensesTabRepeating),
          ],
        ),
      ),
      floatingActionButton: _tabs.index == 0
          ? FloatingActionButton.extended(
              key: const Key('record-expense'),
              onPressed: () => showDeskSheet<void>(context, RecordExpenseSheet(onRecorded: _reload)),
              icon: const Icon(Icons.add_rounded),
              label: Text(l10n.expensesRecord),
            )
          : null,
      body: TabBarView(controller: _tabs, children: [_spentList(context), const RepeatingExpensesList()]),
    );
  }

  Widget _spentList(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    final dates = ref.watch(dateTextProvider);
    final expenses = ref.watch(expensesProvider(_query));
    final categories = ref.watch(expenseCategoriesProvider).value ?? const [];
    final branches = ref.watch(deskBranchesProvider).value ?? const [];
    return RefreshIndicator(
      onRefresh: () async => _reload(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: Text(l10n.expensesThisMonth),
                selected: _range == _Range.thisMonth,
                onSelected: (_) => _setRange(_Range.thisMonth),
              ),
              ChoiceChip(
                key: const Key('expenses-last-month'),
                label: Text(l10n.expensesLastMonth),
                selected: _range == _Range.lastMonth,
                onSelected: (_) => _setRange(_Range.lastMonth),
              ),
              ChoiceChip(
                avatar: const Icon(Icons.date_range_rounded, size: 18),
                label: Text(_range == _Range.chosen ? '${dates.date(_query.from)} – ${dates.date(_query.to)}' : l10n.expensesChooseDays),
                selected: _range == _Range.chosen,
                onSelected: (_) => unawaited(_chooseDays()),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (id, name) in [
                  (null, l10n.expensesAllCategories),
                  for (final category in categories) (category.id, category.name),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: Key('expenses-category-${id ?? 'all'}'),
                      label: Text(name),
                      selected: _query.categoryId == id,
                      onSelected: (_) => setState(() => _query = _query.copyWith(categoryId: () => id)),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (id, name) in [
                  (null, l10n.expensesAllBranches),
                  for (final branch in branches) (branch.id, branch.name),
                  (0, l10n.expensesWholeGym),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: Key('expenses-branch-${id ?? 'all'}'),
                      label: Text(name),
                      selected: _query.branchId == id,
                      onSelected: (_) => setState(() => _query = _query.copyWith(branchId: () => id)),
                    ),
                  ),
              ],
            ),
          ),
          SwitchListTile(
            key: const Key('expenses-voided'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.expensesShowVoided),
            value: _query.withVoided,
            onChanged: (value) => setState(() => _query = _query.copyWith(withVoided: value)),
          ),
          switch (expenses) {
            AsyncData(value: final list) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  elevation: 0,
                  color: AppColors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadii.control),
                    side: const BorderSide(color: AppColors.line),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.expensesSpentTitle, style: textTheme.titleSmall?.copyWith(color: AppColors.textSecondary)),
                        const SizedBox(height: 4),
                        Text(list.spent.format(languageCode), key: const Key('expenses-spent'), style: textTheme.headlineSmall),
                        Text(l10n.expensesCount(list.count), style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                ),
                if (list.expenses.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(l10n.expensesNone, textAlign: TextAlign.center, style: textTheme.bodyMedium),
                  ),
                for (final expense in list.expenses) _ExpenseTile(expense: expense, onChanged: _reload),
              ],
            ),
            AsyncError(:final error) => LoadFailedCard(failure: error is Failure ? error : const UnexpectedFailure(), onRetry: _reload),
            _ => const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
            ),
          },
        ],
      ),
    );
  }
}

/// "Main Branch" or "Whole gym".
String _place(BuildContext context, Expense expense) => expense.branchName ?? context.l10n.expensesWholeGym;

class _ExpenseTile extends ConsumerWidget {
  const _ExpenseTile({required this.expense, required this.onChanged});

  final Expense expense;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    final dates = ref.watch(dateTextProvider);
    return ListTile(
      key: Key('expense-${expense.id}'),
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        expense.receiptUrl == null ? Icons.receipt_long_outlined : Icons.receipt_rounded,
        color: expense.voided ? AppColors.textSecondary : AppColors.ink,
      ),
      title: Text(
        [expense.categoryName, ?expense.payee].join(' · '),
        style: expense.voided ? const TextStyle(decoration: TextDecoration.lineThrough) : null,
      ),
      subtitle: Text(
        [
          [dates.date(expense.paidOn), paymentMethodName(l10n, expense.method), _place(context, expense)].join(' · '),
          if (expense.voided) l10n.expensesVoidedBecause(expense.voidReason ?? ''),
        ].join('\n'),
      ),
      trailing: Text(
        expense.amount.format(languageCode),
        style: textTheme.titleSmall?.copyWith(color: expense.voided ? AppColors.textSecondary : null),
      ),
      onTap: () => showDeskSheet<void>(context, ExpenseSheet(expense: expense, onChanged: onChanged)),
    );
  }
}

/// One expense: its details, its receipt to view or add, and voiding it.
class ExpenseSheet extends ConsumerStatefulWidget {
  const ExpenseSheet({super.key, required this.expense, required this.onChanged});

  final Expense expense;
  final VoidCallback onChanged;

  @override
  ConsumerState<ExpenseSheet> createState() => _ExpenseSheetState();
}

class _ExpenseSheetState extends ConsumerState<ExpenseSheet> {
  late Expense _expense = widget.expense;
  var _busy = false;
  String? _error;

  Future<void> _addReceipt({required bool camera}) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final picker = ref.read(photoPickerProvider);
    final photo = camera ? await picker.take() : await picker.choose();
    if (photo == null || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final updated = await ref.read(expensesRepositoryProvider).attachReceipt(_expense.id, photo);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _expense = updated;
      });
      widget.onChanged();
      messenger
        ..removeCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.expenseReceiptAdded)));
    } on ValidationFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = failure.fieldErrors.values.firstOrNull?.firstOrNull ?? failureMessage(l10n, failure);
      });
    } on Failure catch (failure) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = failureMessage(l10n, failure);
      });
    }
  }

  Future<void> _void() async {
    final voided = await showDialog<Expense>(
      context: context,
      builder: (context) => _VoidDialog(expense: _expense),
    );
    if (voided == null || !mounted) return;
    setState(() => _expense = voided);
    widget.onChanged();
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.l10n.expenseVoidDone)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    final dates = ref.watch(dateTextProvider);
    final expense = _expense;
    Widget row(IconData icon, String text) => Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.textSecondary),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: textTheme.bodyMedium)),
        ],
      ),
    );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(expense.categoryName, style: textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              expense.amount.format(languageCode),
              style: textTheme.headlineSmall?.copyWith(
                decoration: expense.voided ? TextDecoration.lineThrough : null,
                color: expense.voided ? AppColors.textSecondary : null,
              ),
            ),
            if (expense.voided)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  l10n.expensesVoidedBecause(expense.voidReason ?? ''),
                  key: const Key('expense-voided'),
                  style: textTheme.titleSmall?.copyWith(color: AppColors.danger),
                ),
              ),
            row(Icons.event_rounded, '${dates.date(expense.paidOn)} · ${paymentMethodName(l10n, expense.method)}'),
            row(Icons.store_mall_directory_outlined, _place(context, expense)),
            if (expense.payee case final payee?) row(Icons.storefront_outlined, payee),
            if (expense.reference case final reference?) row(Icons.tag_rounded, reference),
            if (expense.note case final note?) row(Icons.notes_rounded, note),
            row(Icons.person_outline_rounded, l10n.expensesRecordedBy(expense.recordedBy)),
            if (expense.repeatingExpenseId != null) row(Icons.event_repeat_rounded, l10n.expenseFromRepeating),
            const SizedBox(height: 20),
            if (expense.receiptUrl case final url?)
              OutlinedButton.icon(
                key: const Key('expense-view-receipt'),
                onPressed: () => unawaited(launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)),
                icon: const Icon(Icons.open_in_new_rounded),
                label: Text(l10n.expenseViewReceipt),
              )
            else if (!expense.voided)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    key: const Key('expense-add-receipt'),
                    onPressed: _busy ? null : () => _addReceipt(camera: true),
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: Text(l10n.expenseAddReceipt),
                  ),
                  OutlinedButton.icon(
                    onPressed: _busy ? null : () => _addReceipt(camera: false),
                    icon: const Icon(Icons.photo_library_outlined),
                    label: Text(l10n.expenseChoosePhoto),
                  ),
                ],
              ),
            if (_error case final error?)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(error, style: textTheme.bodyMedium?.copyWith(color: AppColors.danger)),
              ),
            if (!expense.voided) ...[
              const SizedBox(height: 8),
              TextButton.icon(
                key: const Key('expense-void'),
                onPressed: _busy ? null : _void,
                style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                icon: const Icon(Icons.block_rounded),
                label: Text(l10n.expenseVoid),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Asks why, then voids the expense; the API's refusal shows under the
/// reason.
class _VoidDialog extends ConsumerStatefulWidget {
  const _VoidDialog({required this.expense});

  final Expense expense;

  @override
  ConsumerState<_VoidDialog> createState() => _VoidDialogState();
}

class _VoidDialogState extends ConsumerState<_VoidDialog> {
  final _reason = TextEditingController();
  var _voiding = false;
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    setState(() {
      _voiding = true;
      _error = null;
    });
    try {
      navigator.pop(await ref.read(expensesRepositoryProvider).voidExpense(widget.expense.id, _reason.text));
    } on ValidationFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _voiding = false;
        _error = failure.fieldErrors.values.firstOrNull?.firstOrNull ?? failureMessage(l10n, failure);
      });
    } on Failure catch (failure) {
      if (!mounted) return;
      setState(() {
        _voiding = false;
        _error = failureMessage(l10n, failure);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final languageCode = ref.watch(languageCodeProvider);
    return AlertDialog(
      icon: const Icon(Icons.block_rounded),
      title: Text(l10n.expenseVoidTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.expenseVoidBody(widget.expense.amount.format(languageCode), widget.expense.categoryName)),
          const SizedBox(height: 12),
          TextField(
            key: const Key('void-reason'),
            controller: _reason,
            enabled: !_voiding,
            maxLength: 500,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: l10n.expenseVoidReason, counterText: '', errorText: _error, errorMaxLines: 3),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: _voiding ? null : () => Navigator.of(context).pop(), child: Text(l10n.cancel)),
        FilledButton(key: const Key('confirm-void'), onPressed: _voiding ? null : _confirm, child: Text(l10n.expenseVoid)),
      ],
    );
  }
}
