import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;

import '../../../../core/errors/failure.dart';
import '../../../../core/money/money.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/json.dart';
import '../../../../core/time/local_date.dart';
import '../../../core/desk_session.dart';
import '../../../core/desk_settings.dart';
import '../../payments/data/desk_payments_repository.dart';
import '../../shifts/data/shifts_repository.dart';
import '../domain/staff_pay.dart';

/// Staff pay (the gym platform's ADR 0080) and the bank accounts it goes to
/// (ADR 0086): everyone their own, owners and accountants a month of
/// everyone's. Setting pay and preparing a month are done in the staff
/// panel. Every call throws a [Failure]; the API's refusals are
/// [ValidationFailure]s. Nothing of it is kept on the phone.
final class PayRepository {
  const PayRepository(this._api, this._session);

  final ApiClient _api;
  final DeskSession Function() _session;

  String _path(String path) => deskPath(_session(), path);

  /// The months the staff member was paid for.
  Future<MyPay> mine() async {
    final response = await _api.get(_path('/my-pay'));
    return readResponse(() {
      final json = response! as Map<String, dynamic>;
      return (
        advanceLeft: _moneyAboveZero(json, 'advance_left'),
        payslips: [
          for (final each in json.objects('data'))
            Payslip(
              id: each.field<int>('id'),
              month: _monthOf(each),
              terms: _terms(each),
              sums: _sums(each),
              lines: _lines(each),
              paid: _paidHow(each),
            ),
        ],
      );
    });
  }

  Future<MyPayAccounts> myAccounts() async => _myAccounts(await _api.get(_path('/my-pay/account')));

  /// Enters the account their pay goes to. It waits for an owner to confirm
  /// it; an owner's own is in use at once.
  Future<void> enterAccount({
    required String bank,
    required String holderName,
    required String number,
    required String numberAgain,
    String? otherBank,
  }) => _api.put(
    _path('/my-pay/account'),
    body: {
      'bank': bank,
      'other_bank': ?_tidy(otherBank),
      'holder_name': holderName.trim(),
      'number': digitsOf(number),
      'number_confirmation': digitsOf(numberAgain),
    },
  );

  /// Takes away the account in use, or else the one waiting.
  Future<void> removeAccount() => _api.delete(_path('/my-pay/account'));

  /// The accounts waiting for an owner, the oldest first.
  Future<List<AccountToConfirm>> accountsToConfirm() async {
    final response = await _api.get(_path('/pay-accounts'));
    return readResponse(
      () => [
        for (final each in (response! as Map<String, dynamic>).objects('data'))
          (account: _account(each), person: shiftPersonFromJson(each), inUse: _accountIn(each, 'in_use')),
      ],
    );
  }

  /// Pay goes to it from now on.
  Future<void> confirmAccount(int accountId) => _api.post(_path('/pay-accounts/$accountId/confirm'));

  /// The one in use stays. The person reads the [reason].
  Future<void> refuseAccount(int accountId, {required String reason}) =>
      _api.post(_path('/pay-accounts/$accountId/refuse'), body: {'reason': reason.trim()});

  /// What everyone's pay comes to in [month], by name.
  Future<MonthOfPay> month(LocalDate month, {int? branchId, PayStatus? status}) async {
    final response = await _api.get(
      _path('/staff-pay'),
      query: {'month': monthText(month), 'branch_id': ?branchId, 'status': ?status?.name},
    );
    return readResponse(() {
      final json = response! as Map<String, dynamic>;
      final totals = json.field<Map<String, dynamic>>('totals');
      return MonthOfPay(
        sums: _sums(totals),
        incomeTax: _moneyAboveZero(totals, 'income_tax'),
        pension: _moneyAboveZero(totals, 'pension'),
        gymPension: _moneyAboveZero(totals, 'gym_pension'),
        people: [for (final each in json.objects('data')) _personPay(each)],
        notSet: [
          for (final person in json.objects('not_set')) shiftPersonFromJson({'staff': person}),
        ],
      );
    });
  }

  Future<PersonPayInFull> person(int staffId, LocalDate month) async =>
      _inFull(await _api.get(_path('/staff-pay/$staffId'), query: {'month': monthText(month)}));

