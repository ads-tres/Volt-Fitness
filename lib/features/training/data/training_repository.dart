import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/failure.dart';
import '../../../core/money/money.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';
import '../../../core/network/package_refusals.dart';
import '../../../core/tenant/gym_path.dart';
import '../../../core/tenant/selected_organization.dart';
import '../../../core/time/local_date.dart';
import '../../payments/data/billing_json.dart';
import '../../payments/data/billing_repository.dart';
import '../../payments/domain/billing.dart';
import '../domain/training.dart';
import 'training_json.dart';

/// Personal training at the selected gym, as the members-app contract has
/// it (the gym platform's ADR 0052 to 0054). Every call throws a [Failure]
/// when it fails.
final class TrainingRepository {
  TrainingRepository(this._api, this._gym);

  final ApiClient _api;
  final String? Function() _gym;

  String _path(String path) => gymPath(_gym(), path);

  /// The member's training, newest first.
  Future<List<Training>> trainings() async {
    final response = await _api.get(_path('/training'));
    return readResponse(
      () => [for (final training in (response! as Map<String, dynamic>).objects('data')) trainingFromJson(training)],
    );
  }

  /// One, with its sessions.
  Future<Training> training(String id) async {
    final data = dataObject(await _api.get(_path('/training/$id')));
    return readResponse(() => trainingFromJson(data));
  }

  /// The trainer's free start times on [date] for a session of [minutes].
  /// Empty when they have none that day.
  Future<List<GymTime>> freeTimes(String trainingId, {required LocalDate date, required int minutes}) async {
    final response = await _api.get(
      _path('/training/$trainingId/free-times'),
      query: {'date': date.toIso(), 'minutes': minutes},
    );
    return readResponse(
      () => [
        for (final time in (response! as Map<String, dynamic>).field<List<dynamic>>('data'))
          if (time is String) GymTime.parse(time),
      ],
    );
  }

  /// Asks the trainer for a session at [startsAt], one of the free times.
  /// The trainer confirms or declines it.
  Future<TrainingSession> askForSession(String trainingId, {required GymTime startsAt, required int minutes}) async {
    final data = dataObject(
      await _api.post(_path('/training/$trainingId/sessions'), body: {'starts_at': startsAt.iso, 'minutes': minutes}),
    );
    return readResponse(() => trainingSessionFromJson(data));
  }

  /// Cancels a session asked for or booked. Once it is too late to be free,
  /// [fee] is what the member agreed to pay; without it, or when it costs
  /// something else by now, a `ValidationFailure` on `fee`.
  Future<TrainingSession> cancelSession(String sessionId, {Money? fee}) async {
    final data = dataObject(
      await _api.post(
        _path('/training-sessions/$sessionId/cancel'),
        body: fee == null ? null : {'fee': fee.asSent},
      ),
    );
    return readResponse(() => trainingSessionFromJson(data));
  }

  /// Pays what is owed on the training, or, in parts, what [pay] says: its
  /// open link or a new one.
  Future<PaymentAttempt> pay(String trainingId, {PayWhat? pay}) async {
    final data = dataObject(
      await _api.post(_path('/training/$trainingId/payment-link'), body: pay == null ? null : {'pay': pay.api}),
    );
    return readResponse(() => paymentAttemptFromJson(data));
  }

  /// What the gym sells, cheapest first, each with what this member pays.
  /// With [promoCode], also with the code; a code that can't be used is a
  /// `ValidationFailure` on `promo_code`.
  Future<TrainingShop> shop({String? promoCode}) async {
    final response = await _api.get(_path('/training-packages'), query: {'promo_code': ?promoCode});
    return readResponse(() => trainingShopFromJson(response! as Map<String, dynamic>));
  }

  /// Buys [packageId] with [trainerId] at [branchId], with [promoCode]'s
  /// price when given; once paid, it is the member's training from that day.
  Future<PaymentAttempt> buy(
    String packageId, {
    required String branchId,
    required String trainerId,
    String? promoCode,
  }) async {
    final data = dataObject(
      await _api.post(
        _path('/training-packages/$packageId/purchase'),
        body: {
          'branch_id': int.tryParse(branchId) ?? branchId,
          'trainer_staff_id': int.tryParse(trainerId) ?? trainerId,
          'promo_code': ?promoCode,
        },
      ),
    );
    return readResponse(() => paymentAttemptFromJson(data));
  }
}

final trainingRepositoryProvider = Provider<TrainingRepository>(
  (ref) => TrainingRepository(ref.watch(apiClientProvider), () => ref.read(selectedOrganizationProvider)?.id),
);

final trainingsProvider = FutureProvider.autoDispose<List<Training>>((ref) {
  ref.watch(selectedOrganizationProvider.select((organization) => organization?.id));
  return ref.watch(trainingRepositoryProvider).trainings();
});

final trainingProvider = FutureProvider.autoDispose.family<Training, String>(
  (ref, id) => ref.watch(trainingRepositoryProvider).training(id),
);

final trainingShopProvider = FutureProvider.autoDispose<TrainingShop>((ref) {
  ref.watch(packageRefusalsProvider.select((refusals) => refusals.changes));
  ref.watch(selectedOrganizationProvider.select((organization) => organization?.id));
  return ref.watch(trainingRepositoryProvider).shop(promoCode: ref.watch(promoCodeProvider));
});
