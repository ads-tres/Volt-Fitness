import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/json.dart';
import '../../../core/desk_session.dart';
import '../../member/data/member_profile_repository.dart';

/// The member who sent someone to the gym (the gym platform's ADR 0076):
/// one found by name or phone, or one whose invite code was given.
sealed class WhoSentThem {
  const WhoSentThem();

  /// The fields the API answers its refusals on.
  static const fields = {'referral_code', 'referred_by_member_id'};

  /// As `POST leads`, `POST members` and `PATCH members/{id}` take it.
  Map<String, Object?> toApi();

  /// What the API refused about who sent them, or null.
  static String? refusalIn(Map<String, List<String>> errors) =>
      fields.map((field) => errors[field]?.firstOrNull).nonNulls.firstOrNull;
}

final class SentByMember extends WhoSentThem {
  const SentByMember(this.id, this.name);

  final int id;
  final String name;

  @override
  Map<String, Object?> toApi() => {'referred_by_member_id': id};
}

final class SentByCode extends WhoSentThem {
  const SentByCode(this.code);

  final String code;

  /// [typed] as an invite code, when it can be one: six of the letters and
  /// digits the API makes them of, however they are typed.
  static SentByCode? from(String typed) {
    final code = typed.replaceAll(RegExp(r'\s'), '').toUpperCase();
    return RegExp(r'^[A-HJ-NP-Z2-9]{6}$').hasMatch(code) ? SentByCode(code) : null;
  }

  @override
  Map<String, Object?> toApi() => {'referral_code': code};
}

/// Refer a friend at the desk. Every call throws a [Failure]; the API's
/// refusals are [ValidationFailure]s on one of [WhoSentThem.fields].
final class DeskReferralsRepository {
  const DeskReferralsRepository(this._api, this._session);

  final ApiClient _api;
  final DeskSession Function() _session;

  /// Whether the gym gives anything for a friend who joins (`GET settings`).
  Future<bool> isOn() async {
    final data = dataObject(await _api.get(deskPath(_session(), '/settings')));
    return readResponse(() => data.optional<Map<String, dynamic>>('refer_a_friend')?.optional<bool>('on') ?? false);
  }

  /// Records who sent the member, until their first plan; it stays.
  Future<DeskMemberProfile> record(int memberId, WhoSentThem sentBy) async {
    final response = await _api.patch(deskPath(_session(), '/members/$memberId'), body: sentBy.toApi());
    return readResponse(() => deskMemberProfileFromJson(dataObject(response)));
  }
}

final deskReferralsRepositoryProvider = Provider<DeskReferralsRepository>(
  (ref) => DeskReferralsRepository(ref.watch(apiClientProvider), () => ref.read(deskSessionProvider)),
);

/// Whether refer a friend is on at the gym.
final referAFriendOnProvider = FutureProvider.autoDispose<bool>(
  (ref) => ref.read(deskReferralsRepositoryProvider).isOn(),
);
