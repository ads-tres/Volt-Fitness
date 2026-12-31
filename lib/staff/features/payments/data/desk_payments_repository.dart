import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/money/agreed_parts.dart';
import '../../../../core/money/money.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/json.dart';
import '../../../../core/time/local_date.dart';
import '../../../core/desk_session.dart';
import 'agreements_repository.dart';

/// How the desk took the money. Online payments come only through a link.
enum DeskPaymentMethod {
  cash('cash'),
  telebirr('telebirr'),
  cbeBirr('cbe_birr'),
  bankTransfer('bank_transfer');

  const DeskPaymentMethod(this.api);

  final String api;

  /// Every method but cash needs the transaction number from the
  /// confirmation.
  bool get hasReference => this != cash;
}

/// The things a member can owe money on. Each has its own paths in the
/// staff API.
enum DueKind {
  membership('memberships', 'payment-links'),
  training('training-packs', 'payment-link'),
  classPass('class-passes', 'payment-link'),
  invoice('invoices', 'payment-link');

  const DueKind(this.path, this.linkPath);

  final String path;

  /// Where a pay-online link for one is opened: `{path}/{id}/{linkPath}`.
  final String linkPath;
}

/// Something the member still owes money on: a membership, personal
/// training, a class pass or an invoice.
final class DueItem {
  const DueItem({
    required this.kind,
    required this.id,
    required this.name,
    required this.balanceDue,
    this.startsOn,
    this.endsOn,
    this.dueOn,
    this.overdue = false,
    this.openLinkId,
    this.parts,
    this.agreement,
    this.partPaid = false,
  });

  final DueKind kind;
  final int id;

  /// The plan's, package's or pass's name, or the invoice's number.
  final String name;
  final Money balanceDue;

  /// The days it runs; an invoice has none.
  final LocalDate? startsOn;
  final LocalDate? endsOn;

  /// An invoice's due date, when it has one, and whether it is past.
  final LocalDate? dueOn;
  final bool overdue;

  /// A pay-online link already sent and not paid yet.
  final int? openLinkId;

  /// How they agreed to pay it in parts (the API's ADR 0077), or null; an
  /// invoice has a due date instead.
  final AgreedParts? parts;
  final PartsAgreement? agreement;

  /// Something is paid on it already.
  final bool partPaid;

  /// What to ask for today: what is late or due of the parts, or the next
  /// one; without parts, everything.
  Money get dueNow => parts?.dueNow ?? balanceDue;
}

/// A payment the desk recorded, as on its receipt.
final class RecordedPayment {
  const RecordedPayment({required this.receiptNumber, required this.amount});

  final String receiptNumber;
  final Money amount;
}

/// What the staff API lists as [kind], or null when nothing is due on it.
/// [openLinks] are the member's links not paid yet, for the kinds that don't
/// carry their own.
DueItem? dueItemFromJson(DueKind kind, Map<String, dynamic> json, {Map<(DueKind, int), int> openLinks = const {}}) {
  final due = json.optional<Map<String, dynamic>>('balance_due');
  if (due == null) return null;
  final balanceDue = Money.fromJson(due);
  final cancelled = json[kind == DueKind.membership ? 'cancellation' : 'cancelled'] != null;
  if (balanceDue.amountMinor <= 0 || cancelled) return null;
  final id = json.field<int>('id');
  LocalDate? day(String key) => switch (json.optional<String>(key)) {
    final iso? => LocalDate.parse(iso),
    null => null,
  };
  return DueItem(
    kind: kind,
    id: id,
    name: switch (kind) {
      DueKind.membership => json.field<Map<String, dynamic>>('plan').field<String>('name'),
      DueKind.training => json.field<Map<String, dynamic>>('package').field<String>('name'),
      DueKind.classPass => json.field<Map<String, dynamic>>('pass_type').field<String>('name'),
      DueKind.invoice => json.field<String>('number'),
    },
    balanceDue: balanceDue,
    startsOn: day('starts_on'),
    endsOn: day('ends_on'),
    dueOn: day('due_on'),
    overdue: json.optional<bool>('overdue') ?? false,
    openLinkId: json.optional<Map<String, dynamic>>('open_payment_link')?.optional<int>('id') ?? openLinks[(kind, id)],
    parts: agreedPartsFromJson(json),
    agreement: partsAgreementFromJson(json),
    partPaid: (json.optional<Map<String, dynamic>>('amount_paid')?.optional<int>('amount_minor') ?? 0) > 0,
  );
}

/// The member's links not paid yet, by what each pays for. Memberships say
/// theirs themselves.
Map<(DueKind, int), int> openLinksFromJson(List<Map<String, dynamic>> links) => {
  for (final link in links)
    for (final (kind, key) in const [
      (DueKind.training, 'training_pack'),
      (DueKind.classPass, 'class_pass'),
      (DueKind.invoice, 'invoice'),
    ])
      if (link.optional<Map<String, dynamic>>(key)?.optional<int>('id') case final id?) (kind, id): link.field<int>('id'),
};

