import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/json.dart';
import '../../../../core/time/local_date.dart';
import '../../../../core/utils/ethiopian_phone.dart';
import '../../../core/desk_session.dart';
import '../../referrals/data/desk_referrals_repository.dart';
import 'member_search.dart';

/// Someone joining at the desk, as typed.
final class NewMember {
  const NewMember({
    required this.fullName,
    required this.phone,
    this.gender,
    this.dateOfBirth,
    this.email = '',
    this.messageLanguage,
    this.emergencyContactName = '',
    this.emergencyContactPhone = '',
    this.sentBy,
  });

  final String fullName;
  final String phone;

  /// `female` or `male`.
  final String? gender;
  final LocalDate? dateOfBirth;
  final String email;

  /// `en` or `am`: the language of their texts and pushes.
  final String? messageLanguage;
  final String emergencyContactName;
  final String emergencyContactPhone;

  /// The member who sent them (the API's ADR 0076), or null. Sent only when
  /// adding them.
  final WhoSentThem? sentBy;

  /// As `POST members` takes it, at [homeBranchId]. An Ethiopian mobile is
  /// sent as E.164; anything else as typed, for the API to judge. With
  /// [everyField], as `PUT members/{id}` takes it: a field left empty is
  /// sent as null, which clears it.
  Map<String, Object?> toApi(int homeBranchId, {bool everyField = false}) {
    String? optional(String value) => value.trim().isEmpty ? null : value.trim();
    String phoneOf(String typed) => EthiopianPhone.normalize(typed) ?? typed.trim();
    final optionalFields = <String, Object?>{
      'gender': gender,
      'date_of_birth': dateOfBirth?.toIso(),
      'email': optional(email),
      'message_language': messageLanguage,
      'emergency_contact_name': optional(emergencyContactName),
      'emergency_contact_phone': optional(emergencyContactPhone) == null ? null : phoneOf(emergencyContactPhone),
    };
    return {
      'full_name': fullName.trim(),
      'phone': phoneOf(phone),
      'home_branch_id': homeBranchId,
      for (final MapEntry(:key, :value) in optionalFields.entries)
        if (everyField || value != null) key: value,
    };
  }
}

/// Adding a member at the desk (`POST /organizations/{gym}/members`), with
/// the desk's branch as their home branch. Throws a [Failure]; the API's
/// refusals are [ValidationFailure]s on the field they are about.
final class NewMemberRepository {
  const NewMemberRepository(this._api, this._session);

  final ApiClient _api;
  final DeskSession Function() _session;

  Future<DeskMember> add(NewMember member) async {
    final session = _session();
    final branchId = switch (session) {
      DeskSignedIn(branch: final branch?) => branch.id,
      _ => throw StateError('No branch is chosen'),
    };
    final response = await _api.post(
      deskPath(session, '/members'),
      body: {...member.toApi(branchId), ...?member.sentBy?.toApi()},
    );
    return readResponse(
      () => deskMemberFromJson((response! as Map<String, dynamic>).field<Map<String, dynamic>>('data')),
    );
  }

  /// Changes the member's details to [member] (`PUT members/{id}`), with
  /// [homeBranchId] as their home branch.
  Future<void> update(int memberId, NewMember member, {required int homeBranchId}) =>
      _api.put(deskPath(_session(), '/members/$memberId'), body: member.toApi(homeBranchId, everyField: true));
}

final newMemberRepositoryProvider = Provider<NewMemberRepository>(
  (ref) => NewMemberRepository(ref.watch(apiClientProvider), () => ref.read(deskSessionProvider)),
);

/// What the signed-in staff member's role lets them do at the desk, as the
/// API's policies allow: owners, managers and receptionists add members,
/// sell plans and freeze memberships; only owners and managers cancel one.
/// Accountants do none of these, and trainers don't see payments.
typedef DeskRoles = ({
  bool mayAddMembers,
  bool maySell,
  bool mayFreeze,
  bool mayCancel,
  bool maySeePayments,
  bool mayRefund,
  bool mayRunClasses,
  bool mayManageTrainers,
  bool mayAddTimeOff,
  bool mayWorkWithLeads,
  bool maySeeRevenueInsights,
  bool maySeeInsights,
  bool mayCloseCash,
  bool mayCheckCash,
  bool maySeeEveryonesCash,
  bool mayTrackProgress,
  bool maySeeRota,
});

final deskRolesProvider = Provider<DeskRoles>((ref) {
  final role = switch (ref.watch(deskSessionProvider)) {
    DeskSignedIn(gym: final gym?) => gym.role,
    _ => null,
  };
  final front = const {'owner', 'manager', 'receptionist'}.contains(role);
  return (
    mayAddMembers: front,
    maySell: front,
    mayFreeze: front,
    mayCancel: role == 'owner' || role == 'manager',
    // Everyone but trainers sees what members paid.
    maySeePayments: role != null && role != 'trainer',
    // Giving a member money back (ADR 0008).
    mayRefund: const {'owner', 'manager', 'accountant'}.contains(role),
    // Booking members on a class or a training session and marking who came
    // (ADR 0052 and 0055): the desk, and its trainer, who only sees their own.
    mayRunClasses: front || role == 'trainer',
    // Listing the staff and setting trainers' hours (ADR 0019 and 0054).
    // Trainers add their own time off too.
    mayManageTrainers: role == 'owner' || role == 'manager',
    mayAddTimeOff: const {'owner', 'manager', 'trainer'}.contains(role),
    // People who asked about joining, and their free trials (ADR 0075).
    mayWorkWithLeads: front,
    // The gym's money month by month goes to the roles that see its money;
    // the other insights to owners and managers (the API's ADR 0040).
    maySeeRevenueInsights: const {'owner', 'manager', 'accountant'}.contains(role),
    maySeeInsights: role == 'owner' || role == 'manager',
    // Cash counts (ADR 0046): whoever takes cash closes their own; owners
    // and managers check them; accountants see them all too.
    mayCloseCash: const {'owner', 'manager', 'accountant', 'receptionist'}.contains(role),
    mayCheckCash: role == 'owner' || role == 'manager',
    maySeeEveryonesCash: const {'owner', 'manager', 'accountant'}.contains(role),
    // Members' measurements and goals are health data (ADR 0074): trainers
    // see those they train, managers their branch's. The API tells which.
    mayTrackProgress: const {'owner', 'manager', 'trainer'}.contains(role),
    // Everyone's shifts, hours worked and when they came and went (ADR
    // 0079). Whom they may change is in the rota's own rights.
    maySeeRota: const {'owner', 'manager', 'accountant'}.contains(role),
  );
});
