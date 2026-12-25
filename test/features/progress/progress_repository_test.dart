import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/time/local_date.dart';
import 'package:gym_mobile/features/progress/data/progress_repository.dart';

import '../../support/progress_shapes.dart';
import '../../support/test_doubles.dart';

void main() {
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
