/// What one side gets when a friend joins: a promo code for [discount]
/// ("300", or "10%"), good for [days] days.
typedef ReferralGift = ({String discount, int days});

/// Refer a friend (the gym platform's ADR 0076): the member's code and link
/// to share, what each side gets, and how many friends came of it. The API
/// never says which friends.
final class Referrals {
  const Referrals({
    required this.isOn,
    this.link,
    this.code,
    this.youGet,
    this.friendGets,
    this.invited = 0,
    this.joined = 0,
    this.earned = 0,
  });

  /// While off the gym gives nothing for it.
  final bool isOn;

  /// Said at the front desk; the link carries it too.
  final String? code;

  /// The gym's sign-up page with the code on it; null at a gym without the
  /// page, whose friends say the code at the desk.
  final String? link;

  final ReferralGift? youGet;
  final ReferralGift? friendGets;

  /// Friends invited, those who bought a first plan, and the codes earned
  /// for them.
  final int invited;
  final int joined;
  final int earned;

  /// Offered only while it gives something and there is a code to share.
  bool get isOffered => isOn && code != null;
}
