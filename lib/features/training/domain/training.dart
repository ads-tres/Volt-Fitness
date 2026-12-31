import '../../../core/fees/missed_fees.dart';
import '../../../core/money/agreed_parts.dart';
import '../../../core/money/money.dart';
import '../../../core/time/gym_time.dart';
import '../../../core/time/local_date.dart';
import '../../payments/domain/billing.dart';

export '../../../core/time/gym_time.dart';

enum TrainingStatus { upcoming, active, usedUp, expired, cancelled, unknown }

enum TrainingSessionStatus { requested, booked, done, noShow, cancelled, declined, unknown }

/// One session with the trainer: asked for in the app and waiting for the
/// trainer, booked, or over.
final class TrainingSession {
  const TrainingSession({
    required this.id,
    required this.trainingId,
    required this.startsAt,
    required this.minutes,
    required this.status,
    this.askedInApp = false,
    this.canCancel = false,
    this.cancelUntil,
    this.fees = noMissedFees,
    this.cancelFeeNow,
  });

  final String id;
  final String trainingId;
  final GymTime startsAt;
  final int minutes;
  final TrainingSessionStatus status;
  final bool askedInApp;

  /// The API's say on whether it can still be cancelled free: one booked
  /// until [cancelUntil], one only asked for at any time.
  final bool canCancel;

  /// The last moment one booked can be cancelled free, which each gym sets.
  final GymTime? cancelUntil;

  /// The fees it was asked for or booked with.
  final MissedFees fees;

  /// What cancelling it costs now that it is too late to be free; null while
  /// it is free, and when it can't be cancelled in the app any more.
  final Money? cancelFeeNow;

  /// Asked for or booked, and not over yet.
  bool get isComing => status == TrainingSessionStatus.requested || status == TrainingSessionStatus.booked;

  bool hasStarted(DateTime now) => !DateTime.parse(startsAt.iso).isAfter(now);
}

/// Sessions with a trainer the member bought (the gym platform's ADR 0052):
/// so many sessions, to use between two dates.
final class Training {
  const Training({
    required this.id,
    required this.packageId,
    required this.packageName,
    required this.trainerName,
    required this.status,
    required this.startsOn,
    required this.endsOn,
    required this.sessionsCount,
    required this.sessionsUsed,
    required this.sessionsBooked,
    required this.leftToBook,
    required this.price,
    this.branchName,
    this.sessionLengths = const [60],
    this.fees = noMissedFees,
    this.amountPaid,
    this.balanceDue,
    this.parts,
    this.sessions,
  });

  final String id;
  final String packageId;
  final String packageName;
  final String trainerName;
  final String? branchName;
  final TrainingStatus status;
  final LocalDate startsOn;

  /// Its last day; sessions not used by then are lost.
  final LocalDate endsOn;
  final int sessionsCount;
  final int sessionsUsed;

  /// Asked for or booked, still to come.
  final int sessionsBooked;
  final int leftToBook;

  /// The lengths a session can be, in minutes.
  final List<int> sessionLengths;

  /// What a session asked for now would keep.
  final MissedFees fees;
  final Money price;
  final Money? amountPaid;
  final Money? balanceDue;

  /// How they agreed to pay what is owed in parts, or null.
  final AgreedParts? parts;

  /// Its sessions, newest first; only when opened on its own.
  final List<TrainingSession>? sessions;

  bool get isCurrent => status == TrainingStatus.upcoming || status == TrainingStatus.active;

  /// The contract's rule for offering **Ask for a session**.
  bool get canAsk => isCurrent && leftToBook > 0;

  bool get owes => (balanceDue?.amountMinor ?? 0) > 0 && status != TrainingStatus.cancelled;
}

final class Trainer {
  const Trainer({required this.id, required this.name});

  final String id;
  final String name;
}

/// A branch where a package is sold, with the trainers who work there.
final class TrainingBranch {
  const TrainingBranch({required this.id, required this.name, this.trainers = const []});

  final String id;
  final String name;
  final List<Trainer> trainers;
}

/// Training the gym sells (ADR 0053): so many sessions with a trainer the
/// member picks, to use within [validDays].
final class TrainingPackage {
  const TrainingPackage({
    required this.id,
    required this.name,
    required this.sessionsCount,
    required this.validDays,
    required this.price,
    this.description,
    this.pricePerSession,
    this.yourPrice,
    this.discountName,
    this.discountFromCode = false,
    this.branches = const [],
  });

  final String id;
  final String name;
  final String? description;
  final int sessionsCount;
  final int validDays;
  final Money price;
  final Money? pricePerSession;

  /// What this member pays, when less than [price], and why.
  final Money? yourPrice;
  final String? discountName;

  /// Whether [yourPrice] comes from the promo code, so buying sends it.
  final bool discountFromCode;
  final List<TrainingBranch> branches;

  Money get pays => yourPrice ?? price;

  /// Its price as a [Plan], to show it as plans are shown.
  Plan get pricing => Plan(
    id: id,
    name: name,
    durationDays: validDays,
    price: price,
    yourPrice: yourPrice,
    discountName: discountName,
  );
}

/// What the gym sells, and whether it can be bought in the app.
final class TrainingShop {
  const TrainingShop({required this.canBuy, required this.packages});

  /// False while the gym doesn't take online payments.
  final bool canBuy;
  final List<TrainingPackage> packages;
}
