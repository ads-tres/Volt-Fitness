import '../network/json.dart';
import '../time/local_date.dart';
import 'money.dart';

/// Where a part stands: worked out by the API from what is still owed, as
/// payments fill the parts in order.
enum PartStatus {
  paid('paid'),
  late('late'),
  dueToday('due_today'),
  upcoming('upcoming'),

  /// One a newer API may add.
  unknown('');

  const PartStatus(this.api);

  final String api;

  static PartStatus of(String? api) =>
      values.firstWhere((status) => status.api == api, orElse: () => PartStatus.unknown);
}

/// So much of a sale, by a day.
final class AgreedPart {
  const AgreedPart({
    required this.number,
    required this.dueOn,
    required this.amount,
    required this.owed,
    required this.status,
  });

  final int number;
  final LocalDate dueOn;
  final Money amount;

  /// What is still to pay of [amount].
  final Money owed;
  final PartStatus status;
}

/// How a member pays what they owe on a membership, training or a class
/// pass, as agreed with the desk (the gym platform's ADR 0077).
final class AgreedParts {
  const AgreedParts({required this.parts, required this.dueNow});

  /// In the order they are due; never empty.
  final List<AgreedPart> parts;

  /// Everything late or due today or, with neither, the next part.
  final Money dueNow;

  /// The first part with something still to pay on it.
  AgreedPart? get next => parts.where((part) => part.owed.amountMinor > 0).firstOrNull;

  bool get isLate => parts.any((part) => part.status == PartStatus.late);

  /// What is still to pay on the parts whose day has passed.
  Money get lateAmount => Money(
    parts.where((part) => part.status == PartStatus.late).fold(0, (sum, part) => sum + part.owed.amountMinor),
    dueNow.currency,
  );
}

/// The `parts` and `due_now` of a sale in either app's API, or null when no
/// parts are agreed.
AgreedParts? agreedPartsFromJson(Map<String, dynamic> json) {
  final parts = json.objects('parts');
  final dueNow = json.optional<Map<String, dynamic>>('due_now');
  if (parts.isEmpty || dueNow == null) return null;
  return AgreedParts(
    dueNow: Money.fromJson(dueNow),
    parts: [
      for (final part in parts)
        AgreedPart(
          number: part.optional<int>('number') ?? 0,
          dueOn: LocalDate.parse(part.field<String>('due_on')),
          amount: Money.fromJson(part.field<Map<String, dynamic>>('amount')),
          owed: Money.fromJson(part.field<Map<String, dynamic>>('owed')),
          status: PartStatus.of(part.optional<String>('status')),
        ),
    ],
  );
}
