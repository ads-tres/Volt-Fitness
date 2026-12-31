import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/progress/goal_bar.dart';
import '../../../../core/progress/progress.dart';
import '../../../../core/time/date_text.dart';
import '../../../app/staff_routes.dart';

/// The member's progress on their page, opening it in full: the latest
/// weight and its change, and the first open goal.
class MemberProgressTile extends ConsumerWidget {
  const MemberProgressTile({super.key, required this.memberId, required this.overview});

  final int memberId;
  final ProgressOverview overview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final goal = overview.goals.where((goal) => goal.isOpen).firstOrNull;
    final measure = goal == null ? null : overview.measure(goal.measure);
    return TileLine(
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        onTap: () => unawaited(context.push(StaffRoutes.memberProgress(memberId))),
        title: Text(latestInShort(l10n, ref.watch(dateTextProvider), overview) ?? l10n.progressNoMeasurements),
        subtitle: goal == null || measure == null
            ? null
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('${measure.label}: ${measure.format(goal.startValue)} → ${measure.format(goal.target)}'),
                  const SizedBox(height: 6),
                  GoalBar(goal: goal),
                ],
              ),
        trailing: const Chevron(),
      ),
    );
  }
}
