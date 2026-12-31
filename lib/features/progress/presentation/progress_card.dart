import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/design/brand.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/surfaces.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/progress/goal_bar.dart';
import '../../../core/time/date_text.dart';
import '../data/progress_repository.dart';

/// Home's way to progress: the latest weight (or the first measure
/// measured) and its change, and the first open goal's bar. Nothing while
/// it loads or if it fails: progress is never in the way of the door.
class ProgressCard extends ConsumerWidget {
  const ProgressCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overview = ref.watch(progressProvider).value;
    // Nor where nothing may be recorded and nothing has been.
    if (overview == null || (!overview.canRecord && overview.measured.isEmpty)) return const SizedBox.shrink();
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final brand = context.brand;
    final dates = ref.watch(dateTextProvider);
    final goal = overview.goals.where((goal) => goal.isOpen).firstOrNull;

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: AppCard(
        key: const Key('progress-card'),
        padding: const EdgeInsets.all(14),
        onTap: () => context.go(AppRoutes.progress),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: brand.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppRadii.tile),
              ),
              child: Icon(Icons.monitor_weight_outlined, color: brand.primary, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.progressTitle, style: textTheme.titleSmall),
                  Text(latestInShort(l10n, dates, overview) ?? l10n.progressCardEmpty, style: textTheme.bodySmall),
                  if (goal != null) ...[const SizedBox(height: 8), GoalBar(goal: goal)],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.arrow_forward_rounded, color: brand.primary),
          ],
        ),
      ),
    );
  }
}
