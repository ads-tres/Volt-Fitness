import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/errors/failure.dart';
import 'package:gym_mobile/core/network/api_client.dart';
import 'package:gym_mobile/core/progress/progress.dart';
import 'package:gym_mobile/core/time/local_date.dart';
import 'package:gym_mobile/staff/core/desk_session.dart';
import 'package:gym_mobile/staff/fake_front_desk.dart';
import 'package:gym_mobile/staff/features/progress/data/desk_progress_repository.dart';
import 'package:gym_mobile/staff/features/training/data/desk_training_repository.dart';

import '../support/progress_shapes.dart';
import '../support/test_doubles.dart';

/// Members' progress through the staff API's paths (the gym platform's ADR
/// 0074), and the rules the desk's fake keeps.
void main() {
  Future<ProviderContainer> desk({StubAdapter? adapter, String phone = FakeFrontDesk.staffPhone}) async {
    final container = ProviderContainer.test(
      overrides: await testOverrides(
        fakeBackend: adapter == null,
        fakeAdapter: FakeFrontDesk(latency: Duration.zero, now: () => testNow),
      ),
    );
    if (adapter != null) container.read(dioProvider).httpClientAdapter = adapter;
    final session = container.read(deskSessionProvider.notifier);
    await session.signIn(
      token: adapter == null ? 'fake-desk-token:$phone' : '9|desk',
      name: 'Demo',
      gyms: [const DeskGym(slug: 'demo-gym', name: 'Demo Gym', role: 'owner', worksAtAllBranches: true)],
    );
    await session.selectBranch(const DeskBranch(id: 1, name: 'Main Branch'));
    return container;
  }

  Matcher refused(String field, String message) =>
      throwsA(isA<ValidationFailure>().having((failure) => failure.fieldErrors[field]?.first, field, message));

  test("reads and changes one member's progress at the staff paths", () async {
    final adapter = StubAdapter(
      (request) => switch ((request.method, request.path)) {
        ('DELETE', _) => jsonResponse(204, null),
        ('GET', '/organizations/demo-gym/members/9/progress') => jsonResponse(200, {
          'data': {
            'measures': <Object>[],
            'latest': <String, Object?>{},
            'bmi': null,
            'goals': [goalOf()],
          },
        }),
        ('GET', _) => jsonResponse(200, {
          'data': <Object>[],
          'meta': {'current_page': 1, 'last_page': 1},
        }),
        ('POST', '/organizations/demo-gym/members/9/measurements') => jsonResponse(201, {'data': measurementOf()}),
        _ => jsonResponse(200, {'data': goalOf()}),
      },
    );
    final container = await desk(adapter: adapter);
    final repository = container.read(deskProgressRepositoryProvider(9));

    expect((await repository.overview()).goals.single.setBy, 'Dawit Tesfaye');
    await repository.measurements();
    await repository.series('weight');
    await repository.goals();
    await repository.record(takenOn: LocalDate.parse('2026-10-14'), values: {'weight': 79.1}, note: ' At the gym ');
    await repository.delete('303');
    await repository.setGoal(measure: 'weight', target: 76, byOn: LocalDate.parse('2026-12-31'));
    await repository.stopGoal('41');

    const member = '/organizations/demo-gym/members/9';
    expect(adapter.requests.map((request) => '${request.method} ${request.path}'), [
      'GET $member/progress',
      'GET $member/measurements',
      'GET $member/measurements',
      'GET $member/goals',
      'POST $member/measurements',
      'DELETE /organizations/demo-gym/measurements/303',
      'POST $member/goals',
      'POST /organizations/demo-gym/progress-goals/41/stop',
    ]);
    expect(adapter.requests[2].queryParameters, {'measure': 'weight', 'page': 1});
    expect(adapter.requests[4].data, {'taken_on': '2026-10-14', 'weight': 79.1, 'note': 'At the gym'});
    expect(adapter.requests[6].data, {'measure': 'weight', 'target': 76.0, 'by_on': '2026-12-31'});
  });

  test('the owner sees any member, a trainer those they train, and the desk nobody', () async {
    final owner = await desk();
    expect((await owner.read(deskProgressRepositoryProvider(1)).overview()).latest, isEmpty);
    expect((await owner.read(deskProgressRepositoryProvider(4)).overview()).latest['weight']!.value, 81.5);

    final dawit = await desk(phone: FakeFrontDesk.trainerPhone);
    expect((await dawit.read(deskProgressRepositoryProvider(4)).overview()).goals.single.measure, 'weight');
    expect(dawit.read(deskProgressRepositoryProvider(3)).overview(), throwsA(isA<ForbiddenFailure>()));

    for (final phone in [FakeFrontDesk.twoGymsPhone, FakeFrontDesk.accountantPhone]) {
      final other = await desk(phone: phone);
      expect(other.read(deskProgressRepositoryProvider(4)).overview(), throwsA(isA<ForbiddenFailure>()));
    }
  });

  test("a trainer's own training with a member tells their staff id, as on what they recorded", () async {
    final container = await desk(phone: FakeFrontDesk.trainerPhone);
    final training = await container.read(deskTrainingRepositoryProvider).of(4);
    final measurements = await container.read(deskProgressRepositoryProvider(4)).measurements();
    expect(training.map((each) => each.trainerId).toSet(), {4});
    expect(
      {for (final measurement in measurements) measurement.id: measurement.recordedById},
      {'504': null, '503': 4, '502': 1, '501': 4},
    );
  });

  test("a trainer deletes what they recorded, not the member's or the owner's; the owner deletes any", () async {
    final trainer = (await desk(phone: FakeFrontDesk.trainerPhone)).read(deskProgressRepositoryProvider(4));
    await trainer.delete('503');
    expect((await trainer.measurements()).map((day) => day.id), ['504', '502', '501']);
    await expectLater(trainer.delete('502'), throwsA(isA<ForbiddenFailure>()));
    await expectLater(trainer.delete('504'), throwsA(isA<ForbiddenFailure>()));

    final owner = (await desk()).read(deskProgressRepositoryProvider(4));
    await owner.delete('504');
    await owner.delete('501');
    expect((await owner.measurements()).map((day) => day.id), ['503', '502']);
  });

  test('a measurement at the target reaches the goal, which can then not be stopped', () async {
    final repository = (await desk(phone: FakeFrontDesk.trainerPhone)).read(deskProgressRepositoryProvider(4));
    final recorded = await repository.record(takenOn: LocalDate.of(testNow), values: {'weight': 78});
    expect((recorded.recordedBy, recorded.recordedById), ('Dawit Tesfaye', 4));
    final goals = await repository.goals();
    expect(goals.map((goal) => goal.status), [GoalStatus.reached, GoalStatus.reached]);
    await expectLater(repository.stopGoal('52'), refused('goal', 'This goal is already reached or stopped.'));
  });

  test('refuses what the API refuses, on its field', () async {
    final repository = (await desk()).read(deskProgressRepositoryProvider(4));
    final today = LocalDate.of(testNow);
    await expectLater(
      repository.record(takenOn: today.addDays(1), values: {'weight': 81}),
      refused('taken_on', "A measurement can't be dated in the future."),
    );
    await expectLater(
      repository.record(takenOn: today, values: {'weight': 500}),
      refused('weight', 'Weight must be from 20 to 400 kg.'),
    );
    await expectLater(
      repository.setGoal(measure: 'weight', target: 75),
      refused('measure', 'There is already a goal for weight. Stop it first.'),
    );
    await expectLater(
      repository.setGoal(measure: 'hips', target: 90),
      refused('measure', "Record the member's hips first, to set a goal from it."),
    );
    await expectLater(
      repository.setGoal(measure: 'waist', target: 91.8),
      refused('target', 'The target is where the member is now. Choose another.'),
    );
    await expectLater(
      repository.setGoal(measure: 'waist', target: 90, byOn: today.addDays(-1)),
      refused('by_on', "The goal's day can't be before today."),
    );
  });
}
