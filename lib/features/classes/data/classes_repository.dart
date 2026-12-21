import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';
import '../../../core/tenant/gym_path.dart';
import '../../../core/tenant/selected_organization.dart';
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

  /// Gives up a place up to 2 hours before, or leaves the waiting list.
  Future<ClassBooking> cancel(String bookingId) async {
    final data = dataObject(await _api.post(_path('/class-bookings/$bookingId/cancel')));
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
