import '../../../../core/time/local_date.dart';

/// Where a lead stands (the gym platform's ADR 0075).
enum LeadStatus {
  fresh('new'),
  contacted('contacted'),
  trial('trial'),
  joined('joined'),
  lost('lost'),

  /// One a newer API may add.
  unknown('');

  const LeadStatus(this.api);

  final String api;

  /// Still to follow up: joined and lost leads are closed.
  bool get isOpen => this == fresh || this == contacted || this == trial;
}

/// Where a lead heard of the gym or reached it.
enum LeadSource {
  desk('desk'),
  phoneCall('phone_call'),
  socialMedia('social_media'),
  referral('referral'),
  other('other'),

  /// The gym's public sign-up page, which sets this itself.
  onlineForm('online_form');

  const LeadSource(this.api);

  final String api;

  /// Those staff choose from.
  static const forStaff = [desk, phoneCall, socialMedia, referral, other];
}

/// An entry in a lead's history: what staff logged, or what happened.
enum LeadNoteKind {
  call('call'),
  visit('visit'),
  note('note'),
  sms('sms'),
  signedUp('signed_up'),
  trial('trial'),
  joined('joined'),
  lost('lost'),
  reopened('reopened');

  const LeadNoteKind(this.api);

  final String api;

  /// Those staff log by hand.
  static const logged = [call, visit, note];
}

typedef LeadNote = ({int id, LeadNoteKind kind, String body, String? by, DateTime at});

/// Someone who asked about joining: who they are, what they want, who
/// follows them up and when, and where they stand.
final class DeskLead {
  const DeskLead({
    required this.id,
    required this.name,
    required this.phone,
    required this.source,
    required this.status,
    required this.addedAt,
    this.email,
    this.interest,
    this.branch,
    this.assignedTo,
    this.nextFollowUpOn,
    this.memberId,
    this.referredBy,
    this.addedBy,
    this.trialStartedAt,
    this.joinedAt,
    this.lostReason,
    this.history,
  });

  final int id;
  final String name;

  /// E.164.
  final String phone;
  final String? email;
  final LeadSource source;

  /// What they want, in the words of who added them or their own.
  final String? interest;
  final LeadStatus status;

  /// Null when they named none.
  final ({int id, String name})? branch;
  final ({int id, String name})? assignedTo;
  final LocalDate? nextFollowUpOn;

  /// Set once they had a trial or bought a plan.
  final int? memberId;

  /// The member who sent them (ADR 0076).
  final ({int id, String name})? referredBy;

  /// In UTC, as are the others.
  final DateTime addedAt;
  final String? addedBy;
  final DateTime? trialStartedAt;
  final DateTime? joinedAt;
  final String? lostReason;

  /// Newest first; null in lists, and for a lead at a branch the staff
  /// member doesn't work at.
  final List<LeadNote>? history;

  /// To follow up on [today] or before.
  bool isDue(LocalDate today) => status.isOpen && (nextFollowUpOn?.compareTo(today) ?? 1) <= 0;
}

/// Which leads a list shows.
enum LeadFilter { due, open, trial, joined, lost }
