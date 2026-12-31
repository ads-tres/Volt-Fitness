import '../../../../core/money/money.dart';
import '../../../../core/time/gym_time.dart';

export '../../../../core/time/gym_time.dart';

/// Where a member's place in a class stands. A place given up is no longer
/// on the class.
enum DeskPlaceStatus {
  booked('booked'),
  waiting('waiting'),
  attended('attended'),
  noShow('no_show'),
  unknown('');

  const DeskPlaceStatus(this.api);

  final String api;
}

/// A member's place in a class, or on its waiting list.
final class DeskPlace {
  const DeskPlace({
    required this.id,
    required this.memberId,
    required this.memberName,
    required this.memberPhone,
    required this.status,
    this.inTheApp = false,
    this.cancelFeeNow,
  });

  /// The booking's id.
  final int id;
  final int memberId;
  final String memberName;

  /// E.164, for dialing.
  final String memberPhone;
  final DeskPlaceStatus status;

  /// The member booked it themselves.
  final bool inTheApp;

  /// What giving it up costs the member now that it is too late to be free
  /// (ADR 0087), unless the desk leaves it off; null while it is free.
  final Money? cancelFeeNow;
}

/// A class on the gym's timetable, as the desk sees it (the gym platform's
/// ADR 0055). [places] comes only with one class, not with a day's list.
final class DeskClass {
  const DeskClass({
    required this.id,
    required this.typeId,
    required this.name,
    required this.branchName,
    this.branchId,
    required this.startsAt,
    required this.minutes,
    required this.capacity,
    required this.booked,
    required this.waiting,
    this.trainerName,
    this.room,
    this.cancelled = false,
    this.cancelReason,
    this.places = const [],
  });

  final int id;

  /// The class type and its name, such as "Spinning".
  final int typeId;
  final String name;
  final String branchName;
  final int? branchId;

  /// Null while no trainer takes it.
  final String? trainerName;
  final GymTime startsAt;
  final int minutes;
  final int capacity;

  /// Places taken, those who came and the no-shows included.
  final int booked;
  final int waiting;
  final String? room;
  final bool cancelled;
  final String? cancelReason;

  /// Members with a place or waiting for one, in the order they booked.
  final List<DeskPlace> places;

  bool get isFull => booked >= capacity;

  /// Members who have a place, whether or not they came.
  List<DeskPlace> get taken => [
    for (final place in places)
      if (place.status != DeskPlaceStatus.waiting) place,
  ];

  /// The waiting list, first in line first.
  List<DeskPlace> get waitingList => [
    for (final place in places)
      if (place.status == DeskPlaceStatus.waiting) place,
  ];

  int count(DeskPlaceStatus status) => places.where((place) => place.status == status).length;

  DeskPlace? placeOf(int memberId) => places.where((place) => place.memberId == memberId).firstOrNull;

  /// How long from [now] until it starts; negative once it has.
  Duration startsIn(DateTime now) => DateTime.parse(startsAt.iso).difference(now);

  bool hasStarted(DateTime now) => startsIn(now) <= Duration.zero;
}
