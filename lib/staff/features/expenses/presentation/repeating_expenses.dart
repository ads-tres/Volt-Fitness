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
import '../../../../core/money/payment_methods.dart';
import '../../../../core/time/clock.dart' as clock;
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../../../core/desk_session.dart';
import '../data/expenses_repository.dart';
import 'record_expense_sheet.dart';

/// Expenses recorded on the same day each month, such as rent: the
/// running ones (or the stopped), started and stopped here.
class RepeatingExpensesList extends ConsumerStatefulWidget {
  const RepeatingExpensesList({super.key});

  @override
  ConsumerState<RepeatingExpensesList> createState() => _RepeatingExpensesListState();
}

class _RepeatingExpensesListState extends ConsumerState<RepeatingExpensesList> {
  var _stopped = false;

  void _reload() => ref.invalidate(repeatingExpensesProvider);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return RefreshIndicator(
      onRefresh: () async => _reload(),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        children: [
          Text(l10n.repeatingBody, style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const Key('add-repeating'),
            onPressed: () => showDeskSheet<void>(context, RepeatingExpenseSheet(onStarted: _reload)),
            icon: const Icon(Icons.event_repeat_rounded),
            label: Text(l10n.repeatingAdd),
          ),
          SwitchListTile(
            key: const Key('repeating-stopped'),
            contentPadding: EdgeInsets.zero,
            title: Text(l10n.repeatingShowStopped),
            value: _stopped,
            onChanged: (value) => setState(() => _stopped = value),
          ),
          switch (ref.watch(repeatingExpensesProvider(_stopped))) {
            AsyncData(value: []) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(l10n.repeatingNone, textAlign: TextAlign.center, style: textTheme.bodyMedium),
            ),
            AsyncData(value: final list) => Column(
              children: [for (final repeating in list) _RepeatingTile(repeating: repeating, onStopped: _reload)],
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

class _RepeatingTile extends ConsumerWidget {
  const _RepeatingTile({required this.repeating, required this.onStopped});

  final RepeatingExpense repeating;
  final VoidCallback onStopped;

  Future<void> _stop(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.event_busy_rounded),
        title: Text(l10n.repeatingStopTitle),
        content: Text(l10n.repeatingStopBody(repeating.categoryName)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancel)),
          FilledButton(key: const Key('confirm-stop'), onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.repeatingStop)),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(expensesRepositoryProvider).stop(repeating.id);
      onStopped();
      messenger
        ..removeCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.repeatingStoppedDone)));
    } on Failure catch (failure) {
      messenger
        ..removeCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(failureMessage(l10n, failure))));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    final dates = ref.watch(dateTextProvider);
    return ListTile(
      key: Key('repeating-${repeating.id}'),
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        repeating.stopped ? Icons.event_busy_rounded : Icons.event_repeat_rounded,
        color: repeating.stopped ? AppColors.textSecondary : AppColors.ink,
      ),
      title: Text([repeating.categoryName, ?repeating.payee].join(' · ')),
      subtitle: Text(
        [
          [
            repeating.amount.format(languageCode),
            paymentMethodName(l10n, repeating.method),
            repeating.branchName ?? l10n.expensesWholeGym,
          ].join(' · '),
          l10n.repeatingEvery(repeating.dayOfMonth),
          if (repeating.stopped) l10n.repeatingStopped else if (repeating.nextOn case final next?) l10n.repeatingNext(dates.date(next)),
        ].join('\n'),
      ),
      trailing: repeating.stopped
          ? null
          : TextButton(
              key: Key('stop-repeating-${repeating.id}'),
              onPressed: () => _stop(context, ref),
              style: TextButton.styleFrom(foregroundColor: AppColors.danger, textStyle: textTheme.labelLarge),
              child: Text(l10n.repeatingStop),
            ),
    );
  }
}

/// Starts an expense recorded on [day of the month] from its start until
/// stopped or ended.
class RepeatingExpenseSheet extends ConsumerStatefulWidget {
  const RepeatingExpenseSheet({super.key, required this.onStarted});

  final VoidCallback onStarted;

  @override
  ConsumerState<RepeatingExpenseSheet> createState() => _RepeatingExpenseSheetState();
}

class _RepeatingExpenseSheetState extends ConsumerState<RepeatingExpenseSheet> {
  late final _form = ExpenseForm(
    branchId: switch (ref.read(deskSessionProvider)) {
      DeskSignedIn(branch: final branch?) => branch.id,
      _ => null,
    },
  );
  late final _day = TextEditingController(text: '${ref.read(clock.todayProvider).day.clamp(1, 28)}');
  late LocalDate _startsOn = ref.read(clock.todayProvider);
  LocalDate? _endsOn;
  var _busy = false;
  Map<String, List<String>> _fieldErrors = const {};
  String? _error;