  /// Approves what the owner was shown, which fixes it. When the pay came to
  /// something else since, the API refuses on `net`.
  Future<void> approve(int staffId, LocalDate month, {required Money net, bool agreedInWriting = false}) => _api.post(
    _path('/staff-pay/$staffId/approve'),
    body: {'month': monthText(month), 'net': net.asSent, if (agreedInWriting) 'agreed_in_writing': true},
  );

  /// Records that an approved month was paid out, which adds the expense and
  /// tells the person. Without [method], nothing was left to pay out.
  Future<void> markPaid(
    int staffId,
    LocalDate month, {
    DeskPaymentMethod? method,
    LocalDate? paidOn,
    String? reference,
  }) => _api.post(
    _path('/staff-pay/$staffId/mark-paid'),
    body: {
      'month': monthText(month),
      if (method != null) ...{
        'method': method.api,
        'paid_on': ?paidOn?.toIso(),
        'reference': ?(method.hasReference ? _tidy(reference) : null),
      },
    },
  );
}

/// `2026-11`, as the API names a month.
String monthText(LocalDate month) => month.toIso().substring(0, 7);

/// An account number without the spaces and dashes it was typed with.
String digitsOf(String number) => number.replaceAll(RegExp(r'[\s-]+'), '');

String? _tidy(String? text) => switch (text?.trim()) {
  null || '' => null,
  final typed => typed,
};

Money _money(Map<String, dynamic> json, String key) => Money.fromJson(json.field<Map<String, dynamic>>(key));

Money? _optionalMoney(Map<String, dynamic> json, String key) => switch (json.optional<Map<String, dynamic>>(key)) {
  final money? => Money.fromJson(money),
  null => null,
};

Money? _moneyAboveZero(Map<String, dynamic> json, String key) => switch (_optionalMoney(json, key)) {
  final money? when money.amountMinor > 0 => money,
  _ => null,
};

LocalDate _monthOf(Map<String, dynamic> json) => LocalDate.parse('${json.field<String>('month')}-01');

PayTerms _terms(Map<String, dynamic> json) =>
    (basis: PayBasis.of(json.optional<String>('basis')), rate: _optionalMoney(json, 'rate'));

PaySums _sums(Map<String, dynamic> json) =>
    (earned: _money(json, 'earned'), takenOff: _money(json, 'taken_off'), net: _money(json, 'net'));

PayDetails _details(Map<String, dynamic> json) =>
    PayDetails(json.optional<Map<String, dynamic>>('details') ?? const {});

List<PayLine> _lines(Map<String, dynamic> json) => [
  for (final line in json.objects('lines'))
    PayLine(
      kind: line.field<String>('kind'),
      amount: _money(line, 'amount'),
      note: _tidy(line.optional<String>('note')),
      details: _details(line),
    ),
];

PaidHow? _paidHow(Map<String, dynamic> json) => switch (json.optional<String>('paid_on')) {
  final day? => (
    on: LocalDate.parse(day),
    method: json.optional<String>('method'),
    reference: _tidy(json.optional<String>('reference')),
  ),
  null => null,
};

String? _nameIn(Map<String, dynamic> json, String key) =>
    json.optional<Map<String, dynamic>>(key)?.optional<String>('name');

PayStep? _step(Map<String, dynamic> json, String name) => switch (optionalMomentFromJson(json, '${name}_at')) {
  final at? => (by: _nameIn(json, '${name}_by') ?? '', at: at),
  null => null,
};

PersonPay _personPay(Map<String, dynamic> json) => PersonPay(
  person: shiftPersonFromJson(json),
  isArchived: json.optional<Map<String, dynamic>>('staff')?.optional<bool>('archived') ?? false,
  status: PayStatus.of(json.optional<String>('status')),
  terms: _terms(json),
  sums: _sums(json),
  toDecide: json.optional<int>('to_decide') ?? 0,
  clockOutsToCheck: json.optional<int>('clock_outs_to_check') ?? 0,
  needsAgreement: json.optional<bool>('needs_agreement_in_writing') ?? false,
  salaryExpenses: _optionalMoney(json, 'salary_expenses'),
);

