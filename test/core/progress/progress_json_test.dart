import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/progress/progress.dart';
import 'package:gym_mobile/core/progress/progress_json.dart';
import 'package:gym_mobile/core/time/local_date.dart';

import '../../support/progress_shapes.dart';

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
    expect(weight.format(82), '82 kg');
    expect(weight.format(79.1), '79.1 kg');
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

  test('a goal whose day passed is still open: it can be reached late, or stopped', () {
    final missed = goalFromJson(goalOf(extra: {'status': 'missed', 'by_on': '2026-10-01'}));
    expect((missed.status, missed.isOpen), (GoalStatus.missed, true));
    expect(goalFromJson(goalOf(extra: {'status': 'reached'})).isOpen, isFalse);
  });

  test('a measurement tells which staff member recorded it, or that the member did', () {
    final own = measurementFromJson(measurementOf());
    expect((own.isByMember, own.recordedBy, own.recordedById), (true, null, null));
    final byStaff = measurementFromJson(
      measurementOf(
        extra: {
          'recorded_by': {'id': 3, 'name': 'Dawit Tesfaye'},
          'note': '  ',
        },
      ),
    );
    expect((byStaff.isByMember, byStaff.recordedBy, byStaff.recordedById), (false, 'Dawit Tesfaye', 3));
    expect(byStaff.note, isNull);
  });
}