  static const _shownByField = {
    'expense_category_id',
    'amount',
    'method',
    'branch_id',
    'payee',
    'note',
    'day_of_month',
    'starts_on',
    'ends_on',
  };

  @override
  void dispose() {
    _form.dispose();
    _day.dispose();
    super.dispose();
  }

  Future<LocalDate?> _pick(LocalDate initial, LocalDate first) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.toDateTime(),
      firstDate: first.toDateTime(),
      lastDate: first.addDays(5 * 365).toDateTime(),
    );
    return picked == null ? null : LocalDate.of(picked);
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final languageCode = ref.read(languageCodeProvider);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final built = _form.build();
    final expense = built.expense;
    final day = int.tryParse(_day.text.trim());
    if (expense == null || day == null) {
      setState(
        () => _fieldErrors = {
          if (expense == null) built.field!: [built.field == 'amount' ? l10n.payAmountInvalid : l10n.expenseChooseCategory],
          if (day == null) 'day_of_month': [l10n.repeatingDay],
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
      final started = await ref
          .read(expensesRepositoryProvider)
          .addRepeating(expense, dayOfMonth: day, startsOn: _startsOn, endsOn: _endsOn);
      widget.onStarted();
      navigator.pop();
      messenger
        ..removeCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(l10n.repeatingStarted(started.amount.format(languageCode), started.categoryName, started.dayOfMonth))),
        );
    } on ValidationFailure catch (failure) {
      if (!mounted) return;
      final general = failure.fieldErrors.entries.where((entry) => !_shownByField.contains(entry.key)).firstOrNull;
      setState(() {
        _busy = false;
        _fieldErrors = failure.fieldErrors;
        _error =
            general?.value.firstOrNull ?? (failure.fieldErrors.keys.any(_shownByField.contains) ? null : failureMessage(l10n, failure));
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
    final today = ref.watch(clock.todayProvider);
    Widget? errorLine(String field) => switch (_fieldErrors[field]?.firstOrNull) {
      final String message => Text(message, style: textTheme.bodySmall?.copyWith(color: AppColors.danger)),
      null => null,
    };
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
                  const Icon(Icons.event_repeat_rounded),
                  const SizedBox(width: 10),
                  Expanded(child: Text(l10n.repeatingTitle, style: textTheme.titleLarge)),
                ],
              ),
              const SizedBox(height: 6),
              Text(l10n.repeatingBody, style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
              const SizedBox(height: 20),
              ExpenseFields(form: _form, busy: _busy, fieldErrors: _fieldErrors, onChanged: () => setState(() => _fieldErrors = const {})),
              const SizedBox(height: 12),
              TextField(
                key: const Key('repeating-day'),
                controller: _day,
                enabled: !_busy,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                onChanged: (_) => setState(() => _fieldErrors = const {}),
                decoration: InputDecoration(
                  labelText: l10n.repeatingDay,
                  prefixIcon: const Icon(Icons.calendar_month_outlined),
                  errorText: _fieldErrors['day_of_month']?.firstOrNull,
                  errorMaxLines: 3,
                ),
              ),
              ListTile(
                key: const Key('repeating-starts-on'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_rounded),
                title: Text(l10n.repeatingStartsOn),
                subtitle: errorLine('starts_on'),
                trailing: Text(dates.date(_startsOn), style: textTheme.titleSmall),
                onTap: _busy
                    ? null
                    : () async {
                        final picked = await _pick(_startsOn, today);
                        if (picked != null && mounted) setState(() => _startsOn = picked);
                      },
              ),
              ListTile(
                key: const Key('repeating-ends-on'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_available_rounded),
                title: Text(l10n.repeatingEndsOn),
                subtitle: errorLine('ends_on'),
                trailing: Text(_endsOn == null ? l10n.repeatingNoEnd : dates.date(_endsOn!), style: textTheme.titleSmall),
                onTap: _busy
                    ? null
                    : () async {
                        final picked = await _pick(_endsOn ?? _startsOn, today);
                        if (picked != null && mounted) setState(() => _endsOn = picked);
                      },
                onLongPress: _busy ? null : () => setState(() => _endsOn = null),
              ),
              if (_error case final error?) ...[
                const SizedBox(height: 12),
                Text(error, style: textTheme.bodyMedium?.copyWith(color: AppColors.danger)),
              ],
              const SizedBox(height: 20),
              PrimaryButton(key: const Key('save-repeating'), label: l10n.repeatingSave, isLoading: _busy, onPressed: _busy ? null : _save),
            ],
          ),
        ),
      ),
    );
  }
}
