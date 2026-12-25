import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;

import '../../../../core/network/api_client.dart';
import '../../../../core/progress/progress.dart';
import '../../../../core/progress/progress_repository.dart';
import '../../../core/desk_session.dart';

/// One member's measurements and goals, for the staff who may see them (the
/// gym platform's ADR 0074): owners, managers of the member's home branch,
/// and trainers with training with the member that isn't cancelled. Anyone
/// else gets a `ForbiddenFailure`.
final class DeskProgressRepository extends ProgressRepository {
  const DeskProgressRepository(super.api, this._session, this.memberId);

  final DeskSession Function() _session;
  final int memberId;

  @override
  String pathOf(String what) => deskPath(_session(), '/members/$memberId/$what');

  @override
  String measurementPath(String id) => deskPath(_session(), '/measurements/$id');

  @override
  String stopGoalPath(String goalId) => deskPath(_session(), '/progress-goals/$goalId/stop');
}

/// Each is one member's, by id.
final deskProgressRepositoryProvider = Provider.family<ProgressRepository, int>(
  (ref, memberId) =>
      DeskProgressRepository(ref.watch(apiClientProvider), () => ref.read(deskSessionProvider), memberId),
);

final memberProgressProvider = FutureProvider.autoDispose.family<ProgressOverview, int>(
  (ref, memberId) => ref.read(deskProgressRepositoryProvider(memberId)).overview(),
);

final memberMeasurementsProvider = FutureProvider.autoDispose.family<List<Measurement>, int>(
  (ref, memberId) => ref.read(deskProgressRepositoryProvider(memberId)).measurements(),
);

final memberGoalsProvider = FutureProvider.autoDispose.family<List<Goal>, int>(
  (ref, memberId) => ref.read(deskProgressRepositoryProvider(memberId)).goals(),
);

/// The days one measure was measured, for its chart.
final memberMeasureProvider = FutureProvider.autoDispose.family<List<Measurement>, ({int memberId, String measure})>(
  (ref, of) => ref.read(deskProgressRepositoryProvider(of.memberId)).series(of.measure),
);

/// Everything the member's progress shows, to load again after a change.
void reloadMemberProgress(void Function(ProviderOrFamily provider) invalidate, int memberId) {
  invalidate(memberProgressProvider(memberId));
  invalidate(memberMeasurementsProvider(memberId));
  invalidate(memberGoalsProvider(memberId));
  invalidate(memberMeasureProvider);
}
