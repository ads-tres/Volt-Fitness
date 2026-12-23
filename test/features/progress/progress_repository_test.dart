import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/time/local_date.dart';
import 'package:gym_mobile/features/progress/data/progress_json.dart';
import 'package:gym_mobile/features/progress/data/progress_repository.dart';
import 'package:gym_mobile/features/progress/domain/progress.dart';

import '../../support/test_doubles.dart';

/// A goal as the API's ProgressGoalResource describes it.
Map<String, Object?> goalOf({Map<String, Object?> extra = const {}}) => {
  'id': 41,
  'member_id': 9,
  'measure': 'weight',
  'unit': 'kg',
  'start_value': 82,
  'target': 76,
  'latest_value': 79.1,
  'progress': 0.483,
  'by_on': '2027-02-20',
  'status': 'active',
  'set_by': {'id': 3, 'name': 'Dawit Tesfaye'},
  'set_at': '2026-10-25T09:00:00+03:00',
  'reached_at': null,
  'stopped_at': null,
  ...extra,
};

/// A day's measurements as the API's MeasurementResource describes them.
Map<String, Object?> measurementOf({int id = 303, Map<String, Object?> extra = const {}}) => {
  'id': id,
  'member_id': 9,
  'taken_on': '2026-12-19',
  'values': {'weight': 79.1, 'resting_heart_rate': 62},
  'bmi': 25.8,
  'note': null,
  'recorded_by': null,
  'created_at': '2026-12-19T09:00:00+03:00',
  ...extra,
};

void main() {
  test('reads where the member stands, whole numbers and decimals alike', () {
    final overview = progressFromJson({
      'measures': [
        {'key': 'weight', 'label': 'Weight', 'unit': 'kg', 'least': 20, 'most': 400, 'decimals': 1},
        {
          'key': 'resting_heart_rate',
          'label': 'Resting heart rate',
          'unit': 'bpm',
          'least': 25,
          'most': 220,
          'decimals': 0,
        },
      ],
      'latest': {
        'weight': {
          'value': 79.1,
          'taken_on': '2026-12-19',
          'first_value': 82,
          'first_taken_on': '2026-10-25',
          'change': -2.9,
        },
      },
      'bmi': 25.8,
      'goals': [goalOf()],
    });
    final weight = overview.measure('weight')!;
    expect(weight.format(82), '82.0 kg');
    expect(weight.change(overview.latest['weight']!.change), '−2.9 kg');
    expect(overview.measure('resting_heart_rate')!.format(62), '62 bpm');
    expect(overview.latest['weight']!.firstTakenOn, LocalDate.parse('2026-10-25'));
    expect(overview.latest.containsKey('resting_heart_rate'), isFalse);
    expect(overview.bmi, 25.8);
    expect(overview.goals.single.id, '41');
  });

  test('a member never measured has nothing latest, no BMI and no goals', () {
    final overview = progressFromJson({
      'measures': <Object>[],
      'latest': <String, dynamic>{},
      'bmi': null,
      'goals': <Object>[],
    });
    expect((overview.latest.isEmpty, overview.bmi, overview.goals.isEmpty), (true, null, true));
  });

  test('reads a goal: who set it, by when and where it stands', () {
    final goal = goalFromJson(goalOf());
    expect((goal.status, goal.isOpen, goal.setBy), (GoalStatus.active, true, 'Dawit Tesfaye'));
    expect(goal.byOn, LocalDate.parse('2027-02-20'));

    final own = goalFromJson(goalOf(extra: {'status': 'stopped', 'by_on': null, 'set_by': null, 'latest_value': null}));
    expect((own.status, own.isOpen, own.setBy, own.byOn), (GoalStatus.stopped, false, null, null));
    expect(goalFromJson(goalOf(extra: {'status': 'paused'})).status, GoalStatus.unknown);
  });

  test("a measurement staff recorded isn't the member's", () {
    expect(measurementFromJson(measurementOf()).isMine, isTrue);
    final byStaff = measurementFromJson(
      measurementOf(
        extra: {
          'recorded_by': {'id': 3, 'name': 'Dawit Tesfaye'},
          'note': '  ',
        },
      ),
    );
    expect((byStaff.isMine, byStaff.recordedBy, byStaff.note), (false, 'Dawit Tesfaye', null));
  });

  test("records, deletes, sets and stops in the gym's path", () async {
    final adapter = StubAdapter(
      (request) => switch ((request.method, request.path)) {
        ('DELETE', _) => jsonResponse(204, null),
        ('POST', '/me/gyms/bole-iron-gym/measurements') => jsonResponse(201, {'data': measurementOf()}),
        _ => jsonResponse(200, {'data': goalOf()}),
      },
    );
    final container = await containerWithAdapter(adapter, signedInAs: memberOf([boleGym]));
    final repository = container.read(progressRepositoryProvider);

    await repository.record(takenOn: LocalDate.parse('2026-12-19'), values: {'weight': 79.1}, note: ' ');
    await repository.delete('303');
    await repository.setGoal(measure: 'weight', target: 76);
    await repository.stopGoal('41');

    expect(adapter.requests.map((request) => '${request.method} ${request.path}'), [
      'POST /me/gyms/bole-iron-gym/measurements',
      'DELETE /me/gyms/bole-iron-gym/measurements/303',
      'POST /me/gyms/bole-iron-gym/goals',
      'POST /me/gyms/bole-iron-gym/goals/41/stop',
    ]);
    expect(adapter.requests.first.data, {'taken_on': '2026-12-19', 'weight': 79.1});
    expect(adapter.requests[2].data, {'measure': 'weight', 'target': 76.0});
  });

  test('a chart reads every page, as the newest days come last', () async {
    final adapter = StubAdapter(
      (request) => jsonResponse(200, {
        'data': [measurementOf(id: 300 + (request.queryParameters['page']! as int))],
        'meta': {'current_page': request.queryParameters['page'], 'last_page': 3, 'total': 120},
      }),
    );
    final container = await containerWithAdapter(adapter, signedInAs: memberOf([boleGym]));
    final days = await container.read(progressRepositoryProvider).series('weight');
    expect(days.map((day) => day.id), ['301', '302', '303']);
    expect(adapter.requests.every((request) => request.queryParameters['measure'] == 'weight'), isTrue);
  });
}
