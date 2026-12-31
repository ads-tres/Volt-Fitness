import '../../../core/fees/missed_fees.dart';
import '../../../core/money/agreed_parts.dart';
import '../../../core/money/money.dart';
import '../../../core/time/gym_time.dart';
import '../../../core/time/local_date.dart';
import '../../payments/domain/billing.dart';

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
    this.cancelUntil,
    this.fees = noMissedFees,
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

  /// The last moment a booked place can be given up free, which each gym
  /// sets.
  final GymTime? cancelUntil;

  /// What a place booked now would keep; a place booked has its own.
  final MissedFees fees;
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

  bool hasStarted(DateTime now) => !DateTime.parse(startsAt.iso).isAfter(now);

  /// Whether a place booked at [now] could still be given up free.
  bool isFreeToCancel(DateTime now) => switch (cancelUntil) {
    final until? => !now.isAfter(DateTime.parse(until.iso)),
    null => false,
  };
}

/// One of the member's places in classes: booked, waiting, or over.
final class ClassBooking {
  const ClassBooking({
    required this.id,
    required this.status,
    this.bookedWith = const ClassPlaceSource.plan(),
    this.canCancel = false,
    this.fees = noMissedFees,
    this.cancelFeeNow,
    this.groupClass,
  });

  final String id;
  final ClassBookingStatus status;
  final ClassPlaceSource bookedWith;

  /// The API's say on giving it up free: a booked place until the class's
  /// [GroupClass.cancelUntil], one on the waiting list until the class
  /// starts.
  final bool canCancel;

  /// The fees it was booked with.
  final MissedFees fees;

  /// What giving it up costs now that it is too late to be free; null while
  /// it is free, and when it can't be given up in the app any more.
  final Money? cancelFeeNow;
  final GroupClass? groupClass;

  /// Booked or waiting, for a class that is still on.
  bool get isComing =>
      (status == ClassBookingStatus.booked || status == ClassBookingStatus.waiting) &&
      !(groupClass?.cancelled ?? false);
}

enum ClassPassStatus { active, usedUp, expired, cancelled, unknown }

/// A branch where a class pass is sold and used.
final class PassBranch {
  const PassBranch({required this.id, required this.name});

  final String id;
  final String name;
}

/// Classes bought without a plan that includes them (ADR 0057): so many
/// classes, to book between two dates. A pass of one class is a drop-in.
final class ClassPass {
  const ClassPass({
    required this.id,
    required this.name,
    required this.status,
    required this.classesCount,
    required this.classesLeft,
    required this.startsOn,
    required this.endsOn,
    this.classesBooked = 0,
    this.coversEveryClass = true,
    this.classTypes = const [],
    this.branchName,
    this.price,
    this.amountPaid,
    this.balanceDue,
    this.parts,
  });

  final String id;
  final String name;
  final ClassPassStatus status;
  final int classesCount;

  /// Classes not used yet, those held by booked places included.
  final int classesLeft;

  /// Held by places still to come.
  final int classesBooked;
  final LocalDate startsOn;

  /// Its last day; classes not used by then are lost.
  final LocalDate endsOn;
  final bool coversEveryClass;

  /// The classes it covers, when not every class.
  final List<String> classTypes;
  final String? branchName;
  final Money? price;
  final Money? amountPaid;
  final Money? balanceDue;

  /// How they agreed to pay what is owed in parts, or null.
  final AgreedParts? parts;

  bool get isCurrent => status == ClassPassStatus.active;

  /// Left to book: not used, and not held by a place booked.
  int get leftToBook => (classesLeft - classesBooked).clamp(0, classesCount);

  bool get owes => (balanceDue?.amountMinor ?? 0) > 0 && status != ClassPassStatus.cancelled;
}

/// A class pass the gym sells.
final class ClassPassType {
  const ClassPassType({
    required this.id,
    required this.name,
    required this.classesCount,
    required this.validDays,
    required this.price,
    this.description,
    this.pricePerClass,
    this.yourPrice,
    this.discountName,
    this.discountFromCode = false,
    this.coversEveryClass = true,
    this.classTypes = const [],
    this.branches = const [],
  });

  final String id;
  final String name;
  final String? description;
  final int classesCount;
  final int validDays;
  final Money price;
  final Money? pricePerClass;

  /// What this member pays, when less than [price], and why.
  final Money? yourPrice;
  final String? discountName;

  /// Whether [yourPrice] comes from the promo code, so buying sends it.
  final bool discountFromCode;
  final bool coversEveryClass;
  final List<String> classTypes;

  /// Where it is sold and used.
  final List<PassBranch> branches;

  Money get pays => yourPrice ?? price;

  /// Its price as a [Plan], to show it as plans are shown.
  Plan get pricing =>
      Plan(id: id, name: name, durationDays: validDays, price: price, yourPrice: yourPrice, discountName: discountName);
}

/// The class passes on sale, and whether they can be bought in the app.
final class ClassPassShop {
  const ClassPassShop({required this.canBuy, required this.types});

  /// False while the gym doesn't take online payments.
  final bool canBuy;
  final List<ClassPassType> types;

  ClassPassType? type(String id) => types.where((type) => type.id == id).firstOrNull;
}
