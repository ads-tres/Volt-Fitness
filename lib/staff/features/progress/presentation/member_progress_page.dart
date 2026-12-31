import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/progress/progress_source.dart';
import '../../../../core/progress/progress_view.dart';
import '../../../core/desk_settings.dart';
import '../../../core/page_bar.dart';
import '../../../core/paged_list.dart';
import '../../desk/data/new_member_repository.dart';
import '../../member/data/member_profile_repository.dart';
import '../../training/data/desk_training_repository.dart';
import '../data/desk_progress_repository.dart';

/// One member's progress, for their trainer, owners and managers: they
/// record what they measured and set goals. Owners and managers can delete
/// any measurement, a trainer those they recorded.
class MemberProgressPage extends ConsumerWidget {
  const MemberProgressPage({super.key, required this.memberId});

  final int memberId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final profile = ref.watch(memberProfileProvider(memberId));
    final overview = ref.watch(memberProgressProvider(memberId));
    final container = ProviderScope.containerOf(context, listen: false);

    void reload() => reloadMemberProgress(container.invalidate, memberId);

    final mayDeleteAny = ref.watch(deskRolesProvider).mayCancel;
    // A trainer is only given their own training, so its trainer is them:
    // signing in doesn't tell their staff id.
    final myId = mayDeleteAny ? null : ref.watch(memberTrainingProvider(memberId)).value?.firstOrNull?.trainerId;

    return Scaffold(
      appBar: PageBar(title: l10n.progressTitle),
      body: RefreshIndicator(
        onRefresh: () {
          reload();
          return ref.read(memberProgressProvider(memberId).future).then((_) {}, onError: (_) {});
        },
        child: ListView(
          key: const Key('member-progress-page'),
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: switch ((profile, overview)) {
            (AsyncData(value: final member), AsyncData(value: final progress)) => [
              Text(member.name, style: textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(l10n.deskProgressWho, style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
              const SizedBox(height: 16),
              ProgressView(
                overview: progress,
                source: ProgressSource(
                  repository: ref.watch(deskProgressRepositoryProvider(memberId)),
                  goals: memberGoalsProvider(memberId),
                  measurements: memberMeasurementsProvider(memberId),
                  series: (measure) => memberMeasureProvider((memberId: memberId, measure: measure)),
                  reload: reload,
                  mayDelete: (measurement) => mayDeleteAny || (myId != null && measurement.recordedById == myId),
                  mayRecord: ref.watch(deskPackageProvider).starts(DeskFeature.progress),
                  memberName: member.name,
                ),
              ),
            ],
            (AsyncError(:final error), _) || (_, AsyncError(:final error)) => [
              LoadFailedCard(
                failure: error is Failure ? error : const UnexpectedFailure(),
                onRetry: () {
                  ref.invalidate(memberProfileProvider(memberId));
                  reload();
                },
              ),
            ],
            _ => const [listLoading],
          },
        ),
      ),
    );
  }
}
