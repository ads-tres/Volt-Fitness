import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;

import '../../../core/network/api_client.dart';
import '../../../core/network/package_refusals.dart';
import '../../../core/progress/progress.dart';
import '../../../core/progress/progress_repository.dart';
import '../../../core/tenant/gym_path.dart';
import '../../../core/tenant/selected_organization.dart';

/// The member's own measurements and goals at the selected gym, as the
/// members-app contract has them.
final class MyProgressRepository extends ProgressRepository {
  const MyProgressRepository(super.api, this._gym);

  final String? Function() _gym;

  @override
  String pathOf(String what) => gymPath(_gym(), '/$what');

  @override
  String measurementPath(String id) => gymPath(_gym(), '/measurements/$id');

  @override
  String stopGoalPath(String goalId) => gymPath(_gym(), '/goals/$goalId/stop');
}

final progressRepositoryProvider = Provider<ProgressRepository>(
  (ref) => MyProgressRepository(ref.watch(apiClientProvider), () => ref.read(selectedOrganizationProvider)?.id),
);

final progressProvider = FutureProvider.autoDispose<ProgressOverview>((ref) {
  ref.watch(packageRefusalsProvider.select((refusals) => refusals.changes));
  ref.watch(selectedOrganizationProvider.select((organization) => organization?.id));
  return ref.watch(progressRepositoryProvider).overview();
});

final measurementsProvider = FutureProvider.autoDispose<List<Measurement>>((ref) {
  ref.watch(selectedOrganizationProvider.select((organization) => organization?.id));
  return ref.watch(progressRepositoryProvider).measurements();
});

final goalsProvider = FutureProvider.autoDispose<List<Goal>>((ref) {
  ref.watch(selectedOrganizationProvider.select((organization) => organization?.id));
  return ref.watch(progressRepositoryProvider).goals();
});

final measureSeriesProvider = FutureProvider.autoDispose.family<List<Measurement>, String>((ref, measure) {
  ref.watch(selectedOrganizationProvider.select((organization) => organization?.id));
  return ref.watch(progressRepositoryProvider).series(measure);
});

/// Everything progress shows, to load again after a change.
void refreshProgress(void Function(ProviderOrFamily provider) invalidate) {
  invalidate(progressProvider);
  invalidate(measurementsProvider);
  invalidate(goalsProvider);
  invalidate(measureSeriesProvider);
}
