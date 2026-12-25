import '../network/api_client.dart';
import '../network/json.dart';
import '../time/local_date.dart';
import 'progress.dart';
import 'progress_json.dart';

/// A member's measurements and goals (the gym platform's ADR 0074). The
/// member and staff call different paths, which each app gives, for the same
/// answers. Every call throws a `Failure` when it fails; what the rules
/// refuse is a `ValidationFailure` on the field.
abstract base class ProgressRepository {
  const ProgressRepository(this._api);

  final ApiClient _api;

  /// The path of the member's `progress`, `measurements` or `goals`.
  String pathOf(String what);

  /// The path of one measurement.
  String measurementPath(String id);

  /// The path that stops a goal.
  String stopGoalPath(String goalId);

  /// The measures, the latest of each measured, the BMI and the open goals.
  Future<ProgressOverview> overview() async {
    final data = dataObject(await _api.get(pathOf('progress')));
    return readResponse(() => progressFromJson(data));
  }

  /// The measurements, newest first: the first page of 50.
  Future<List<Measurement>> measurements() async {
    final response = await _api.get(pathOf('measurements'));
    return readResponse(
      () => [for (final item in (response! as Map<String, dynamic>).objects('data')) measurementFromJson(item)],
    );
  }

  /// The days [measure] was measured, oldest first, for a chart. The API
  /// gives 50 a page, so every page is read: the newest days are on the last.
  Future<List<Measurement>> series(String measure) async {
    final days = <Measurement>[];
    for (var page = 1, last = 1; page <= last; page++) {
      final response = await _api.get(pathOf('measurements'), query: {'measure': measure, 'page': page});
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
        pathOf('measurements'),
        body: {'taken_on': takenOn.toIso(), ...values, if (note != null && note.trim().isNotEmpty) 'note': note.trim()},
      ),
    );
    return readResponse(() => measurementFromJson(data));
  }

  /// Deletes one recorded by mistake: by the member their own, by staff what
  /// they recorded, or any for owners and managers.
  Future<void> delete(String measurementId) => _api.delete(measurementPath(measurementId));

  /// Every goal, open first, then the newest.
  Future<List<Goal>> goals() async {
    final response = await _api.get(pathOf('goals'));
    return readResponse(
      () => [for (final goal in (response! as Map<String, dynamic>).objects('data')) goalFromJson(goal)],
    );
  }

  /// Sets a goal for [measure] from its latest value.
  Future<Goal> setGoal({required String measure, required double target, LocalDate? byOn}) async {
    final data = dataObject(
      await _api.post(pathOf('goals'), body: {'measure': measure, 'target': target, 'by_on': ?byOn?.toIso()}),
    );
    return readResponse(() => goalFromJson(data));
  }

  /// Stops following an open goal, whoever set it.
  Future<Goal> stopGoal(String goalId) async {
    final data = dataObject(await _api.post(stopGoalPath(goalId)));
    return readResponse(() => goalFromJson(data));
  }
}
