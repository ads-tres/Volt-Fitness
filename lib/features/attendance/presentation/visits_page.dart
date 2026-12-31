import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/widgets/controls.dart';
import '../../../core/design/widgets/dial.dart';
import '../../../core/design/widgets/feedback.dart';
import '../../../core/design/widgets/surfaces.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/date_text.dart';
import '../../../core/time/local_date.dart';
import '../data/visits_controller.dart';
import '../domain/visit.dart';
import 'visit_card.dart';

/// Every visit at the selected gym, newest first, under this month as a dial
/// with a mark for each day. Older pages load as the list nears its end.
class VisitsPage extends ConsumerWidget {
  const VisitsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(visitsProvider);
    final controller = ref.read(visitsProvider.notifier);
    final visits = state.visits;

    return AppPage(
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
              child: ScreenHeader(onBack: () => context.pop(), title: context.l10n.visitsTitle),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: controller.refresh,
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
                  itemCount: visits.length + 2,
                  itemBuilder: (context, index) {
                    if (index == 0) return visits.isEmpty ? const SizedBox.shrink() : _ThisMonth(state: state);
                    if (index > visits.length) return _Footer(state: state, onRetry: controller.loadMore);
                    if (index >= visits.length - 3 && !state.reachedEnd && !state.isLoading && state.failure == null) {
                      WidgetsBinding.instance.addPostFrameCallback((_) => controller.loadMore());
                    }
                    return VisitRow(visit: visits[index - 1], lineAbove: index == 1);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// This month as a dial, a mark a day: coloured on the days the member came.
class _ThisMonth extends ConsumerWidget {
  const _ThisMonth({required this.state});

  final VisitsState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final month = ref.watch(dateTextProvider).month(ref.watch(todayProvider));
    LocalDate dayOf(Visit visit) => LocalDate.of(visit.checkedInAt.toLocal());
    // The whole month, for a member who comes more than a page of times.
    if (dayOf(state.visits.last).compareTo(month.first) >= 0 &&
        !state.reachedEnd &&
        !state.isLoading &&
        state.failure == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => ref.read(visitsProvider.notifier).loadMore());
    }
    final came = [
      for (final visit in state.visits)
        if (visit.result == VisitResult.allowed && dayOf(visit).compareTo(month.first) >= 0) dayOf(visit),
    ];

    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 22),
      child: Row(
        children: [
          Dial.days(
            size: 136,
            days: [for (var i = 0; i < month.days; i++) came.contains(month.first.addDays(i))],
            semanticLabel: l10n.visitsInMonthLabel(came.length, month.name),
            child: ExcludeSemantics(child: DialNumber('${came.length}', size: 42)),
          ),
          const SizedBox(width: 22),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Text(
                    l10n.visitsInMonth(came.length, month.name),
                    style: textTheme.titleLarge?.copyWith(fontSize: 20, height: 1.3),
                  ),
                ),
                const SizedBox(height: 6),
                Text(l10n.visitsDialHint, style: textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.state, required this.onRetry});

  final VisitsState state;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (state.failure case final failure?) return LoadFailedCard(failure: failure, onRetry: onRetry);
    if (state.isLoading) return const LoadingNote();
    if (state.visits.isEmpty) return EmptyNote(context.l10n.noVisitsYet);
    return const SizedBox.shrink();
  }
}
