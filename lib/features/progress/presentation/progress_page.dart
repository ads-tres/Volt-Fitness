import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/controls.dart';
import '../../../core/design/widgets/feedback.dart';
import '../../../core/design/widgets/surfaces.dart';
import '../../../core/errors/failure.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/progress/progress_source.dart';
import '../../../core/progress/progress_view.dart';
import '../data/progress_repository.dart';

/// The member's own progress (ADR 0074). They record their own measurements
/// and can delete those; their trainer's show too, marked as theirs.
class ProgressPage extends ConsumerWidget {
  const ProgressPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final overview = ref.watch(progressProvider);
    final container = ProviderScope.containerOf(context, listen: false);

    return SoftBackground(
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () {
            refreshProgress(ref.invalidate);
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
                AsyncData(:final value) => ProgressView(
                  overview: value,
                  source: ProgressSource(
                    repository: ref.watch(progressRepositoryProvider),
                    goals: goalsProvider,
                    measurements: measurementsProvider,
                    series: measureSeriesProvider.call,
                    reload: () => refreshProgress(container.invalidate),
                    mayDelete: (measurement) => measurement.isByMember,
                  ),
                ),
                AsyncError(:final error) => LoadFailedCard(
                  failure: error is Failure ? error : const UnexpectedFailure(),
                  onRetry: () => refreshProgress(ref.invalidate),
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
