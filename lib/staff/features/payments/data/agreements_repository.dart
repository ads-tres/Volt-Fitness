import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/money/money.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/json.dart';
import '../../../../core/time/local_date.dart';
import '../../../core/desk_session.dart';
import 'desk_payments_repository.dart';

/// Who agreed the parts, when, and what they noted for the other staff.
final class PartsAgreement {
  const PartsAgreement({required this.agreedOn, required this.agreedBy, this.note});

  final LocalDate agreedOn;
  final String agreedBy;
  final String? note;
}

/// The `agreement` of a sale in the staff API, or null when no parts are
/// agreed on it.
PartsAgreement? partsAgreementFromJson(Map<String, dynamic> json) {
  final agreement = json.optional<Map<String, dynamic>>('agreement');
  if (agreement == null) return null;
  final note = agreement.optional<String>('note')?.trim() ?? '';
  return PartsAgreement(
    agreedOn: LocalDate.parse(agreement.field<String>('agreed_on')),
    agreedBy: agreement.optional<Map<String, dynamic>>('agreed_by')?.optional<String>('name') ?? '',
    note: note.isEmpty ? null : note,
  );
}

/// The most a receptionist may agree: so many parts (0 leaves it to owners
/// and managers), the last within so many days of first agreeing.
typedef PartsLimits = ({int mostParts, int mostDays});

typedef PartToAgree = ({LocalDate dueOn, Money amount});

/// The most parts anyone can agree.
const mostParts = 12;

/// Parts to start from, as the API suggests them in the panel: what is owed
/// split evenly in whole birr, the first today and the rest spread over the
/// days the gym's limits give. More parts than they have room for are a
/// month apart.
List<PartToAgree> suggestParts(
  Money owed,
  int count, {
  required LocalDate today,
  required PartsLimits limits,
  LocalDate? firstAgreedOn,
}) {
  const month = 30;
  final untilLast = today.daysUntil((firstAgreedOn ?? today).addDays(limits.mostDays));
  final daysLeft = untilLast < 0 ? 0 : untilLast;
  if (count <= 1) return [(dueOn: today.addDays(daysLeft == 0 ? month : daysLeft), amount: owed)];

  final step = count <= limits.mostParts && daysLeft >= count - 1 ? daysLeft ~/ (count - 1) : month;
  final wholeBirr = owed.amountMinor ~/ 100 ~/ count * 100;
  final each = wholeBirr == 0 ? owed.amountMinor ~/ count : wholeBirr;
  return [
    for (var index = 0; index < count; index++)
      (
        dueOn: today.addDays(step * index),
        // The first takes what doesn't divide evenly.
        amount: Money(index == 0 ? owed.amountMinor - each * (count - 1) : each, owed.currency),
      ),
  ];
}

/// Agreeing with a member to pay what they owe in parts (the gym platform's
/// ADR 0077), on a membership, training or a class pass. Every call throws a
/// [Failure]; the API's refusals are [ValidationFailure]s.
final class AgreementsRepository {
  const AgreementsRepository(this._api, this._session);

  final ApiClient _api;
  final DeskSession Function() _session;

  String _path(String path) => deskPath(_session(), path);

  /// The gym's limits (`GET settings`).
  Future<PartsLimits> limits() async {
    final data = dataObject(await _api.get(_path('/settings')));
    return readResponse(() {
      final limits = data.optional<Map<String, dynamic>>('pay_in_parts');
      return (mostParts: limits?.optional<int>('most_parts') ?? 3, mostDays: limits?.optional<int>('most_days') ?? 30);
    });
  }

  /// Agrees [parts], in order, in place of any agreed before. The API tells
  /// the member, and reminds them around each date.
  Future<void> agree(DueKind kind, int id, List<PartToAgree> parts, {String note = ''}) => _api.post(
    _path('/${kind.path}/$id/agreement'),
    body: {
      'parts': [
        for (final part in parts)
          {'due_on': part.dueOn.toIso(), 'amount': DeskPaymentsRepository.amountText(part.amount)},
      ],
      if (note.trim().isNotEmpty) 'note': note.trim(),
    },
  );

  /// Ends the agreement, for owners and managers: the money stays owed,
  /// with no dates.
  Future<void> end(DueKind kind, int id, {required String reason}) =>
      _api.post(_path('/${kind.path}/$id/agreement/end'), body: {'reason': reason.trim()});
}

final agreementsRepositoryProvider = Provider<AgreementsRepository>(
  (ref) => AgreementsRepository(ref.watch(apiClientProvider), () => ref.read(deskSessionProvider)),
);
