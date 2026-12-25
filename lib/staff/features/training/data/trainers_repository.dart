import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/json.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/time/local_date.dart';
import '../../../core/desk_session.dart';
import '../../../core/paged_list.dart';
import '../../desk/data/new_member_repository.dart';
import '../domain/desk_training.dart';

/// Trainers at the desk's branch, when they work, and their time off (the
/// gym platform's ADR 0054). Every call throws a [Failure]; the API's
/// refusals are [ValidationFailure]s.
final class TrainersRepository {
  const TrainersRepository(this._api, this._session);

  final ApiClient _api;
  final DeskSession Function() _session;

  String _path(String path) => deskPath(_session(), path);

  int get _branchId => switch (_session()) {
    DeskSignedIn(branch: final branch?) => branch.id,
    _ => throw StateError('No branch is chosen'),
  };

  /// Every trainer who works at the desk's branch, by name. Only owners and
  /// managers may list the staff.
  Future<List<DeskTrainer>> fromStaff() async {
    final trainers = <DeskTrainer>[];
    for (var page = 1, more = true; more; page++) {
      final read = deskPageFromJson(
        await _api.get(_path('/staff'), query: {'page': page}),
        (json) => json.optional<String>('role') != 'trainer'
            ? null
            : DeskTrainer(
                id: json.field<int>('id'),
                name: json.field<String>('name'),
                branches: (json.optional<bool>('works_at_all_branches') ?? false)
                    ? null
                    : [
                        for (final branch in json.objects('branches'))
                          (id: branch.field<int>('id'), name: branch.field<String>('name')),
                      ],
              ),
      );
      trainers.addAll(read.items.nonNulls);
      more = read.hasMore;
    }
    return _byName([
      for (final trainer in trainers)
        if (trainer.branches?.any((branch) => branch.id == _branchId) ?? true) trainer,
    ]);
  }

  /// Trainers with training, or a class from [today] to a week on, at the
  /// desk's branch, by name, for staff who can't list the others. A trainer
  /// finds only themselves. The API has no list of trainers for them.
  Future<List<DeskTrainer>> fromTheirWork(LocalDate today) async {
    final packs = await _api.get(_path('/training-packs'));
    final classes = <Map<String, dynamic>>[];
    for (var page = 1, more = true; more; page++) {
      final read = deskPageFromJson(
        await _api.get(
          _path('/group-classes'),
          query: {'from': today.toIso(), 'to': today.addDays(6).toIso(), 'branch_id': _branchId, 'page': page},
        ),
        (json) => json,
      );
      classes.addAll(read.items);
      more = read.hasMore;
    }
    return readResponse(() {
      final work = [...(packs! as Map<String, dynamic>).objects('data'), ...classes];
      return _byName(
        {
          for (final each in work)
            if (each.optional<Map<String, dynamic>>('branch')?.optional<int>('id') == _branchId)
              if (each.optional<Map<String, dynamic>>('trainer') case final trainer?)
                trainer.field<int>('id'): DeskTrainer(
                  id: trainer.field<int>('id'),
                  name: trainer.optional<String>('name') ?? '',
                ),
        }.values.toList(),
      );
    });
  }

  static List<DeskTrainer> _byName(List<DeskTrainer> trainers) => trainers..sort((a, b) => a.name.compareTo(b.name));

  /// The hours they work every week, by weekday and time. None means
  /// whenever the branch is open.
  Future<List<TrainerWindow>> week(int trainerId) async => _week(await _api.get(_path('/trainers/$trainerId/hours')));

  /// Replaces the whole week, for owners and managers.
  Future<List<TrainerWindow>> setWeek(int trainerId, List<TrainerWindow> week) async => _week(
    await _api.put(
      _path('/trainers/$trainerId/hours'),
      body: {
        'hours': [
          for (final window in week)
            {
              'weekday': window.weekday,
              'branch_id': window.branchId,
              'starts_at': window.startsAt,
              'ends_at': window.endsAt,
            },
        ],
      },
    ),
  );

  List<TrainerWindow> _week(Object? response) => readResponse(
    () => [
      for (final window in (response! as Map<String, dynamic>).objects('data'))
        (
          weekday: window.field<int>('weekday'),
          branchId: window.field<int>('branch_id'),
          startsAt: window.field<String>('starts_at'),
          endsAt: window.field<String>('ends_at'),
        ),
    ],
  );

  /// Their time off from today on, the first first.
  Future<List<TrainerTimeOff>> timeOff(int trainerId) async {
    final response = await _api.get(_path('/trainer-time-off'), query: {'trainer_id': trainerId});
    return readResponse(
      () => [
        for (final off in (response! as Map<String, dynamic>).objects('data'))
          (
            id: off.field<int>('id'),
            startsOn: LocalDate.parse(off.field<String>('starts_on')),
            endsOn: LocalDate.parse(off.field<String>('ends_on')),
            reason: off.optional<String>('reason'),
          ),
      ],
    );
  }

  /// Adds time off, for the trainer and for owners and managers. Sessions on
  /// those days are cancelled and their members told; answers how many.
  Future<int> addTimeOff(
    int trainerId, {
    required LocalDate startsOn,
    required LocalDate endsOn,
    String? reason,
  }) async {
    final written = reason?.trim() ?? '';
    final response = await _api.post(
      _path('/trainer-time-off'),
      body: {
        'trainer_staff_id': trainerId,
        'starts_on': startsOn.toIso(),
        'ends_on': endsOn.toIso(),
        if (written.isNotEmpty) 'reason': written,
      },
    );
    final data = dataObject(response);
    return readResponse(() => data.optional<int>('cancelled_sessions') ?? 0);
  }

  /// They work those days after all. Sessions cancelled for it stay so.
  Future<void> removeTimeOff(int timeOffId) => _api.delete(_path('/trainer-time-off/$timeOffId'));
}

final trainersRepositoryProvider = Provider<TrainersRepository>(
  (ref) => TrainersRepository(ref.watch(apiClientProvider), () => ref.read(deskSessionProvider)),
);

/// The trainers to sell training with or to set hours for: everyone at the
/// branch for owners and managers, else those with work there.
final deskTrainersProvider = FutureProvider.autoDispose<List<DeskTrainer>>((ref) {
  final trainers = ref.read(trainersRepositoryProvider);
  return ref.watch(deskRolesProvider).mayManageTrainers
      ? trainers.fromStaff()
      : trainers.fromTheirWork(ref.watch(todayProvider));
});

final trainerWeekProvider = FutureProvider.autoDispose.family<List<TrainerWindow>, int>(
  (ref, trainerId) => ref.read(trainersRepositoryProvider).week(trainerId),
);

final trainerTimeOffProvider = FutureProvider.autoDispose.family<List<TrainerTimeOff>, int>(
  (ref, trainerId) => ref.read(trainersRepositoryProvider).timeOff(trainerId),
);
