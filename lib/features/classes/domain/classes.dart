import '../../../core/time/gym_time.dart';

export '../../../core/time/gym_time.dart';

enum ClassBookingStatus { booked, waiting, cancelled, attended, noShow, unknown }

/// What a place uses (the gym platform's ADR 0057): the member's plan, or a
/// class pass, which it takes a class off.
final class ClassPlaceSource {
  const ClassPlaceSource.plan() : passName = null;

  const ClassPlaceSource.pass(String this.passName);

  /// The class pass's name, such as "10 classes"; null for the plan.
  final String? passName;

  bool get usesPass => passName != null;
}

/// The member's place in a class, as the timetable shows it.
final class MyPlace {
  const MyPlace({required this.bookingId, required this.status, this.bookedWith = const ClassPlaceSource.plan()});

  final String bookingId;
  final ClassBookingStatus status;
  final ClassPlaceSource bookedWith;
}

/// A class on the gym's timetable (ADR 0055). The fields from [placesLeft]
/// on come with the timetable only; a booking's class leaves them out.
final class GroupClass {
  const GroupClass({
    required this.id,
    required this.name,
    required this.branchName,
    required this.startsAt,
    required this.minutes,
    required this.capacity,
    this.description,
    this.trainer,
    this.room,
    this.cancelled = false,
    this.placesLeft = 0,
    this.waiting = 0,
    this.myPlace,
    this.canBook = false,
    this.whyNot,
    this.booksWith,
  });

  final String id;

  /// The class type's name, such as "Spinning".
  final String name;
  final String? description;
  final String branchName;
  final String? trainer;
  final GymTime startsAt;
  final int minutes;
  final String? room;
  final int capacity;
  final bool cancelled;
  final int placesLeft;

  /// Members on its waiting list.
  final int waiting;
  final MyPlace? myPlace;

  /// The API's say on offering **Book**; [whyNot] says why not, in the
  /// member's language.
  final bool canBook;
  final String? whyNot;

  /// What a place booked now would use; only when [canBook].
  final ClassPlaceSource? booksWith;

  bool get isFull => placesLeft <= 0;
}

/// One of the member's places in classes: booked, waiting, or over.
final class ClassBooking {
  const ClassBooking({
    required this.id,
    required this.status,
    this.bookedWith = const ClassPlaceSource.plan(),
    this.canCancel = false,
    this.groupClass,
  });

  final String id;
  final ClassBookingStatus status;
  final ClassPlaceSource bookedWith;

  /// The API's say on giving it up: a booked place up to 2 hours before, a
  /// place on the waiting list until the class starts.
  final bool canCancel;
  final GroupClass? groupClass;

  /// Booked or waiting, for a class that is still on.
  bool get isComing =>
      (status == ClassBookingStatus.booked || status == ClassBookingStatus.waiting) &&
      !(groupClass?.cancelled ?? false);
}