/// Money taken at the desk, at the desk's branch: cash and transfers
/// recorded on what the member owes (`POST memberships/{id}/payments`, and
/// the same on training, class passes and invoices), or a pay-online link
/// texted to them (`POST …/payment-links`, then `sms`). Every call throws a
/// [Failure]; the API's refusals are [ValidationFailure]s on the field they
/// are about.
final class DeskPaymentsRepository {
  const DeskPaymentsRepository(this._api, this._session);

  final ApiClient _api;
  final DeskSession Function() _session;

  String _path(String path) => deskPath(_session(), path);

  int get _branchId => switch (_session()) {
    DeskSignedIn(branch: final branch?) => branch.id,
    _ => throw StateError('No branch is chosen'),
  };

  /// Everything the member owes on, as their balance counts it: overdue
  /// invoices first, then memberships, training, class passes and the other
  /// invoices, each newest first.
  Future<List<DueItem>> owing(int memberId) async {
    Future<List<Map<String, dynamic>>> list(String path, {Map<String, Object?>? query}) async {
      final response = await _api.get(_path(path), query: query);
      return readResponse(() => (response! as Map<String, dynamic>).objects('data'));
    }

    // Nothing is owed on what the gym doesn't have (ADR 0081).
    Future<List<Map<String, dynamic>>> listIfAny(String path, {Map<String, Object?>? query}) async {
      try {
        return await list(path, query: query);
      } on ForbiddenFailure catch (failure) {
        if (isNotInPackage(failure)) return const [];
        rethrow;
      }
    }

    final [memberships, training, passes, open, partPaid, links] = await Future.wait([
      list('/members/$memberId/memberships'),
      listIfAny('/training-packs', query: {'member_id': memberId}),
      listIfAny('/class-passes', query: {'member_id': memberId}),
      listIfAny('/invoices', query: {'member_id': memberId, 'status': 'open'}),
      listIfAny('/invoices', query: {'member_id': memberId, 'status': 'part_paid'}),
      listIfAny('/payment-links', query: {'member_id': memberId, 'status': 'pending'}),
    ]);
    return readResponse(() {
      final openLinks = openLinksFromJson(links);
      List<DueItem> due(DueKind kind, List<Map<String, dynamic>> items) => [
        for (final item in items) ?dueItemFromJson(kind, item, openLinks: openLinks),
      ];
      final invoices = due(DueKind.invoice, [...open, ...partPaid])..sort((a, b) => b.id.compareTo(a.id));
      return [
        ...invoices.where((invoice) => invoice.overdue),
        ...due(DueKind.membership, memberships),
        ...due(DueKind.training, training),
        ...due(DueKind.classPass, passes),
        ...invoices.where((invoice) => !invoice.overdue),
      ];
    });
  }

  Future<RecordedPayment> record(
    DueKind kind,
    int id, {
    required Money amount,
    required DeskPaymentMethod method,
    String? reference,
    LocalDate? paidOn,
  }) async {
    final response = await _api.post(
      _path('/${kind.path}/$id/payments'),
      body: {
        'amount': amountText(amount),
        'method': method.api,
        if (method.hasReference) 'reference': reference?.trim(),
        'branch_id': _branchId,
        'paid_on': ?paidOn?.toIso(),
      },
    );
    return readResponse(() {
      final payment = (response! as Map<String, dynamic>).field<Map<String, dynamic>>('data');
      return RecordedPayment(
        receiptNumber: payment.field<String>('receipt_number'),
        amount: Money.fromJson(payment.field<Map<String, dynamic>>('amount')),
      );
    });
  }

  /// Opens a pay-online link for [amount] and texts it to the member.
  Future<void> textNewLink(DueKind kind, int id, {required Money amount}) async {
    final response = await _api.post(
      _path('/${kind.path}/$id/${kind.linkPath}'),
      body: {'amount': amountText(amount), 'branch_id': _branchId},
    );
    final linkId = readResponse(
      () => (response! as Map<String, dynamic>).field<Map<String, dynamic>>('data').field<int>('id'),
    );
    await textLink(linkId);
  }

  /// Texts an open link to the member again.
  Future<void> textLink(int linkId) => _api.post(_path('/payment-links/$linkId/sms'));

  /// The amount as the API reads it: "1000.50".
  static String amountText(Money amount) =>
      '${amount.amountMinor ~/ 100}.${(amount.amountMinor % 100).toString().padLeft(2, '0')}';

  /// What was typed, "1,000.50" or "500", as money; null when it isn't an
  /// amount more than zero.
  static Money? typedAmount(String text, {String currency = 'ETB'}) {
    final match = RegExp(r'^(\d+)(?:\.(\d{1,2}))?$').firstMatch(text.trim().replaceAll(',', ''));
    if (match == null) return null;
    final minor = int.parse(match.group(1)!) * 100 + int.parse((match.group(2) ?? '0').padRight(2, '0'));
    return minor > 0 ? Money(minor, currency) : null;
  }
}

final deskPaymentsRepositoryProvider = Provider<DeskPaymentsRepository>(
  (ref) => DeskPaymentsRepository(ref.watch(apiClientProvider), () => ref.read(deskSessionProvider)),
);
