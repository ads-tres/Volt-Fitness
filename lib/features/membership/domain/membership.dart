import 'dart:math';

import '../../../core/money/money.dart';
import '../../../core/time/local_date.dart';

/// From the API; the app shows it and never works it out itself.
enum MembershipStatus { active, frozen, expired, pending, cancelled, unknown }

final class Branch {
  const Branch({required this.id, required this.name, this.photoUrl});

  final String id;
  final String name;
  final String? photoUrl;
}

/// The member's current plan at the selected gym.
final class Membership {
  const Membership({
    required this.id,
    required this.planName,
    required this.status,
    required this.startsOn,
    required this.endsOn,
    this.graceEndsOn,
    this.frozenUntil,
    this.allowedBranches = const [],
    this.visitsRemaining,
    this.visitsHeld = 0,
    this.freezeDaysAllowed = 0,
    this.freezeDaysLeft = 0,
    this.freezes = const [],
    this.price,
    this.amountPaid,
    this.changedToPlan,
    this.changedFromPlan,
    this.unusedValue,
    this.leftToRefund,
  });

  /// Shown as "ends soon" from this many days before the end.
  static const endsSoonDays = 5;

  final String id;
  final String planName;
  final MembershipStatus status;
  final LocalDate startsOn;

  /// The last day the plan covers.
  final LocalDate endsOn;

  /// After expiry, the gym may still let the member in until this day.
  final LocalDate? graceEndsOn;
  final LocalDate? frozenUntil;
  final List<Branch> allowedBranches;

  /// For visit packs; null for plans with unlimited visits. Visits held by
  /// booked classes are already taken away.
  final int? visitsRemaining;

  /// Visits held by classes booked through the plan (the API's ADR 0063).
  final int visitsHeld;

  /// Days the plan lets the member freeze, and how many are still unused.
  final int freezeDaysAllowed;
  final int freezeDaysLeft;

  /// Every freeze on this membership, past and coming.
  final List<MembershipFreeze> freezes;

  /// What it was sold for, and how much of that is paid.
  final Money? price;
  final Money? amountPaid;

  /// The plan it was changed to partway through, or the one it was changed
  /// from (the API's ADR 0078). The desk makes the change.
  final String? changedToPlan;
  final String? changedFromPlan;

  /// Once changed: what the part not used was worth, taken off what is owed
  /// for it, and what the gym still has to give back.
  final Money? unusedValue;
  final Money? leftToRefund;

  /// What it came to: less than [price] once it was changed.
  Money? get charged => switch ((price, unusedValue)) {
    (final price?, final unused?) => Money(price.amountMinor - unused.amountMinor, price.currency),
    (final price, _) => price,
  };

  /// Days from [today] to the last day, 0 on the last day itself.
  int daysLeft(LocalDate today) => max(0, today.daysUntil(endsOn));

  int get totalDays => max(1, startsOn.daysUntil(endsOn));

  /// How much of the plan is left, from 1 (just started) to 0.
  double shareLeft(LocalDate today) => (daysLeft(today) / totalDays).clamp(0, 1).toDouble();

  /// The member can freeze while the plan runs (frozen or not) or before it
  /// starts, if any freeze days are left. The API checks the dates.
  bool get canFreeze =>
      freezeDaysLeft > 0 &&
      (status == MembershipStatus.active || status == MembershipStatus.frozen || status == MembershipStatus.pending);

  /// The freeze covering [today], or else the next one to come.
  MembershipFreeze? currentOrNextFreeze(LocalDate today) {
    final coming = [for (final freeze in freezes) if (freeze.endsOn.compareTo(today) >= 0) freeze]
      ..sort((a, b) => a.startsOn.compareTo(b.startsOn));
    return coming.firstOrNull;
  }

  bool endsSoon(LocalDate today) => status == MembershipStatus.active && daysLeft(today) <= endsSoonDays;
}

/// A stretch of days the membership is paused, both days included. Its
/// days are added to the membership's end date.
final class MembershipFreeze {
  const MembershipFreeze({
    required this.id,
    required this.startsOn,
    required this.endsOn,
    required this.days,
    this.inApp = false,
  });

  final String id;
  final LocalDate startsOn;
  final LocalDate endsOn;
  final int days;

  /// The member made it in the app; otherwise the gym did.
  final bool inApp;

  /// It started on or before [today], so ending it keeps the days used.
  bool hasStarted(LocalDate today) => startsOn.compareTo(today) <= 0;
}
