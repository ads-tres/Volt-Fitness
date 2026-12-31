import '../../../../core/money/agreed_parts.dart';
import '../../../../core/money/money.dart';
import '../../../../core/time/gym_time.dart';
import '../../../../core/time/local_date.dart';

export '../../../../core/time/gym_time.dart';

/// Training the gym sells (the gym platform's ADR 0052): so many sessions
/// with one trainer, to use within so many days.
final class DeskTrainingPackage {
  const DeskTrainingPackage({
    required this.id,
    required this.name,
    required this.sessionsCount,
    required this.validDays,
    required this.price,
    this.pricePerSession,
  });

  final int id;
  final String name;
  final int sessionsCount;
  final int validDays;
  final Money price;
  final Money? pricePerSession;
}

enum DeskTrainingStatus {
  upcoming('upcoming'),
  active('active'),
  usedUp('used_up'),
  expired('expired'),
  cancelled('cancelled'),
  unknown('');

  const DeskTrainingStatus(this.api);

  final String api;
}

/// What a member's training cost, and what is paid on it.
typedef DeskTrainingMoney = ({Money price, Money paid, Money due, String? discountReason});

/// A package of sessions a member bought with a trainer, at the desk or in
/// the app.
final class DeskTraining {
  const DeskTraining({
    required this.id,
    required this.memberId,
    required this.memberName,
    required this.memberPhone,
    required this.name,
    required this.trainerId,
    required this.trainerName,
    required this.status,
    required this.startsOn,
    required this.endsOn,
    required this.sessionsCount,
    required this.sessionsUsed,
    required this.sessionsBooked,
    required this.sessionsLeftToBook,
    this.branchName,
    this.money,
    this.parts,
    this.cancelReason,
  });

  final int id;
  final int memberId;
  final String memberName;
  final String memberPhone;

  /// The package's name.
  final String name;
  final int trainerId;
  final String trainerName;
  final String? branchName;
  final DeskTrainingStatus status;
  final LocalDate startsOn;

  /// Its last day; sessions not used by then are lost.
  final LocalDate endsOn;
  final int sessionsCount;

  /// Sessions done or missed.
  final int sessionsUsed;

  /// Held by sessions booked or asked for.
  final int sessionsBooked;
  final int sessionsLeftToBook;

  /// Null for trainers, whom the API doesn't tell.
  final DeskTrainingMoney? money;

  /// How they agreed to pay what is owed in parts, or null.
  final AgreedParts? parts;
  final String? cancelReason;

  bool get canBook =>
      sessionsLeftToBook > 0 && (status == DeskTrainingStatus.active || status == DeskTrainingStatus.upcoming);

  bool get owes => (money?.due.amountMinor ?? 0) > 0;
}

enum DeskSessionStatus {
  requested('requested'),
  booked('booked'),
  done('done'),
  noShow('no_show'),
  cancelled('cancelled'),
  declined('declined'),
  unknown('');

  const DeskSessionStatus(this.api);

  final String api;
}

/// One session of a member's training with their trainer.
final class DeskTrainingSession {
  const DeskTrainingSession({
    required this.id,
    required this.trainingId,
    required this.packageName,
    required this.memberId,
    required this.memberName,
    required this.memberPhone,
    required this.trainerName,
    required this.startsAt,
    required this.minutes,
    required this.status,
    this.note,
    this.cancelFeeNow,
  });

  /// The lengths a session may have, in minutes.
  static const lengths = [30, 45, 60, 90, 120];

  final int id;
  final int trainingId;
  final String packageName;
  final int memberId;
  final String memberName;

  /// E.164, for dialing.
  final String memberPhone;
  final String trainerName;
  final GymTime startsAt;
  final int minutes;
  final DeskSessionStatus status;
  final String? note;

  /// What cancelling it costs the member now that it is too late to be free
  /// (ADR 0087), unless the desk leaves it off; null while it is free.
  final Money? cancelFeeNow;

  /// How long from [now] until it starts; negative once it has.
  Duration startsIn(DateTime now) => DateTime.parse(startsAt.iso).difference(now);

  /// Done or no-show, once it has started. A mark is final.
  bool canMark(DateTime now) => status == DeskSessionStatus.booked && startsIn(now) <= Duration.zero;

  /// The member asked for it in the app, and it is still to come.
  bool canAnswer(DateTime now) => status == DeskSessionStatus.requested && startsIn(now) > Duration.zero;

  bool get canCancel => status == DeskSessionStatus.booked || status == DeskSessionStatus.requested;
}

/// A trainer of the gym. [branches] is null when they work at all of them,
/// or when the API didn't say.
final class DeskTrainer {
  const DeskTrainer({required this.id, required this.name, this.branches});

  final int id;
  final String name;
  final List<({int id, String name})>? branches;
}

/// Hours a trainer works every week at a branch (ADR 0054), as "07:00".
typedef TrainerWindow = ({int weekday, int branchId, String startsAt, String endsAt});

/// Days a trainer is away.
typedef TrainerTimeOff = ({int id, LocalDate startsOn, LocalDate endsOn, String? reason});
