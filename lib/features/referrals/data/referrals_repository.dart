import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/json.dart';
import '../../../core/tenant/gym_path.dart';
import '../../../core/tenant/selected_organization.dart';
import '../domain/referrals.dart';

/// `GET referrals`.
Referrals referralsFromJson(Map<String, dynamic> json) {
  ReferralGift? gift(String key) => switch (json.optional<Map<String, dynamic>>(key)) {
    final gift? => (discount: gift.field<String>('discount'), days: gift.field<int>('days')),
    null => null,
  };
  final friends = json.optional<Map<String, dynamic>>('friends');
  return Referrals(
    isOn: json.field<bool>('on'),
    code: json.optional<String>('code'),
    link: json.optional<String>('link'),
    youGet: gift('you_get'),
    friendGets: gift('friend_gets'),
    invited: friends?.optional<int>('sent') ?? 0,
    joined: friends?.optional<int>('joined') ?? 0,
    earned: friends?.optional<int>('rewarded') ?? 0,
  );
}

/// The member's refer a friend at the selected gym. Throws a `Failure`.
final class ReferralsRepository {
  ReferralsRepository(this._api, this._gym);

  final ApiClient _api;
  final String? Function() _gym;

  Future<Referrals> referrals() async {
    final data = dataObject(await _api.get(gymPath(_gym(), '/referrals')));
    return readResponse(() => referralsFromJson(data));
  }
}

final referralsRepositoryProvider = Provider<ReferralsRepository>(
  (ref) => ReferralsRepository(ref.watch(apiClientProvider), () => ref.read(selectedOrganizationProvider)?.id),
);

final referralsProvider = FutureProvider.autoDispose<Referrals>((ref) {
  ref.watch(selectedOrganizationProvider.select((organization) => organization?.id));
  return ref.watch(referralsRepositoryProvider).referrals();
});
