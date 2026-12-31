import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/auth/profile_json.dart';
import 'package:gym_mobile/core/tenant/organization.dart';

void main() {
  final apiJson = {
    'user': {'id': 'u1', 'name': 'Abebe Kebede', 'phone': '+251911234567'},
    'organizations': [
      {
        'id': 'o1',
        'name': 'Bole Iron Gym',
        'role': 'member',
        'branding': {'logo_url': null, 'primary_color': '#0E7C66', 'accent_color': 'teal', 'contact_phone': null},
        'shown_features': ['classes', 42],
        'added_later': true,
      },
    ],
  };

  test('reads the API shape, ignoring unknown fields and bad values', () {
    final profile = profileFromJson(apiJson);

    expect(profile.user.firstName, 'Abebe');
    final gym = profile.organizations.single;
    expect(gym.branding.primaryColor, const Color(0xFF0E7C66));
    expect(gym.branding.accentColor, isNull, reason: 'not #RRGGBB');
    expect(gym.features, {'classes'});
    expect((gym.shows(GymFeature.classes), gym.shows(GymFeature.training)), (true, false));
  });

  test('survives a round trip through the cache', () {
    final profile = profileFromJson(apiJson);
    final again = profileFromJson(profileToJson(profile));

    expect(again.organizations.single.branding.primaryColor, profile.organizations.single.branding.primaryColor);
    expect(again.user.phone, profile.user.phone);
    expect(again.organizations.single.features, {'classes'});
  });

  test('rejects a profile without a user', () {
    expect(() => profileFromJson({'organizations': <Object?>[]}), throwsFormatException);
  });

  test('reads the API\'s user and gyms, knowing each gym by its slug', () {
    final profile = profileFromApi(
      user: {'id': 7, 'name': 'Tigist Haile', 'email': null, 'phone': '+251922345678'},
      gyms: [
        {'slug': 'demo-gym', 'name': 'Demo Gym', 'member': <String, Object?>{}},
      ],
    );

    expect(profile.user.id, '7');
    expect(profile.organization('demo-gym')?.name, 'Demo Gym');
    expect(profileFromJson(profileToJson(profile)).organizations.single.id, 'demo-gym');
  });

  test('a gym has the features the API lists, none when it lists none, and all while it has not said', () {
    Organization gym(Map<String, Object?> extra) => profileFromApi(
      user: {'id': 7, 'name': 'Tigist Haile', 'phone': '+251922345678'},
      gyms: [
        {'slug': 'demo-gym', 'name': 'Demo Gym', ...extra},
      ],
    ).organizations.single;
    List<GymFeature> shown(Organization gym) => GymFeature.values.where(gym.shows).toList();

    expect(
      shown(gym({'features': ['progress', 'online_payments', 'something_new']})),
      [GymFeature.progress, GymFeature.onlinePayments],
    );
    expect(shown(gym({'features': <String>[]})), isEmpty);
    expect(shown(gym({})), GymFeature.values);
  });

  test('a profile kept by an older app, which stored no features, still shows everything', () {
    final kept = profileFromJson({
      'user': {'id': 'u1', 'name': 'Abebe', 'phone': '+251911234567'},
      'organizations': [
        {'id': 'demo-gym', 'name': 'Demo Gym', 'features': <String>[]},
      ],
    });
    expect(GymFeature.values.every(kept.organizations.single.shows), isTrue);
  });
}