PersonPayInFull _inFull(Object? response) => readResponse(() {
  final json = dataObject(response);
  final pay = _personPay(json);
  final paid = _paidHow(json);
  return PersonPayInFull(
    pay: pay,
    lines: _lines(json),
    suggestions: [
      for (final each in json.objects('suggestions'))
        PaySuggestion(
          kind: each.field<String>('kind'),
          amount: _money(each, 'amount'),
          decided: _optionalMoney(each, 'decided'),
          changedSinceDecided: each.optional<bool>('changed_since_decided') ?? false,
          details: _details(each),
        ),
    ],
    agreedInWriting: json.optional<bool>('agreed_in_writing') ?? false,
    sent: _step(json, 'sent'),
    approved: _step(json, 'approved'),
    // Here the API names a method even when nothing was left to pay out.
    paid: paid == null || pay.sums.net.amountMinor > 0 ? paid : (on: paid.on, method: null, reference: null),
  );
});

PayAccount _account(Map<String, dynamic> json) => PayAccount(
  id: json.field<int>('id'),
  bankName: json.optional<String>('bank_name') ?? '',
  holderName: json.optional<String>('holder_name') ?? '',
  number: json.field<String>('number'),
  enteredBy: json.optional<String>('entered_by') ?? '',
  enteredAt: momentFromJson(json, 'entered_at'),
  refuseReason: _tidy(json.optional<String>('refuse_reason')),
);

PayAccount? _accountIn(Map<String, dynamic> json, String key) => switch (json.optional<Map<String, dynamic>>(key)) {
  final account? => _account(account),
  null => null,
};

MyPayAccounts _myAccounts(Object? response) => readResponse(() {
  final data = dataObject(response);
  return (
    inUse: _accountIn(data, 'in_use'),
    waiting: _accountIn(data, 'waiting'),
    refused: _accountIn(data, 'refused'),
    banks: [
      for (final bank in (response! as Map<String, dynamic>).objects('banks'))
        (value: bank.field<String>('value'), name: bank.optional<String>('name') ?? ''),
    ],
  );
});

final payRepositoryProvider = Provider<PayRepository>(
  (ref) => PayRepository(ref.watch(apiClientProvider), () => ref.read(deskSessionProvider)),
);

/// What the signed-in staff member may see and do of staff pay, as the API's
/// policy says. Managers see their own and nobody else's.
typedef PayRights = ({bool seesOwn, bool mayEnterAccount, bool seesEveryones, bool isOwner});

final payRightsProvider = Provider<PayRights>((ref) {
  final role = ref.watch(deskSessionProvider.select((session) => session is DeskSignedIn ? session.gym?.role : null));
  final package = ref.watch(deskPackageProvider);
  final shows = role != null && package.shows(DeskFeature.staffPay);
  return (
    seesOwn: shows,
    // A gym only finishing with staff pay takes no new accounts.
    mayEnterAccount: shows && package.starts(DeskFeature.staffPay),
    seesEveryones: shows && (role == 'owner' || role == 'accountant'),
    isOwner: shows && role == 'owner',
  );
});

final myPayProvider = FutureProvider.autoDispose<MyPay>((ref) => ref.watch(payRepositoryProvider).mine());

final myPayAccountsProvider = FutureProvider.autoDispose<MyPayAccounts>(
  (ref) => ref.watch(payRepositoryProvider).myAccounts(),
);

final accountsToConfirmProvider = FutureProvider.autoDispose<List<AccountToConfirm>>(
  (ref) => ref.watch(payRepositoryProvider).accountsToConfirm(),
);

/// A month by its first day; null is every branch of theirs, or any status.
typedef PayQuery = ({LocalDate month, int? branchId, PayStatus? status});

final monthOfPayProvider = FutureProvider.autoDispose.family<MonthOfPay, PayQuery>(
  (ref, query) => ref.watch(payRepositoryProvider).month(query.month, branchId: query.branchId, status: query.status),
);

final personPayProvider = FutureProvider.autoDispose.family<PersonPayInFull, ({int staffId, LocalDate month})>(
  (ref, query) => ref.watch(payRepositoryProvider).person(query.staffId, query.month),
);

/// Loads again everything that approving or paying a month changes: their
/// own pay too, as owners and accountants are paid as well.
void reloadPay(void Function(ProviderOrFamily provider) invalidate) =>
    [monthOfPayProvider, personPayProvider, myPayProvider].forEach(invalidate);

/// The same for a bank account entered, removed, confirmed or refused.
void reloadPayAccounts(void Function(ProviderOrFamily provider) invalidate) =>
    [myPayAccountsProvider, accountsToConfirmProvider].forEach(invalidate);
