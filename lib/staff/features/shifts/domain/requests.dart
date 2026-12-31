import '../../../../core/time/local_date.dart';
import 'shifts.dart';

/// What time off is for (the gym platform's ADR 0085). Annual days come out
/// of what each person has for the year; the others are only counted.
enum LeaveKind {
  annual,
  sick,
  unpaid,
  other;

  /// Null for a kind a newer API may add, and once a closed gym's are erased.
  static LeaveKind? of(String? apiName) => values.where((kind) => kind.name == apiName).firstOrNull;
}

enum LeaveStatus {
  waiting,
  approved,
  refused,
  withdrawn,

  /// What a newer API may add.
  unknown;

  factory LeaveStatus.of(String? apiName) =>
      values.firstWhere((status) => status.name == apiName, orElse: () => unknown);
}

/// Someone on the gym's staff, where only their name matters.
typedef Colleague = ({int id, String name});

/// Time off one of the staff asked for. Nothing changes until an owner or
/// manager approves it.
final class LeaveRequest {
  const LeaveRequest({
    required this.id,
    required this.staff,
    required this.startsOn,
    required this.endsOn,
    required this.status,
    this.kind,
    this.reason,
    this.answeredBy,
    this.answerNote,
    this.canAnswer = false,
    this.canWithdraw = false,
  });

  final int id;
  final Colleague staff;
  final LeaveKind? kind;

  /// The first and the last day, both off.
  final LocalDate startsOn;
  final LocalDate endsOn;
  final String? reason;
  final LeaveStatus status;
  final String? answeredBy;
  final String? answerNote;

  /// What the API lets the staff member do with it now.
  final bool canAnswer;
  final bool canWithdraw;
}

/// Annual days left by the end of a leave year, below zero when over.
typedef LeaveLeft = ({LocalDate endsOn, int left});

/// What a request for time off means, while nobody has answered it.
final class LeaveMeaning {
  const LeaveMeaning({
    required this.days,
    required this.minutes,
    this.leftAfter = const [],
    this.sessions = 0,
    this.classes = 0,
    this.othersOff,
  });

  /// Days they would have worked, and the hours on them: 0 for someone with
  /// no week set.
  final int days;
  final int minutes;

  /// Empty unless it is annual leave.
  final List<LeaveLeft> leftAfter;

  /// A trainer's sessions it would cancel, and classes left without them.
  final int sessions;
  final int classes;

  /// Who else at their branches is off then. Null for whoever asked.
  final List<String>? othersOff;
}

typedef LeaveRequestDetail = ({LeaveRequest request, LeaveMeaning meaning});

/// One person's leave in one leave year.
final class LeaveBalance {
  const LeaveBalance({
    required this.startsOn,
    required this.endsOn,
    required this.allowed,
    required this.left,
    this.daysAYear,
    this.extraDays = 0,
    this.annual = 0,
    this.sick = 0,
    this.unpaid = 0,
    this.other = 0,
  });

  /// The leave year's first and last day.
  final LocalDate startsOn;
  final LocalDate endsOn;

  /// Annual days they have, and have left: below zero when more were given.
  final int allowed;
  final int left;

  /// Their own number every year, or null for what everyone at the gym has.
  final int? daysAYear;

  /// On top of that in this leave year.
  final int extraDays;

  /// Days taken, or already given for later in the year, by kind.
  final int annual;
  final int sick;
  final int unpaid;
  final int other;

  int taken(LeaveKind kind) => switch (kind) {
    LeaveKind.annual => annual,
    LeaveKind.sick => sick,
    LeaveKind.unpaid => unpaid,
    LeaveKind.other => other,
  };
}

typedef PersonLeave = ({ShiftPerson person, LeaveBalance balance});

/// Everyone's leave in one leave year.
typedef LeaveYear = ({LocalDate startsOn, LocalDate endsOn, List<PersonLeave> people});

/// Where a swap stands: the colleague agrees first, then an owner or manager
/// approves.
enum SwapStatus {
  asked,
  accepted,
  approved,
  declined,
  refused,
  withdrawn,

  /// The shift started, moved or went before it was settled.
  lapsed,

  /// What a newer API may add.
  unknown;

  factory SwapStatus.of(String? apiName) =>
      values.firstWhere((status) => status.name == apiName, orElse: () => unknown);
}

/// When and where a shift in a swap is. The moments are in UTC.
typedef SwapShift = ({LocalDate day, DateTime startsAt, DateTime endsAt, ShiftBranch branch});

/// A shift one of the staff asks a colleague to take or exchange, or offers
/// to everyone who could take it.
final class ShiftSwap {
  const ShiftSwap({
    required this.id,
    required this.status,
    required this.staff,
    required this.shift,
    this.isForEveryone = false,
    this.colleague,
    this.inReturn,
    this.note,
    this.answeredBy,
    this.answerNote,
    this.canAccept = false,
    this.canDecline = false,
    this.canWithdraw = false,
    this.canApprove = false,
  });

  final int id;
  final SwapStatus status;

  /// Who asked, for [shift].
  final Colleague staff;
  final SwapShift shift;
  final bool isForEveryone;

  /// Null while nobody took one offered to everyone.
  final Colleague? colleague;

  /// The colleague's shift it is exchanged for, or null when they only take
  /// [shift].
  final SwapShift? inReturn;
  final String? note;
  final String? answeredBy;
  final String? answerNote;

  /// What the API lets the staff member do with it now.
  final bool canAccept;
  final bool canDecline;
  final bool canWithdraw;
  final bool canApprove;

  bool get isOpen => status == SwapStatus.asked || status == SwapStatus.accepted;

  /// Whether it waits for the staff member: to agree, take it or approve.
  bool get waitsForMe => canAccept || canApprove;

  /// Whether the staff member's own [mine] waits in it. The API doesn't say
  /// the shifts' ids, but only whoever asked takes a swap back, and only the
  /// colleague declines it.
  bool holds(StaffShift mine) {
    bool isMine(SwapShift? shift) =>
        shift != null && shift.branch.id == mine.branch.id && shift.startsAt.isAtSameMomentAs(mine.startsAt);
    return isOpen && ((canWithdraw && isMine(shift)) || (canDecline && isMine(inReturn)));
  }
}

/// A colleague's shift one could be exchanged for.
typedef ShiftExchange = ({int id, SwapShift shift});

/// A colleague a shift could be swapped with.
final class SwapColleague {
  const SwapColleague({required this.id, required this.name, required this.canTake, this.exchanges = const []});

  final int id;
  final String name;

  /// Whether they could work it on top of their own.
  final bool canTake;
  final List<ShiftExchange> exchanges;
}
