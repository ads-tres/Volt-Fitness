import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/design/brand.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/controls.dart';
import '../../../core/design/widgets/feedback.dart';
import '../../../core/design/widgets/surfaces.dart';
import '../../../core/errors/failure.dart';
import '../../../core/errors/failure_messages.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/time/date_text.dart';
import '../../../l10n/app_localizations.dart';
import '../data/progress_repository.dart';
import '../domain/progress.dart';
import 'goal_sheet.dart';
import 'progress_card.dart';
import 'progress_chart.dart';
import 'record_sheet.dart';

String goalStatusLabel(AppLocalizations l10n, GoalStatus status) => switch (status) {
  GoalStatus.active => l10n.progressGoalActive,
  GoalStatus.reached => l10n.progressGoalReached,
  GoalStatus.missed => l10n.progressGoalMissed,
  GoalStatus.stopped => l10n.progressGoalStatusStopped,
  GoalStatus.unknown => l10n.statusUnknown,
};

/// The member's progress (ADR 0074): the latest of each measure and its
/// change since the first, the BMI, goals with how far each has come, a
/// measure over time, and every day measured. The member records their
/// own; their trainer's show too, marked as theirs.
class ProgressPage extends ConsumerWidget {
  const ProgressPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final overview = ref.watch(progressProvider);

    return SoftBackground(
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () {
            refreshProgress(ref);
            return ref.read(progressProvider.future);
          },
          child: ListView(
            key: const Key('progress'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              ScreenHeader(
                leading: HeaderButton(
                  tooltip: l10n.back,
                  // Opened from a notification there may be nothing to go back to.
                  onPressed: () => context.canPop() ? context.pop() : context.go(AppRoutes.home),
                  child: const Icon(Icons.arrow_back_rounded, color: AppColors.ink),
                ),
                title: l10n.progressTitle,
              ),
              const SizedBox(height: 20),
              switch (overview) {
                AsyncData(:final value) => _Overview(overview: value),
                AsyncError(:final error) => LoadFailedCard(
                  failure: error is Failure ? error : const UnexpectedFailure(),
                  onRetry: () => refreshProgress(ref),
                ),
                _ => const Padding(
                  padding: EdgeInsets.all(48),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
                ),
              },
            ],
          ),
        ),
      ),
    );
  }
}

class _Overview extends ConsumerWidget {
  const _Overview({required this.overview});

  final ProgressOverview overview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final measured = overview.measured;
    // Every goal, open first; the overview's open ones until they load.
    final goals = ref.watch(goalsProvider).value ?? overview.goals;
    final measurements = ref.watch(measurementsProvider).value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (measured.isEmpty)
          AppCard(
            padding: const EdgeInsets.all(20),
            child: Text(
              l10n.progressCardEmpty,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) => Wrap(
              key: const Key('latest'),
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final measure in measured)
                  SizedBox(
                    width: (constraints.maxWidth - 10) / 2,
                    child: _LatestTile(measure: measure, latest: overview.latest[measure.key]!),
                  ),
              ],
            ),
          ),
        if (overview.bmi case final bmi?) ...[
          const SizedBox(height: 10),
          Text(l10n.progressBmi(bmi.toStringAsFixed(1)), style: textTheme.bodyMedium),
        ],
        const SizedBox(height: 18),
        PrimaryButton(label: l10n.progressRecord, onPressed: () => unawaited(showRecordSheet(context, overview))),
        const SizedBox(height: 28),
        SectionHeader(
          l10n.progressGoals,
          action: goalMeasures(overview).isEmpty
              ? null
              : TextButton(
                  onPressed: () => unawaited(showGoalSheet(context, overview)),
                  child: Text(l10n.progressSetGoal),
                ),
        ),
        if (goals.isEmpty)
          AppCard(
            padding: const EdgeInsets.all(20),
            child: Text(
              measured.isEmpty ? l10n.progressGoalNeedsMeasurement : l10n.progressSetGoal,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
          ),
        for (final goal in goals)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _GoalCard(key: Key('goal-${goal.id}'), goal: goal, measure: overview.measure(goal.measure)),
          ),
        if (measured.isNotEmpty) ...[
          const SizedBox(height: 18),
          SectionHeader(l10n.progressOverTime),
          _OverTime(measures: measured),
        ],
        const SizedBox(height: 28),
        SectionHeader(l10n.progressMeasurements),
        if (measurements != null && measurements.isEmpty)
          AppCard(
            padding: const EdgeInsets.all(20),
            child: Text(
              l10n.progressNoMeasurements,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
          ),
        for (final measurement in measurements ?? const <Measurement>[])
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _MeasurementCard(
              key: Key('measurement-${measurement.id}'),
              measurement: measurement,
              overview: overview,
            ),
          ),
      ],
    );
  }
}

