import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../design/brand.dart';
import '../design/tokens.dart';
import '../design/widgets/controls.dart';
import '../design/widgets/end_row.dart';
import '../design/widgets/feedback.dart';
import '../design/widgets/surfaces.dart';
import '../errors/failure.dart';
import '../errors/failure_messages.dart';
import '../localization/l10n.dart';
import '../time/date_text.dart';
import '../../l10n/app_localizations.dart';
import '../design/volt_icons.dart';
import 'goal_bar.dart';
import 'goal_sheet.dart';
import 'progress.dart';
import 'progress_chart.dart';
import 'progress_source.dart';
import 'record_sheet.dart';

String goalStatusLabel(AppLocalizations l10n, GoalStatus status) => switch (status) {
  GoalStatus.active => l10n.progressGoalActive,
  GoalStatus.reached => l10n.progressGoalReached,
  GoalStatus.missed => l10n.progressGoalMissed,
  GoalStatus.stopped => l10n.progressGoalStatusStopped,
  GoalStatus.unknown => l10n.statusUnknown,
};

/// One member's progress (the gym platform's ADR 0074), in the member's app
/// and at the desk: the latest of each measure and its change since the
/// first, the BMI, goals with how far each has come, a measure over time,
/// and every day measured, with who recorded it.
class ProgressView extends ConsumerWidget {
  const ProgressView({super.key, required this.overview, required this.source});

  final ProgressOverview overview;
  final ProgressSource source;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final measured = overview.measured;
    // Every goal, open first; the overview's open ones until they load.
    final goals = ref.watch(source.goals).value ?? overview.goals;
    final measurements = ref.watch(source.measurements).value;
    final byStaff = source.memberName != null;
    final mayRecord = overview.canRecord && source.mayRecord;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (measured.isEmpty) ...[
          EmptyNote(
            !mayRecord
                ? l10n.progressNoMeasurements
                : byStaff
                ? l10n.deskProgressEmpty
                : l10n.progressCardEmpty,
          ),
          if (mayRecord) ...[const SizedBox(height: 18), _RecordButton(overview: overview, source: source)],
        ] else
          _Latest(overview: overview, goals: goals, source: source, mayRecord: mayRecord),
        const SizedBox(height: 28),
        SectionHeader(
          l10n.progressGoals,
          action: !mayRecord || goalMeasures(overview).isEmpty
              ? null
              : TextButton(
                  onPressed: () => unawaited(showGoalSheet(context, overview, source: source)),
                  child: Text(l10n.progressSetGoal),
                ),
        ),
        if (goals.isEmpty)
          EmptyNote(mayRecord && measured.isEmpty ? l10n.progressGoalNeedsMeasurement : l10n.deskProgressNoGoals),
        for (final goal in goals)
          _GoalCard(key: Key('goal-${goal.id}'), goal: goal, measure: overview.measure(goal.measure), source: source),
        const SizedBox(height: 28),
        SectionHeader(l10n.progressMeasurements),
        if (measurements != null && measurements.isEmpty) EmptyNote(l10n.progressNoMeasurements),
        for (final measurement in measurements ?? const <Measurement>[])
          _MeasurementCard(
            key: Key('measurement-${measurement.id}'),
            measurement: measurement,
            overview: overview,
            source: source,
          ),
      ],
    );
  }
}

class _RecordButton extends StatelessWidget {
  const _RecordButton({required this.overview, required this.source});

  final ProgressOverview overview;
  final ProgressSource source;

  @override
  Widget build(BuildContext context) => PrimaryButton(
    label: context.l10n.progressRecord,
    onPressed: () => unawaited(showRecordSheet(context, overview, source: source)),
  );
}

/// One measure in full: its latest value, its change and its line over time,
/// with the goal. The others are rows under it; a tap brings one up.
class _Latest extends ConsumerStatefulWidget {
  const _Latest({required this.overview, required this.goals, required this.source, required this.mayRecord});

  final ProgressOverview overview;
  final List<Goal> goals;
  final ProgressSource source;
  final bool mayRecord;

  @override
  ConsumerState<_Latest> createState() => _LatestState();
}

