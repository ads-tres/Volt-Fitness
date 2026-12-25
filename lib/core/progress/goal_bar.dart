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
      color: goal.status == GoalStatus.missed ? AppColors.danger : context.brand.primary,
      backgroundColor: AppColors.line,
    ),
  );
}

/// The latest weight, or the first measure measured, and its change: "Weight
/// 79.1 kg · −2.9 kg since Oct 25". Null when nothing is measured.
String? latestInShort(AppLocalizations l10n, DateText dates, ProgressOverview overview) {
  final measured = overview.measured;
  final measure = measured.where((measure) => measure.key == 'weight').firstOrNull ?? measured.firstOrNull;
  if (measure == null) return null;
  final latest = overview.latest[measure.key]!;
  return [
    '${measure.label} ${measure.format(latest.value)}',
    if (latest.takenOn != latest.firstTakenOn)
      '${measure.change(latest.change)} ${l10n.progressSince(dates.dayMonth(latest.firstTakenOn))}',
  ].join(' · ');
}
