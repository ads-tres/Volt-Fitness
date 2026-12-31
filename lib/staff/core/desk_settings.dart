import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/network/api_client.dart';
import '../../core/network/json.dart';
import '../../core/network/package_refusals.dart';
import 'desk_session.dart';

/// The parts of the gym platform a gym may do without (ADR 0081 and 0082).
enum DeskFeature {
  classes('classes'),
  training('training'),
  progress('progress'),
  shifts('shifts'),
  shop('shop'),
  invoices('invoices'),
  onlinePayments('online_payments'),
  offers('offers'),
  leads('leads'),
  staffPay('staff_pay'),
  insights('insights');

  const DeskFeature(this.apiName);

  final String apiName;
}

enum FeatureState {
  included,

  /// Gone from the gym's plan, or switched off by its owners, with something
  /// still there to see and finish: nothing new is started.
  finishing,
  notIncluded,
}

/// What the gym has of the platform. The API checks every call again; this
/// only keeps what it would refuse off the screen.
final class DeskPackage {
  const DeskPackage([this._states = const {}]);

  /// What `GET settings` says as `package`. States a newer API adds count
  /// as included, so nothing disappears by mistake.
  factory DeskPackage.fromJson(Map<String, dynamic>? json) {
    final features = json?.optional<Map<String, dynamic>>('features') ?? const <String, dynamic>{};
    return DeskPackage({
      for (final feature in DeskFeature.values)
        if (features[feature.apiName] case final String state)
          feature: switch (state) {
            'finishing' => FeatureState.finishing,
            'not_included' => FeatureState.notIncluded,
            _ => FeatureState.included,
          },
    });
  }

  final Map<DeskFeature, FeatureState> _states;

  /// Until the API says, a gym has everything but shifts, which change what
  /// trainers may do themselves, and staff pay, which an API from before
  /// either has no word for.
  FeatureState stateOf(DeskFeature feature) =>
      _states[feature] ?? (_onlyOnceTold.contains(feature) ? FeatureState.notIncluded : FeatureState.included);

  static const _onlyOnceTold = {DeskFeature.shifts, DeskFeature.staffPay};

  /// Whether there is anything of it to see.
  bool shows(DeskFeature feature) => stateOf(feature) != FeatureState.notIncluded;

  /// Whether something new may be started with it: sold, added or recorded.
  bool starts(DeskFeature feature) => stateOf(feature) == FeatureState.included;
}

/// What the desk's gym has (`GET settings`), asked again when the gym
/// changes and when the API refuses something for not being included.
final deskPackageLoadProvider = FutureProvider<DeskPackage>((ref) async {
  ref
    ..watch(packageRefusalsProvider)
    ..watch(deskSessionProvider.select((session) => session is DeskSignedIn ? session.gym?.slug : null));
  final session = ref.read(deskSessionProvider);
  if (session is! DeskSignedIn || session.gym == null) return const DeskPackage();
  final data = dataObject(await ref.watch(apiClientProvider).get(deskPath(session, '/settings')));
  return readResponse(() => DeskPackage.fromJson(data.optional<Map<String, dynamic>>('package')));
});

/// The same, for screens: everything until it has loaded.
final deskPackageProvider = Provider<DeskPackage>(
  (ref) => ref.watch(deskPackageLoadProvider).value ?? const DeskPackage(),
);
