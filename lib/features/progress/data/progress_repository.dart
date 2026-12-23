import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';
import '../../../core/tenant/gym_path.dart';
import '../../../core/tenant/selected_organization.dart';
import '../../../core/time/local_date.dart';
import '../domain/progress.dart';
import 'progress_json.dart';

/// The member's measurements and goals at the selected gym, as the
/// members-app contract has them (the gym platform's ADR 0074). Every call
/// throws a `Failure` when it fails; what the rules refuse is a
/// `ValidationFailure` on the field.
final class ProgressRepository {
  ProgressRepository(this._api, this._gym);

  final ApiClient _api;
  final String? Function() _gym;

  String _path(String path) => gymPath(_gym(), path);

  /// The measures, the latest of each measured, the BMI and the open goals.
  Future<ProgressOverview> overview() async {
    final data = dataObject(await _api.get(_path('/progress')));
    return readResponse(() => progressFromJson(data));
  }

  /// The measurements, newest first: the first page of 50.
  Future<List<Measurement>> measurements() async {
    final response = await _api.get(_path('/measurements'));
    return readResponse(
      () => [for (final item in (response! as Map<String, dynamic>).objects('data')) measurementFromJson(item)],
    );
  }

  /// The days [measure] was measured, oldest first, for a chart. The API
  /// gives 50 a page, so every page is read: the newest days are on the last.
  Future<List<Measurement>> series(String measure) async {
    final days = <Measurement>[];
    for (var page = 1, last = 1; page <= last; page++) {
      final response = await _api.get(_path('/measurements'), query: {'measure': measure, 'page': page});
      last = readResponse(() {
        final json = response! as Map<String, dynamic>;
        days.addAll([for (final item in json.objects('data')) measurementFromJson(item)]);
        return json.optional<Map<String, dynamic>>('meta')?.optional<int>('last_page') ?? 1;
      });
    }
    return days;
  }

  /// Records [values] (keyed by measure) as taken on [takenOn].
  Future<Measurement> record({required LocalDate takenOn, required Map<String, double> values, String? note}) async {
    final data = dataObject(
      await _api.post(
        _path('/measurements'),
        body: {'taken_on': takenOn.toIso(), ...values, if (note != null && note.trim().isNotEmpty) 'note': note.trim()},
      ),
    );
    return readResponse(() => measurementFromJson(data));
  }

  /// Deletes one the member recorded.
  Future<void> delete(String measurementId) => _api.delete(_path('/measurements/$measurementId'));

  /// Every goal, open first, then the newest.
  Future<List<Goal>> goals() async {
    final response = await _api.get(_path('/goals'));
    return readResponse(
      () => [for (final goal in (response! as Map<String, dynamic>).objects('data')) goalFromJson(goal)],
    );
  }

  /// Sets a goal for [measure] from its latest value.
  Future<Goal> setGoal({required String measure, required double target, LocalDate? byOn}) async {
    final data = dataObject(
      await _api.post(_path('/goals'), body: {'measure': measure, 'target': target, 'by_on': ?byOn?.toIso()}),
    );
    return readResponse(() => goalFromJson(data));
  }

  /// Stops following an open goal, whoever set it.
  Future<Goal> stopGoal(String goalId) async {
    final data = dataObject(await _api.post(_path('/goals/$goalId/stop')));
    return readResponse(() => goalFromJson(data));
  }
}

final progressRepositoryProvider = Provider<ProgressRepository>(
  (ref) => ProgressRepository(ref.watch(apiClientProvider), () => ref.read(selectedOrganizationProvider)?.id),
);

final progressProvider = FutureProvider.autoDispose<ProgressOverview>((ref) {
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
void refreshProgress(WidgetRef ref) => ref
  ..invalidate(progressProvider)
  ..invalidate(measurementsProvider)
  ..invalidate(goalsProvider)
  ..invalidate(measureSeriesProvider);