class _LatestState extends ConsumerState<_Latest> {
  /// The measure's key, once the reader chose one.
  String? _chosen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final overview = widget.overview;
    final measured = overview.measured;
    final measure =
        measured.where((measure) => measure.key == _chosen).firstOrNull ?? mainMeasure(overview) ?? measured.first;
    final latest = overview.latest[measure.key]!;
    final moved = latest.takenOn != latest.firstTakenOn;
    final series = ref.watch(widget.source.series(measure.key)).value ?? const <Measurement>[];
    final points = [
      for (final measurement in series)
        if (measurement.values[measure.key] case final value?) (measurement.takenOn, value),
    ];
    final goal = widget.goals.where((goal) => goal.isOpen && goal.measure == measure.key).firstOrNull;
    final bmi = overview.bmi;
    final height = overview.measure('height');
    final tall = bmi == null || height == null ? null : overview.latest[height.key];
    // The height only says what the BMI is worked out from.
    final others = [
      for (final other in measured)
        if (other.key != measure.key && (tall == null || other.key != height!.key)) other,
    ];

    return Column(
      key: const Key('latest'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(header: true, child: Text(measure.label, style: textTheme.titleSmall)),
        const SizedBox(height: 2),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: BigAmount(
                key: Key('latest-${measure.key}'),
                number: measure.number(latest.value),
                unit: measure.unit,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (moved)
                    Text(
                      changeInShort(l10n, dates, measure, latest),
                      textAlign: TextAlign.end,
                      style: textTheme.labelLarge,
                    ),
                  Text(dates.date(latest.takenOn), textAlign: TextAlign.end, style: textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
        if (points.length >= 2) ...[
          const SizedBox(height: 28),
          ProgressChart(
            key: Key('chart-${measure.key}'),
            points: points,
            color: context.brand.primary,
            label: measure.format,
            day: dates.dayMonth,
            goal: goal == null
                ? null
                : (
                    value: goal.target,
                    label: switch (goal.byOn) {
                      final byOn? => l10n.progressGoalLineBy(measure.format(goal.target), dates.dayMonth(byOn)),
                      null => l10n.progressGoalLine(measure.format(goal.target)),
                    },
                  ),
          ),
        ],
        if (widget.mayRecord) ...[const SizedBox(height: 18), _RecordButton(overview: overview, source: widget.source)],
        const SizedBox(height: 10),
        for (final other in others)
          _MeasureRow(
            key: Key('latest-${other.key}'),
            label: other.label,
            value: other.format(overview.latest[other.key]!.value),
            note: changeInShort(l10n, dates, other, overview.latest[other.key]!),
            line: bmi != null || other != others.last,
            onTap: () => setState(() => _chosen = other.key),
          ),
        if (bmi != null)
          _MeasureRow(
            key: const Key('bmi'),
            label: l10n.progressBmiWord,
            value: bmi.toStringAsFixed(1),
            note: tall == null ? null : l10n.progressAtHeight(height!.format(tall.value)),
            line: false,
          ),
      ],
    );
  }
}

class _MeasureRow extends StatelessWidget {
  const _MeasureRow({
    super.key,
    required this.label,
    required this.value,
    required this.note,
    required this.line,
    this.onTap,
  });

