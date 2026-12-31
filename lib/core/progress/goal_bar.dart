import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';
import '../design/brand.dart';
import '../design/tokens.dart';
import '../time/date_text.dart';
import 'progress.dart';

/// How far a goal has come, as a bar.
class GoalBar extends StatelessWidget {
  const GoalBar({super.key, required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(99),
    child: LinearProgressIndicator(
      value: goal.progress,
      minHeight: 6,
      color: goal.status == GoalStatus.missed ? AppColors.attention : context.brand.primary,
      backgroundColor: AppColors.line,
    ),
  );
}

/// Weight where it is measured, otherwise the first measure measured. Null
/// when nothing is.
Measure? mainMeasure(ProgressOverview overview) {
  final measured = overview.measured;
  return measured.where((measure) => measure.key == 'weight').firstOrNull ?? measured.firstOrNull;
}

/// "2.9 kg less since Nov 1", or the day when it was measured on one day
/// only.
String changeInShort(AppLocalizations l10n, DateText dates, Measure measure, LatestValue latest) {
  if (latest.takenOn == latest.firstTakenOn) return dates.dayMonth(latest.takenOn);
  final since = dates.dayMonth(latest.firstTakenOn);
  return switch (latest.change) {
    < 0 => l10n.progressLess(measure.format(-latest.change), since),
    > 0 => l10n.progressMoreSince(measure.format(latest.change), since),
    _ => l10n.progressSame(since),
  };
}

/// The latest weight, or the first measure measured, and its change:
/// "Weight, 79.1 kg · 2.9 kg less since Oct 25". Null when nothing is
/// measured.
String? latestInShort(AppLocalizations l10n, DateText dates, ProgressOverview overview) {
  final measure = mainMeasure(overview);
  if (measure == null) return null;
  final latest = overview.latest[measure.key]!;
  return '${l10n.measureNow(measure.label, measure.format(latest.value))} · '
      '${changeInShort(l10n, dates, measure, latest)}';
}
