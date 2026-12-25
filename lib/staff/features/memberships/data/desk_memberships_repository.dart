import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/money/agreed_parts.dart';
import '../../../../core/money/money.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/json.dart';
import '../../../../core/time/gym_time.dart';
import '../../../../core/time/local_date.dart';
import '../../../core/desk_session.dart';
import '../../../core/sale_price.dart';
import '../../payments/data/desk_payments_repository.dart';
import '../../plans/data/desk_plans_repository.dart';

/// A pause on a membership.
final class DeskFreeze {
  const DeskFreeze({required this.id, required this.startsOn, required this.endsOn, required this.days, this.reason});

  final int id;
  final LocalDate startsOn;
  final LocalDate endsOn;
  final int days;
  final String? reason;

  bool hasStarted(LocalDate today) => startsOn.compareTo(today) <= 0;
}

/// A membership the desk can freeze or cancel: one that runs or is still to
/// come.
final class DeskMembership {
  const DeskMembership({
    required this.id,
    required this.planName,
    required this.status,
    required this.startsOn,
    required this.endsOn,
    required this.freezeDaysAllowed,
    required this.freezeDaysUsed,
    this.planId,
    this.freezes = const [],
    this.balanceDue,
    this.parts,
    this.changedToPlan,
    this.changedFromPlan,
    this.unusedValue,
    this.leftToGiveBack,
    this.isRealPlan = false,
  });

  final int id;
  final String planName;

  /// `active`, `frozen` or `upcoming`.
  final String status;
  final LocalDate startsOn;
  final LocalDate endsOn;
  final int freezeDaysAllowed;
  final int freezeDaysUsed;
  final List<DeskFreeze> freezes;

  final int? planId;

  /// What is still owed on it, when the API sent it.
  final Money? balanceDue;

  /// How they agreed to pay it in parts, or null.
  final AgreedParts? parts;

  /// The plan it was changed to partway through, or the one it was changed
  /// from (the API's ADR 0078).
  final String? changedToPlan;
  final String? changedFromPlan;

  /// Once changed: what the part not used was worth, and what of the money
  /// paid is still to give back.
  final Money? unusedValue;
  final Money? leftToGiveBack;

  /// Bought, and not a trial, free or cancelled: with one, they are no
  /// longer new to the gym (the API's ADR 0076).
  final bool isRealPlan;

  int get freezeDaysLeft => freezeDaysAllowed - freezeDaysUsed < 0 ? 0 : freezeDaysAllowed - freezeDaysUsed;

  /// The freeze going on today, or else the next one.
  DeskFreeze? currentOrNextFreeze(LocalDate today) {
    final coming = [for (final freeze in freezes) if (freeze.endsOn.compareTo(today) >= 0) freeze]
      ..sort((a, b) => a.startsOn.compareTo(b.startsOn));
    return coming.firstOrNull;
  }
}

Money? _money(Map<String, dynamic> json, String key) => switch (json.optional<Map<String, dynamic>>(key)) {
  final money? => Money.fromJson(money),
  null => null,
};

String? _planOf(Map<String, dynamic> json, String key) =>
    json.optional<Map<String, dynamic>>(key)?.optional<Map<String, dynamic>>('plan')?.optional<String>('name');

/// A class the new plan doesn't include, whose place is cancelled.
typedef LostPlace = ({String className, String branchName, GymTime startsAt});

/// What changing a membership to another plan comes to, before it is made.
final class PlanChangeQuote {
  const PlanChangeQuote({
    required this.planName,
    required this.startsOn,
    required this.endsOn,
    required this.price,
    required this.unusedDays,
    required this.unusedDaysLeft,
    required this.unusedValue,
    required this.credit,
    required this.toPay,
    required this.toGiveBack,
    required this.stillOwed,
    required this.mayMake,
    this.visits,
    this.visitsLeft,
    this.membershipsMoved = 0,
    this.placesLost = const [],
  });

  final String planName;
  final LocalDate startsOn;
  final LocalDate endsOn;
  final Money price;

  /// The old plan's days, and visits on a visit pack, with how many of each
  /// are left, and what the part left is worth.
  final int unusedDays;
  final int unusedDaysLeft;
  final int? visits;
  final int? visitsLeft;
  final Money unusedValue;

