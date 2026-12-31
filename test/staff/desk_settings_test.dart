import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/app/bootstrap.dart';
import 'package:gym_mobile/core/errors/failure.dart';
import 'package:gym_mobile/core/network/api_client.dart';
import 'package:gym_mobile/staff/core/desk_session.dart';
import 'package:gym_mobile/staff/core/desk_settings.dart';
import 'package:gym_mobile/staff/features/numbers/data/numbers_repository.dart';

import '../support/test_doubles.dart';

/// What the gym has of the platform, as `GET settings` says it (the gym
/// platform's ADR 0081 and 0082).
void main() {
  Future<ProviderContainer> desk(StubAdapter adapter) async {
    final container = ProviderContainer.test(retry: noAutomaticRetry, overrides: await testOverrides());
    container.read(dioProvider).httpClientAdapter = adapter;
    final session = container.read(deskSessionProvider.notifier);
    await session.signIn(
      token: '9|desk',
      name: 'Demo',
      gyms: [const DeskGym(slug: 'demo-gym', name: 'Demo Gym', role: 'owner', worksAtAllBranches: true)],
    );
    await session.selectBranch(const DeskBranch(id: 2, name: 'Bole Branch'));
    return container;
  }

  test('a feature is shown while included or finishing, and starts something new only while included', () {
    final package = DeskPackage.fromJson({
      'plan': 'Basic',
      'features': {
        'classes': 'included',
        'training': 'finishing',
        'shop': 'not_included',
        'shifts': 'included',
        'leads': 'something_new',
      },
    });
    (bool, bool) of(DeskFeature feature) => (package.shows(feature), package.starts(feature));

    expect(of(DeskFeature.classes), (true, true));
    expect(of(DeskFeature.training), (true, false));
    expect(of(DeskFeature.shop), (false, false));
    expect(of(DeskFeature.shifts), (true, true));
    expect(of(DeskFeature.leads), (true, true), reason: 'a state the app does not know');
    expect(of(DeskFeature.invoices), (true, true), reason: 'not said');
  });

  test('until the API says, a gym has everything but shifts and staff pay', () {
    for (final package in [const DeskPackage(), DeskPackage.fromJson(null)]) {
      expect(DeskFeature.values.where((feature) => !package.starts(feature)), [
        DeskFeature.shifts,
        DeskFeature.staffPay,
      ]);
    }
  });

  test('is asked again once the API refuses something the gym no longer has', () async {
    var shop = 'included';
    final adapter = StubAdapter(
      (request) => request.path.endsWith('/settings')
          ? jsonResponse(200, {
              'data': {
                'package': {
                  'features': {'shop': shop},
                },
              },
            })
          : jsonResponse(403, {'message': 'Not in the plan.', 'code': 'NOT_IN_PACKAGE'}),
    );
    final container = await desk(adapter);
    container.listen(deskPackageProvider, (_, _) {});
    expect((await container.read(deskPackageLoadProvider.future)).shows(DeskFeature.shop), isTrue);
    expect(adapter.requests.single.path, '/organizations/demo-gym/settings');

    shop = 'not_included';
    await expectLater(
      container.read(apiClientProvider).post('/organizations/demo-gym/shop-sales'),
      throwsA(isA<ForbiddenFailure>()),
    );
    await container.read(deskPackageLoadProvider.future);
    expect(container.read(deskPackageProvider).shows(DeskFeature.shop), isFalse);
    expect(adapter.requests.where((request) => request.path.endsWith('/settings')), hasLength(2));
  });

  test('settings that do not load hide nothing', () async {
    final container = await desk(StubAdapter((_) => jsonResponse(500, {'message': 'Server error.'})));
    container.listen(deskPackageProvider, (_, _) {});
    await expectLater(container.read(deskPackageLoadProvider.future), throwsA(isA<Failure>()));
    expect(container.read(deskPackageProvider).starts(DeskFeature.shop), isTrue);
  });

  test('the minutes a member counts as inside are those in force at the desk\'s branch', () async {
    final adapter = StubAdapter(
      (_) => jsonResponse(200, {
        'data': {
          'own': {'inside_minutes': 60},
          'in_force': {'inside_minutes': 60},
        },
      }),
    );
    final container = await desk(adapter);
    container.listen(insideMinutesProvider, (_, _) {});
    expect(await container.read(insideMinutesProvider.future), 60);
    expect(adapter.requests.single.path, '/organizations/demo-gym/branches/2/rules');
  });
}
