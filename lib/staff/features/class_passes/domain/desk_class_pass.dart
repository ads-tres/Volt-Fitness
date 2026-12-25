import '../../../../core/money/agreed_parts.dart';
import '../../../../core/money/money.dart';
import '../../../../core/time/local_date.dart';

/// A class pass the gym sells (the gym platform's ADR 0057): so many
/// classes, to use within so many days.
final class DeskClassPassType {
  const DeskClassPassType({
    required this.id,
    required this.name,
    required this.classesCount,
    required this.validDays,
    required this.price,
    this.coversEveryClass = true,
    this.classTypes = const [],
  });

  final int id;
  final String name;
  final int classesCount;
  final int validDays;
  final Money price;
  final bool coversEveryClass;

  /// The class types it covers, when not every one.
  final List<({int id, String name})> classTypes;

  bool covers(int classTypeId) => coversEveryClass || classTypes.any((type) => type.id == classTypeId);
}

enum DeskClassPassStatus {
  active('active'),
  usedUp('used_up'),
  expired('expired'),
  cancelled('cancelled'),
  unknown('');

  const DeskClassPassStatus(this.api);

  final String api;
}

/// A class pass a member bought, at the desk or in the app.
final class DeskClassPass {
  const DeskClassPass({
    required this.id,
    required this.memberId,
    required this.memberName,
    required this.memberPhone,
    required this.name,
    required this.status,
    required this.startsOn,
    required this.endsOn,
    required this.classesCount,
    required this.classesUsed,
    required this.classesBooked,
    required this.classesLeftToBook,
    required this.price,
    required this.amountPaid,
    required this.balanceDue,
    this.coversEveryClass = true,
    this.classNames = const [],
    this.branchName,
    this.discountReason,
    this.cancelReason,
    this.parts,
  });

  final int id;
  final int memberId;
  final String memberName;
  final String memberPhone;
  final String name;
  final DeskClassPassStatus status;
  final LocalDate startsOn;

  /// Its last day; classes not used by then are lost.
  final LocalDate endsOn;
  final int classesCount;

  /// Classes they came to or missed.
  final int classesUsed;

  /// Held by places still to come.
  final int classesBooked;
  final int classesLeftToBook;
  final Money price;
  final Money amountPaid;

  /// Nothing is owed on a cancelled one.
  final Money balanceDue;

  /// How they agreed to pay what is owed in parts, or null.
  final AgreedParts? parts;
  final bool coversEveryClass;
  final List<String> classNames;
  final String? branchName;

  /// Why it cost less than its list price.
  final String? discountReason;
  final String? cancelReason;
}