  /// Paid on the old plan already, off the new one's price.
  final Money credit;
  final Money toPay;

  /// Paid and not used beyond what the new plan costs.
  final Money toGiveBack;

  /// On the old plan, for the part used.
  final Money stillOwed;

  /// False for a receptionist when it leaves money to give back.
  final bool mayMake;

  /// How many memberships still to come move to follow the new plan.
  final int membershipsMoved;
  final List<LostPlace> placesLost;
}

/// What a change comes to, from the staff API's `PlanChangeResource`.
PlanChangeQuote planChangeQuoteFromJson(Map<String, dynamic> json) {
  Money money(Map<String, dynamic> json, String key) => Money.fromJson(json.field<Map<String, dynamic>>(key));
  final unused = json.field<Map<String, dynamic>>('unused');
  return PlanChangeQuote(
    planName: json.field<Map<String, dynamic>>('plan').field<String>('name'),
    startsOn: LocalDate.parse(json.field<String>('starts_on')),
    endsOn: LocalDate.parse(json.field<String>('ends_on')),
    price: money(json, 'price'),
    unusedDays: unused.optional<int>('days') ?? 0,
    unusedDaysLeft: unused.optional<int>('days_left') ?? 0,
    visits: unused.optional<int>('visits'),
    visitsLeft: unused.optional<int>('visits_left'),
    unusedValue: money(unused, 'value'),
    credit: money(json, 'credit'),
    toPay: money(json, 'to_pay'),
    toGiveBack: money(json, 'left_to_refund'),
    stillOwed: money(json, 'still_owed'),
    mayMake: json.optional<bool>('can_make') ?? true,
    membershipsMoved: json.optional<int>('memberships_moved') ?? 0,
    placesLost: [
      for (final place in json.objects('places_cancelled'))
        (
          className: place.optional<Map<String, dynamic>>('class_type')?.optional<String>('name') ?? '',
          branchName: place.optional<Map<String, dynamic>>('branch')?.optional<String>('name') ?? '',
          startsAt: GymTime.parse(place.field<String>('starts_at')),
        ),
    ],
  );
}

/// A membership from the staff API, or null when it has ended or was
/// cancelled, as the desk has nothing to do with those, unless [any].
DeskMembership? deskMembershipFromJson(Map<String, dynamic> json, {bool any = false}) {
  final status = json.field<String>('status');
  if (!any && !const {'active', 'frozen', 'upcoming'}.contains(status)) return null;
  return DeskMembership(
    id: json.field<int>('id'),
    planName: json.field<Map<String, dynamic>>('plan').field<String>('name'),
    status: status,
    startsOn: LocalDate.parse(json.field<String>('starts_on')),
    endsOn: LocalDate.parse(json.field<String>('ends_on')),
    freezeDaysAllowed: json.optional<int>('freeze_days_allowed') ?? 0,
    freezeDaysUsed: json.optional<int>('freeze_days_used') ?? 0,
    planId: json.optional<Map<String, dynamic>>('plan')?.optional<int>('id'),
    balanceDue: _money(json, 'balance_due'),
    parts: agreedPartsFromJson(json),
    changedToPlan: _planOf(json, 'changed_to'),
    changedFromPlan: _planOf(json, 'changed_from'),
    unusedValue: _money(json, 'unused_value'),
    // A cancelled one has this too, but what it gives back is the gym's call.
    leftToGiveBack: json['changed_to'] == null ? null : _money(json, 'left_to_refund'),
    isRealPlan:
        status != 'cancelled' &&
        json.optional<Map<String, dynamic>>('plan')?.optional<bool>('for_trials') != true &&
        (_money(json, 'price')?.amountMinor ?? 0) > 0,
    freezes: [
      for (final freeze in json.objects('freezes'))
        DeskFreeze(
          id: freeze.field<int>('id'),
          startsOn: LocalDate.parse(freeze.field<String>('starts_on')),
          endsOn: LocalDate.parse(freeze.field<String>('ends_on')),
          days: freeze.field<int>('days'),
          reason: freeze.optional<String>('reason'),
        ),
    ],
  );
}

/// Changing, freezing, unfreezing and cancelling a member's membership at the
/// desk (`memberships/{id}/plan-change`, `…/freezes`, `…/freezes/{freeze}/end`
/// and `…/cancellation`). Every call throws a [Failure]; the API's refusals are
/// [ValidationFailure]s on the field they are about.
final class DeskMembershipsRepository {
  const DeskMembershipsRepository(this._api, this._session);

