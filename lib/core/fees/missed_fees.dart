import '../money/money.dart';
import '../network/json.dart';

/// What cancelling late and not coming cost, for a class or a training
/// session (the gym platform's ADR 0087); null for nothing, as at most gyms.
/// A booking keeps those it was made with.
typedef MissedFees = ({Money? lateCancel, Money? noShow});

const MissedFees noMissedFees = (lateCancel: null, noShow: null);

/// The `late_cancel_fee` and `no_show_fee` of a class, booking, training or
/// session.
MissedFees missedFeesFromJson(Map<String, dynamic> json) =>
    (lateCancel: feeFromJson(json, 'late_cancel_fee'), noShow: feeFromJson(json, 'no_show_fee'));

/// A fee such as `cancel_fee_now`, or null for none.
Money? feeFromJson(Map<String, dynamic> json, String key) => switch (json.optional<Map<String, dynamic>>(key)) {
  final fee? => Money.fromJson(fee),
  null => null,
};