class _LatestTile extends ConsumerWidget {
  const _LatestTile({required this.measure, required this.latest});

  final Measure measure;
  final LatestValue latest;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final moved = latest.takenOn != latest.firstTakenOn;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(measure.label, style: textTheme.bodySmall),
          Text(measure.format(latest.value), style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
          Text(
            moved
                ? '${measure.change(latest.change)} ${l10n.progressSince(dates.dayMonth(latest.firstTakenOn))}'
                : dates.dayMonth(latest.takenOn),
            style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _GoalCard extends ConsumerStatefulWidget {
  const _GoalCard({super.key, required this.goal, required this.measure});

  final Goal goal;
  final Measure? measure;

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
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.sessionKeep)),
          TextButton(onPressed: () => Navigator.of(context).pop(true), child: Text(l10n.progressStopGoal)),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _stopping = true);
    try {
      await ref.read(progressRepositoryProvider).stopGoal(widget.goal.id);
      refreshProgress(ref);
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
      GoalStatus.reached => context.brand.primary,
      GoalStatus.missed => AppColors.danger,
      _ => AppColors.textSecondary,
    };
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(widget.measure?.label ?? goal.measure, style: textTheme.titleSmall)),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  goalStatusLabel(l10n, goal.status),
                  textAlign: TextAlign.end,
                  style: textTheme.labelLarge?.copyWith(color: statusColor, fontWeight: FontWeight.w600),
                ),
              ),
            ],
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
            Text(l10n.progressGoalSetBy(name), style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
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

/// One measure over time, chosen among those measured.
class _OverTime extends ConsumerStatefulWidget {
  const _OverTime({required this.measures});

  final List<Measure> measures;

  @override
  ConsumerState<_OverTime> createState() => _OverTimeState();
}

class _OverTimeState extends ConsumerState<_OverTime> {
  late String _key = widget.measures.any((measure) => measure.key == 'weight') ? 'weight' : widget.measures.first.key;

  @override
  Widget build(BuildContext context) {
    final measure = widget.measures.where((measure) => measure.key == _key).firstOrNull ?? widget.measures.first;
    final series = ref.watch(measureSeriesProvider(measure.key)).value ?? const <Measurement>[];
    final points = [
      for (final measurement in series)
        if (measurement.values[measure.key] case final value?) (measurement.takenOn, value),
    ];
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final option in widget.measures)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(option.label),
                      selected: option.key == measure.key,
                      onSelected: (_) => setState(() => _key = option.key),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (points.length >= 2)
            ProgressChart(
              key: Key('chart-${measure.key}'),
              points: points,
              color: context.brand.primary,
              label: measure.format,
            )
          else if (points.length == 1)
            Text(measure.format(points.single.$2), style: Theme.of(context).textTheme.titleMedium),
        ],
      ),
    );
  }
}

class _MeasurementCard extends ConsumerStatefulWidget {
  const _MeasurementCard({super.key, required this.measurement, required this.overview});

  final Measurement measurement;
  final ProgressOverview overview;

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
      await ref.read(progressRepositoryProvider).delete(widget.measurement.id);
      refreshProgress(ref);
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
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(dates.date(measurement.takenOn), style: textTheme.titleSmall),
                Text(values.join(' · '), style: textTheme.bodyMedium),
                if (measurement.note case final note?)
                  Text(note, style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
                if (measurement.recordedBy case final name?)
                  Text(
                    l10n.progressRecordedBy(name),
                    style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                  ),
              ],
            ),
          ),
          // Only the member's own can be deleted here; staff delete theirs.
          if (measurement.isMine)
            _deleting
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                  )
                : IconButton(
                    tooltip: l10n.progressDelete,
                    onPressed: () => unawaited(_delete()),
                    icon: const Icon(Icons.delete_outline_rounded),
                  ),
        ],
      ),
    );
  }
}
