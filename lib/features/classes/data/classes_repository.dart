import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money/money.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';
import '../../../core/network/package_refusals.dart';
import '../../../core/tenant/gym_path.dart';
import '../../../core/tenant/selected_organization.dart';
import '../../payments/data/billing_json.dart';
import '../../payments/data/billing_repository.dart';
import '../../payments/domain/billing.dart';
import '../domain/classes.dart';
import 'classes_json.dart';

/// Group classes at the selected gym, as the members-app contract has it
/// (the gym platform's ADR 0055). Every call throws a `Failure` when it
/// fails.
final class ClassesRepository {
  ClassesRepository(this._api, this._gym);

  final ApiClient _api;
  final String? Function() _gym;

  String _path(String path) => gymPath(_gym(), path);

  /// The classes from today for two weeks, soonest first, cancelled ones
  /// left out. Each says whether the member can book it, and why not.
  Future<List<GroupClass>> timetable() async {
    final response = await _api.get(_path('/classes'));
    return readResponse(
      () => [
        for (final groupClass in (response! as Map<String, dynamic>).objects('data')) groupClassFromJson(groupClass),
      ],
    );
  }

  /// Books a place: `booked`, or `waiting` when the class is full.
  Future<ClassBooking> book(String classId) async {
    final data = dataObject(await _api.post(_path('/classes/$classId/book')));
    return readResponse(() => classBookingFromJson(data));
  }

  /// Gives up a place, or leaves the waiting list. Once it is too late to be
  /// free, [fee] is what the member agreed to pay; without it, or when it
  /// costs something else by now, a `ValidationFailure` on `fee`.
  Future<ClassBooking> cancel(String bookingId, {Money? fee}) async {
    final data = dataObject(
      await _api.post(
        _path('/class-bookings/$bookingId/cancel'),
        body: fee == null ? null : {'fee': fee.asSent},
      ),
    );
    return readResponse(() => classBookingFromJson(data));
  }

  /// The member's places, newest first: the first page of 25, which holds
  /// those still to come.
  Future<List<ClassBooking>> bookings() async {
    final response = await _api.get(_path('/class-bookings'));
    return readResponse(
      () => [for (final booking in (response! as Map<String, dynamic>).objects('data')) classBookingFromJson(booking)],
    );
  }

  /// The member's class passes, newest first.
  Future<List<ClassPass>> passes() async {
    final response = await _api.get(_path('/class-passes'));
    return readResponse(
      () => [for (final pass in (response! as Map<String, dynamic>).objects('data')) classPassFromJson(pass)],
    );
  }

  /// The class passes on sale, cheapest first, each with what this member
  /// pays. With [promoCode], also with the code; a code that can't be used
  /// is a `ValidationFailure` on `promo_code`.
  Future<ClassPassShop> passShop({String? promoCode}) async {
    final response = await _api.get(_path('/class-pass-types'), query: {'promo_code': ?promoCode});
    return readResponse(() => classPassShopFromJson(response! as Map<String, dynamic>));
  }

  /// Buys [typeId] at [branchId], with [promoCode]'s price when given;
  /// once paid, it is the member's pass from that day.
  Future<PaymentAttempt> buyPass(String typeId, {required String branchId, String? promoCode}) async {
    final data = dataObject(
      await _api.post(
        _path('/class-pass-types/$typeId/purchase'),
        body: {'branch_id': int.tryParse(branchId) ?? branchId, 'promo_code': ?promoCode},
      ),
    );
    return readResponse(() => paymentAttemptFromJson(data));
  }

  /// Pays what is owed on a pass sold at the desk, or, in parts, what [pay]
  /// says: its open link or a new one.
  Future<PaymentAttempt> payPass(String passId, {PayWhat? pay}) async {
    final data = dataObject(
      await _api.post(_path('/class-passes/$passId/payment-link'), body: pay == null ? null : {'pay': pay.api}),
    );
    return readResponse(() => paymentAttemptFromJson(data));
  }
}

final classesRepositoryProvider = Provider<ClassesRepository>(
  (ref) => ClassesRepository(ref.watch(apiClientProvider), () => ref.read(selectedOrganizationProvider)?.id),
);

final timetableProvider = FutureProvider.autoDispose<List<GroupClass>>((ref) {
  ref.watch(selectedOrganizationProvider.select((organization) => organization?.id));
  return ref.watch(classesRepositoryProvider).timetable();
});

final classBookingsProvider = FutureProvider.autoDispose<List<ClassBooking>>((ref) {
  ref.watch(selectedOrganizationProvider.select((organization) => organization?.id));
  return ref.watch(classesRepositoryProvider).bookings();
});

final classPassesProvider = FutureProvider.autoDispose<List<ClassPass>>((ref) {
  ref.watch(selectedOrganizationProvider.select((organization) => organization?.id));
  return ref.watch(classesRepositoryProvider).passes();
});

final classPassShopProvider = FutureProvider.autoDispose<ClassPassShop>((ref) {
  ref.watch(packageRefusalsProvider.select((refusals) => refusals.changes));
  ref.watch(selectedOrganizationProvider.select((organization) => organization?.id));
  return ref.watch(classesRepositoryProvider).passShop(promoCode: ref.watch(promoCodeProvider));
});