  final ApiClient _api;
  final DeskSession Function() _session;

  String _path(String path) => deskPath(_session(), path);

  /// The member's memberships that run or are still to come, newest first.
  Future<List<DeskMembership>> memberships(int memberId) async {
    final response = await _api.get(_path('/members/$memberId/memberships'));
    return readResponse(
      () => [
        for (final membership in (response! as Map<String, dynamic>).objects('data')) ?deskMembershipFromJson(membership),
      ],
    );
  }

  /// Every one of the member's memberships, ended and cancelled too, newest
  /// first.
  Future<List<DeskMembership>> history(int memberId) async {
    final response = await _api.get(_path('/members/$memberId/memberships'));
    return readResponse(
      () => [
        for (final membership in (response! as Map<String, dynamic>).objects('data'))
          ?deskMembershipFromJson(membership, any: true),
      ],
    );
  }

  /// Freezes from [startsOn] (or today) through [endsOn]; the membership's
  /// end moves later by those days.
  Future<void> freeze(int membershipId, {LocalDate? startsOn, required LocalDate endsOn, required String reason}) =>
      _api.post(
        _path('/memberships/$membershipId/freezes'),
        body: {'starts_on': ?startsOn?.toIso(), 'ends_on': endsOn.toIso(), 'reason': reason.trim()},
      );

  /// Ends a freeze that started yesterday at the latest, or removes one
  /// still to come.
  Future<void> endFreeze(int membershipId, int freezeId) =>
      _api.post(_path('/memberships/$membershipId/freezes/$freezeId/end'));

  Future<void> cancel(int membershipId, {required String reason}) =>
      _api.post(_path('/memberships/$membershipId/cancellation'), body: {'reason': reason.trim()});

  /// What changing the membership to [planId] comes to today, priced as a
  /// sale is. Nothing is changed.
  Future<PlanChangeQuote> quoteChange(
    int membershipId,
    int planId, {
    String? promoCode,
    String? discount,
    String? discountReason,
  }) async {
    final response = await _api.get(
      _path('/memberships/$membershipId/plan-change'),
      query: {
        'plan_id': planId,
        ...salePriceToApi(promoCode: promoCode, discount: discount, discountReason: discountReason),
      },
    );
    return readResponse(() => planChangeQuoteFromJson(dataObject(response)));
  }

  /// Changes the membership to [planId], and answers with the new one. What
  /// was paid and not used moves to it; the member is told.
  Future<SoldMembership> changePlan(
    int membershipId,
    int planId, {
    String? promoCode,
    String? discount,
    String? discountReason,
  }) async {
    final response = await _api.post(
      _path('/memberships/$membershipId/plan-change'),
      body: {
        'plan_id': planId,
        ...salePriceToApi(promoCode: promoCode, discount: discount, discountReason: discountReason),
      },
    );
    return readResponse(() => soldMembershipFromJson(dataObject(response)));
  }

  /// Records money given back on a membership changed to another plan, at
  /// the desk's branch, for owners, managers and accountants.
  Future<RecordedPayment> giveBack(
    int membershipId, {
    required Money amount,
    required DeskPaymentMethod method,
    String reference = '',
  }) async {
    final branchId = switch (_session()) {
      DeskSignedIn(branch: final branch?) => branch.id,
      _ => throw StateError('No branch is chosen'),
    };
    final data = dataObject(
      await _api.post(
        _path('/memberships/$membershipId/refunds'),
        body: {
          'amount': DeskPaymentsRepository.amountText(amount),
          'method': method.api,
          if (method.hasReference) 'reference': reference.trim(),
          'branch_id': branchId,
        },
      ),
    );
    return readResponse(
      () => RecordedPayment(
        receiptNumber: data.field<String>('receipt_number'),
        amount: Money.fromJson(data.field<Map<String, dynamic>>('amount')),
      ),
    );
  }
}

final deskMembershipsRepositoryProvider = Provider<DeskMembershipsRepository>(
  (ref) => DeskMembershipsRepository(ref.watch(apiClientProvider), () => ref.read(deskSessionProvider)),
);
