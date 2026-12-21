import '../../../core/money/money.dart';
import '../../../core/time/local_date.dart';
import '../../payments/domain/billing.dart';

/// A moment as the gym's clock shows it, such as a session at 18:00. The API
/// sends it with the gym's offset (`2026-12-03T18:00:00+03:00`); the app
/// shows that hour and minute whatever the phone's time zone, and sends
/// [iso] back unchanged.
final class GymTime implements Comparable<GymTime> {
  const GymTime({required this.date, required this.hour, required this.minute, required this.iso});

  /// Reads the date, hour and minute as written, ignoring the offset.
  factory GymTime.parse(String iso) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2})').firstMatch(iso);
    if (match == null) throw FormatException('Not a date and time: $iso');
    return GymTime(
      date: LocalDate(int.parse(match[1]!), int.parse(match[2]!), int.parse(match[3]!)),
      hour: int.parse(match[4]!),
      minute: int.parse(match[5]!),
      iso: iso,
    );
  }

  final LocalDate date;
  final int hour;
  final int minute;

  /// As the API sent it, offset included.
  final String iso;

  /// The gym's wall-clock time as a local [DateTime], to format.
  DateTime get wallClock => DateTime(date.year, date.month, date.day, hour, minute);

  @override
  int compareTo(GymTime other) => wallClock.compareTo(other.wallClock);
}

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
  });

  final String id;
  final String trainingId;
  final GymTime startsAt;
  final int minutes;
  final TrainingSessionStatus status;
  final bool askedInApp;

  /// The API's say on whether it can still be cancelled (12 hours before).
  final bool canCancel;

  /// Asked for or booked, and not over yet.
  bool get isComing => status == TrainingSessionStatus.requested || status == TrainingSessionStatus.booked;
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
    this.amountPaid,
    this.balanceDue,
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
  final Money price;
  final Money? amountPaid;
  final Money? balanceDue;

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
