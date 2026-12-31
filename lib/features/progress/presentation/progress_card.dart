import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/design/brand.dart';
import '../../../core/design/volt_icons.dart';
import '../../../core/design/widgets/surfaces.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/progress/goal_bar.dart';
import '../../../core/progress/progress.dart';
import '../../../core/progress/progress_chart.dart';
import '../../../core/time/date_text.dart';
import '../data/progress_repository.dart';

/// Home's way to progress: the latest weight (or the first measure
/// measured) with its line, and how far its goal is, or how it changed.
/// Nothing while it loads or if it fails: progress is never in the way of
/// the door.
class ProgressCard extends ConsumerWidget {
  const ProgressCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(progressProvider).value;
    // Nor where nothing may be recorded and nothing has been.
    if (overview == null || (!overview.canRecord && overview.measured.isEmpty)) return const SizedBox.shrink();
    final l10n = context.l10n;
    void open() => context.go(AppRoutes.progress);

    final measure = mainMeasure(overview);
    if (measure == null) {
      return OpenRow(
        key: const Key('progress-card'),
        leading: const SizedBox(
          width: 60,
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: IconCircle(icon: VoltIcons.scale),
          ),
        ),
        title: l10n.progressTitle,
        subtitle: l10n.progressCardEmpty,
        onTap: open,
      );
    }

    final latest = overview.latest[measure.key]!;
    final goal = overview.goals.where((goal) => goal.isOpen && goal.measure == measure.key).firstOrNull;
    final series = ref.watch(measureSeriesProvider(measure.key)).value;
    final points = [
      for (final measurement in series ?? const <Measurement>[])
        if (measurement.values[measure.key] case final value?) (measurement.takenOn, value),
    ];
    return OpenRow(
      key: const Key('progress-card'),
      leading: SizedBox(
        width: 60,
        child: Align(
          alignment: AlignmentDirectional.centerStart,
          child: Sparkline(
            // From the first to the latest until each day between loads.
            points: points.length >= 2
                ? points
                : [(latest.firstTakenOn, latest.firstValue), (latest.takenOn, latest.value)],
            color: context.brand.primary,
          ),
        ),
      ),
      title: l10n.measureNow(measure.label, measure.format(latest.value)),
      subtitle: goal == null
          ? changeInShort(l10n, ref.watch(dateTextProvider), measure, latest)
          : l10n.goalToGo(measure.format((latest.value - goal.target).abs())),
      onTap: open,
    );
  }
}
