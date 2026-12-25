import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../design/tokens.dart';
import '../design/widgets/controls.dart';
import '../errors/failure.dart';
import '../errors/failure_messages.dart';
import '../localization/l10n.dart';
import '../time/clock.dart';
import '../time/date_text.dart';
import '../time/local_date.dart';
import 'progress.dart';
import 'progress_source.dart';

/// Shows the sheet to set a goal for a measure already measured, which it
/// starts from. One open goal a measure: those with one aren't offered.
Future<void> showGoalSheet(BuildContext context, ProgressOverview overview, {required ProgressSource source}) {
  // A message about the last change would cover the sheet's button.
  ScaffoldMessenger.of(context).removeCurrentSnackBar();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.card))),
    builder: (context) => _GoalSheet(overview: overview, source: source),
  );
}

/// The measures a goal can be set for: measured, without an open goal.
List<Measure> goalMeasures(ProgressOverview overview) => [
  for (final measure in overview.measured)
    if (!overview.goals.any((goal) => goal.isOpen && goal.measure == measure.key)) measure,
];

class _GoalSheet extends ConsumerStatefulWidget {
  const _GoalSheet({required this.overview, required this.source});

  final ProgressOverview overview;
  final ProgressSource source;

  @override
  ConsumerState<_GoalSheet> createState() => _GoalSheetState();
}

class _GoalSheetState extends ConsumerState<_GoalSheet> {
  late Measure? _measure = goalMeasures(widget.overview).firstOrNull;
  final _target = TextEditingController();
  LocalDate? _byOn;
  var _saving = false;
  Map<String, String> _errors = const {};
  String? _error;

  @override
  void initState() {
    super.initState();
    _target.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _target.dispose();
    super.dispose();
  }

  double? get _targetValue => double.tryParse(_target.text.trim().replaceAll(',', '.'));

  Future<void> _pickDay() async {
    final today = ref.read(todayProvider);
    final picked = await showDatePicker(
      context: context,
      initialDate: (_byOn ?? today.addDays(30)).toDateTime(),
      firstDate: today.toDateTime(),
      lastDate: today.toDateTime().add(const Duration(days: 365 * 3)),
    );
    if (picked != null && mounted) setState(() => _byOn = LocalDate.of(picked));
  }

  Future<void> _save(Measure measure, double target) async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _saving = true;
      _errors = const {};
      _error = null;
    });
    try {
      await widget.source.repository.setGoal(measure: measure.key, target: target, byOn: _byOn);
      widget.source.reload();
      navigator.pop();
      messenger.showSnackBar(SnackBar(content: Text(l10n.progressGoalSet)));
    } on ValidationFailure catch (failure) {
      final errors = {
        for (final MapEntry(:key, :value) in failure.fieldErrors.entries)
          if (value.isNotEmpty) key: value.first,
      };
      if (mounted) {
        setState(() {
          _errors = errors;
          _error = errors['measure'] ?? (errors.isEmpty ? failure.message : null);
        });
      }
    } on Failure catch (failure) {
      if (mounted) setState(() => _error = failureMessage(l10n, failure));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final options = goalMeasures(widget.overview);
    final measure = _measure;
    final target = _targetValue;
    final latest = measure == null ? null : widget.overview.latest[measure.key];

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.progressSetGoal, style: textTheme.headlineSmall),
              if (widget.source.memberName != null) ...[
                const SizedBox(height: 6),
                Text(l10n.deskProgressGoalHelp, style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
              ],
              const SizedBox(height: 16),
              if (options.isEmpty)
                Text(
                  l10n.progressGoalNeedsMeasurement,
                  style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                )
              else ...[
                Text(l10n.progressGoalMeasure, style: textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  key: const Key('goal-measures'),
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final option in options)
                      ChoiceChip(
                        label: Text(option.label),
                        selected: option.key == measure?.key,
                        onSelected: _saving ? null : (_) => setState(() => _measure = option),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                if (measure != null)
                  TextField(
                    key: const Key('goal-target'),
                    controller: _target,
                    enabled: !_saving,
                    keyboardType: TextInputType.numberWithOptions(decimal: measure.decimals > 0),
                    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
                    decoration: InputDecoration(
                      labelText: l10n.progressGoalTarget,
                      suffixText: measure.unit,
                      helperText: latest == null ? null : '${measure.label}: ${measure.format(latest.value)}',
                      errorText: _errors['target'],
                      errorMaxLines: 3,
                    ),
                  ),
                const SizedBox(height: 8),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.flag_outlined),
                  title: Text(l10n.progressGoalByOptional),
                  subtitle: _errors['by_on'] == null
                      ? null
                      : Text(_errors['by_on']!, style: textTheme.bodySmall?.copyWith(color: AppColors.danger)),
                  trailing: Text(
                    _byOn == null ? l10n.progressGoalNoDay : dates.date(_byOn!),
                    style: textTheme.titleSmall,
                  ),
                  onTap: _saving ? null : () => unawaited(_pickDay()),
                ),
                if (_error case final error?) ...[const SizedBox(height: 8), FormMessage(error)],
                const SizedBox(height: 16),
                PrimaryButton(
                  label: l10n.progressSetGoal,
                  isLoading: _saving,
                  onPressed: measure == null || target == null ? null : () => unawaited(_save(measure, target)),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
