/// A message to the staff member at this gym, from the inbox or a push:
/// an online payment, a refund to make, a member freezing or ending a
/// freeze in the app, or the morning's members to call. Its title and body
/// come written, in the staff member's language.
final class StaffMessage {
  const StaffMessage({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.createdAt,
    this.data = const {},
    this.readAt,
  });

  static const membersToCall = 'staff_members_to_call';

  /// A member turned away at the door (ADR 0050); `data.member_id` says who.
  static const turnedAway = 'staff_turned_away';

  /// Classes left without a trainer; `data.group_class_id` is the first.
  static const classesNeedATrainer = 'staff_classes_need_a_trainer';

  /// To a trainer (ADR 0052): a member asked for a session in the app,
  /// cancelled one, or bought training with them; `data.training_pack_id`
  /// says which.
  static const aboutTraining = {'staff_session_asked', 'staff_session_cancelled', 'staff_new_client'};

  /// Someone signed up on the gym's public page (ADR 0075);
  /// `data.lead_id` says who. The message doesn't name them.
  static const newLead = 'staff_new_lead';

  /// Cash from someone's drawer, to confirm (ADR 0070);
  /// `data.cash_handover_id` says which.
  static const cashHandedOver = 'staff_cash_handed_over';

  /// Someone else changed the staff member's shifts (ADR 0079);
  /// `data.shifts_from` is the first day that differs.
  static const shiftsChanged = {'staff_week_changed', 'staff_day_changed', 'staff_days_changed'};

  /// To owners and managers: someone hasn't come for a shift going on.
  static const someoneLate = 'staff_late';

  /// Time off asked for, or answered (ADR 0085); `data.leave_request_id`
  /// says which. The message doesn't say what it is for.
  static const aboutTimeOff = {'staff_time_off_asked', 'staff_time_off_approved', 'staff_time_off_refused'};

  /// A swap of shifts, from being asked to being approved;
  /// `data.shift_swap_id` says which.
  static const aboutSwaps = {
    'staff_swap_asked',
    'staff_exchange_asked',
    'staff_shift_offered',
    'staff_swap_accepted',
    'staff_swap_declined',
    'staff_swap_withdrawn',
    'staff_swap_to_approve',
    'staff_swap_approved',
    'staff_exchange_approved',
    'staff_swap_refused',
  };

  /// Staff pay sent to an owner to approve (ADR 0080); `data.pay_to_approve`
  /// is the month, as `YYYY-MM`.
  static const payToApprove = 'staff_pay_to_approve';

  /// A month they were paid for; `data.month_pay_id` says which. It never
  /// says how much.
  static const paid = 'staff_paid';

  /// What else happens to their own pay: a payment undone, an advance, and
  /// someone else's change to the bank account it goes to (ADR 0086).
  static const aboutMyPay = {
    'staff_payment_undone',
    'staff_advance_given',
    'staff_pay_account_entered',
    'staff_pay_account_set',
    'staff_pay_account_confirmed',
    'staff_pay_account_refused',
    'staff_pay_account_removed',
  };

  /// To owners: someone's bank account waits to be confirmed.
  static const payAccountToConfirm = 'staff_pay_account_to_confirm';

  final String id;
  final String type;
  final String title;
  final String body;

  /// The ids of what it is about, such as `payment_id`, kept for the screens
  /// the desk may gain.
  final Map<String, Object?> data;

  /// An id in [data], which the API sends as text.
  int? idOf(String key) => int.tryParse('${data[key] ?? ''}');

  /// A day in [data], as `YYYY-MM-DD`.
  String? dayOf(String key) => switch (data[key]) {
    final String day when RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(day) => day,
    _ => null,
  };

  /// A month in [data], as `YYYY-MM`.
  String? monthOf(String key) => switch (data[key]) {
    final String month when RegExp(r'^\d{4}-(0[1-9]|1[0-2])$').hasMatch(month) => month,
    _ => null,
  };

  /// In UTC.
  final DateTime createdAt;
  final DateTime? readAt;

  bool get isRead => readAt != null;

  StaffMessage markedRead(DateTime at) =>
      StaffMessage(id: id, type: type, title: title, body: body, createdAt: createdAt, data: data, readAt: readAt ?? at);
}

/// What staff can be told about, each by push, SMS or both.
enum StaffTopic {
  onlinePayments('online_payments'),
  refunds('refunds'),
  appFreezes('app_freezes'),
  membersToCall('members_to_call'),
  turnedAway('turned_away'),
  training('training'),
  classes('classes'),
  offers('offers'),
  cash('cash'),
  leads('leads'),
  shifts('shifts'),
  pay('pay');

  const StaffTopic(this.apiName);

  final String apiName;
}

/// How the staff member wants to hear about one topic.
typedef StaffChannels = ({bool push, bool sms});