  final String label;
  final String value;
  final String? note;
  final bool line;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return LineRow(
      line: line,
      padding: const EdgeInsets.symmetric(vertical: 9),
      onTap: onTap,
      child: EndRow(
        middle: true,
        start: Text(label, style: textTheme.titleSmall),
        end: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(value, textAlign: TextAlign.end, style: textTheme.titleSmall),
            if (note case final note?) Text(note, textAlign: TextAlign.end, style: textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _GoalCard extends ConsumerStatefulWidget {
  const _GoalCard({super.key, required this.goal, required this.measure, required this.source});

  final Goal goal;
  final Measure? measure;
  final ProgressSource source;

  @override
  ConsumerState<_GoalCard> createState() => _GoalCardState();
}

class _GoalCardState extends ConsumerState<_GoalCard> {
  var _stopping = false;

  Future<void> _stop() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.progressStopGoalTitle),
        content: widget.source.memberName == null ? null : Text(l10n.deskProgressStopHelp),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.sessionKeep)),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.progressStopGoal)),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _stopping = true);
    try {
      await widget.source.repository.stopGoal(widget.goal.id);
      widget.source.reload();
      messenger.showSnackBar(SnackBar(content: Text(l10n.progressGoalStopped)));
    } on Failure catch (failure) {
      final message = switch (failure) {
        ValidationFailure(:final fieldErrors) when fieldErrors.isNotEmpty => fieldErrors.values.first.first,
        _ => failureMessage(l10n, failure),
      };
      messenger.showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted) setState(() => _stopping = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final goal = widget.goal;
    String format(double value) => widget.measure?.format(value) ?? '$value ${goal.unit}';
    final statusColor = switch (goal.status) {
      GoalStatus.reached => AppColors.success,
      GoalStatus.missed => AppColors.attention,
      _ => AppColors.textSecondary,
    };
    return LineRow(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          EndRow(
            start: Text(widget.measure?.label ?? goal.measure, style: textTheme.titleSmall),
            end: Text(
              goalStatusLabel(l10n, goal.status),
              textAlign: TextAlign.end,
              style: textTheme.labelLarge?.copyWith(color: statusColor),
            ),
          ),
          Text(
            [
              '${format(goal.startValue)} → ${format(goal.target)}',
              if (goal.byOn case final byOn?) l10n.progressGoalBy(dates.date(byOn)),
            ].join(' · '),
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: 8),
          GoalBar(goal: goal),
          if (goal.latestValue case final latest? when goal.isOpen) ...[
            const SizedBox(height: 4),
            Text(format(latest), style: textTheme.bodySmall),
          ],
          if (goal.setBy case final name?)
            Text(l10n.progressGoalSetBy(name), style: textTheme.bodySmall)
          else if (widget.source.memberName != null)
            Text(l10n.deskProgressGoalByMember, style: textTheme.bodySmall),
          if (goal.isOpen)
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: _stopping
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                    )
                  : TextButton(onPressed: () => unawaited(_stop()), child: Text(l10n.progressStopGoal)),
            ),
        ],
      ),
    );
  }
}

class _MeasurementCard extends ConsumerStatefulWidget {
  const _MeasurementCard({super.key, required this.measurement, required this.overview, required this.source});

  final Measurement measurement;
  final ProgressOverview overview;
  final ProgressSource source;

  @override
  ConsumerState<_MeasurementCard> createState() => _MeasurementCardState();
}

class _MeasurementCardState extends ConsumerState<_MeasurementCard> {
  var _deleting = false;

  Future<void> _delete() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.progressDeleteTitle),
        content: Text(ref.read(dateTextProvider).date(widget.measurement.takenOn)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.sessionKeep)),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.progressDelete)),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _deleting = true);
    try {
      await widget.source.repository.delete(widget.measurement.id);
      widget.source.reload();
      messenger.showSnackBar(SnackBar(content: Text(l10n.progressDeleted)));
    } on Failure catch (failure) {
      messenger.showSnackBar(SnackBar(content: Text(failure.message ?? failureMessage(l10n, failure))));
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final measurement = widget.measurement;
    final values = [
      for (final measure in widget.overview.measures)
        if (measurement.values[measure.key] case final value?) '${measure.label} ${measure.format(value)}',
    ];
    return LineRow(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(dates.date(measurement.takenOn), style: textTheme.titleSmall),
                Text(values.join(' · '), style: textTheme.bodyMedium),
                if (measurement.note case final note?) Text(note, style: textTheme.bodySmall),
                if (measurement.recordedBy case final name?)
                  Text(l10n.progressRecordedBy(name), style: textTheme.bodySmall)
                else if (widget.source.memberName != null)
                  Text(l10n.deskProgressByMember, style: textTheme.bodySmall),
              ],
            ),
          ),
          if (widget.source.mayDelete(measurement))
            _deleting
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                  )
                : IconButton(
                    tooltip: l10n.progressDelete,
                    onPressed: () => unawaited(_delete()),
                    icon: const Icon(VoltIcons.trash),
                  ),
        ],
      ),
    );
  }
}
