import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;

import '../../../../core/errors/failure.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/json.dart';
import '../../../../core/time/local_date.dart';
import '../../../../core/utils/ethiopian_phone.dart';
import '../../../core/desk_session.dart';
import '../../../core/paged_list.dart';
import '../../../core/staff_list.dart';
import '../../referrals/data/desk_referrals_repository.dart';
import '../domain/desk_lead.dart';

({int id, String name})? _someone(Map<String, dynamic>? json) =>
    json == null ? null : (id: json.field<int>('id'), name: json.optional<String>('name') ?? '');

String? _text(Map<String, dynamic> json, String key) {
  final text = json.optional<String>(key)?.trim() ?? '';
  return text.isEmpty ? null : text;
}

DateTime? _moment(Map<String, dynamic> json, String key) => switch (json.optional<String>(key)) {
  final at? => DateTime.parse(at).toUtc(),
  null => null,
};

/// A lead from the staff API's `LeadResource`.
DeskLead deskLeadFromJson(Map<String, dynamic> json) => DeskLead(
  id: json.field<int>('id'),
  name: json.field<String>('full_name'),
  phone: json.field<String>('phone'),
  email: _text(json, 'email'),
  source: LeadSource.values.firstWhere(
    (source) => source.api == json.optional<String>('source'),
    orElse: () => LeadSource.other,
  ),
  interest: _text(json, 'interest'),
  status: LeadStatus.values.firstWhere(
    (status) => status.api == json.optional<String>('status'),
    orElse: () => LeadStatus.unknown,
  ),
  branch: _someone(json.optional('branch')),
  assignedTo: _someone(json.optional('assigned_to')),
  nextFollowUpOn: switch (json.optional<String>('next_follow_up_on')) {
    final day? => LocalDate.parse(day),
    null => null,
  },
  memberId: json.optional<int>('member_id'),
  referredBy: _someone(json.optional('referred_by')),
  addedAt: DateTime.parse(json.field<String>('added_at')).toUtc(),
  addedBy: _someone(json.optional('added_by'))?.name,
  trialStartedAt: _moment(json, 'trial_started_at'),
  joinedAt: _moment(json, 'joined_at'),
  lostReason: switch (json.optional<Map<String, dynamic>>('lost')) {
    final lost? => _text(lost, 'reason'),
    null => null,
  },
  history: json['history'] is! List
      ? null
      : [
          for (final note in json.objects('history'))
            (
              id: note.field<int>('id'),
              kind: LeadNoteKind.values.firstWhere(
                (kind) => kind.api == note.optional<String>('kind'),
                orElse: () => LeadNoteKind.note,
              ),
              body: note.optional<String>('body') ?? '',
              by: _someone(note.optional('by'))?.name,
              at: DateTime.parse(note.field<String>('at')).toUtc(),
            ),
        ],
);

/// A lead as typed at the desk.
final class NewLead {
  const NewLead({
    required this.name,
    required this.phone,
    required this.source,
    this.email = '',
    this.interest = '',
    this.branchId,
    this.followUpOn,
    this.sentBy,
  });

  final String name;
  final String phone;
  final LeadSource source;
  final String email;
  final String interest;

  /// Null when they aren't sure yet.
  final int? branchId;
  final LocalDate? followUpOn;

  /// The member who sent them, or null (ADR 0076).
  final WhoSentThem? sentBy;
}

/// Leads at the desk (the gym platform's ADR 0075): people who asked about
/// joining, for owners, managers and receptionists. Those at their branches
/// and those who named none. Every call throws a [Failure]; the API's
/// refusals are [ValidationFailure]s.
final class DeskLeadsRepository {
  const DeskLeadsRepository(this._api, this._session);

  final ApiClient _api;
  final DeskSession Function() _session;

  String _path(String path) => deskPath(_session(), path);

  /// Leads, the latest added first and 50 a page; those due with the longest
  /// waiting first. With a [search], every lead whose name or phone matches.
  Future<DeskPage<DeskLead>> leads(LeadQuery query, {int page = 1}) async => deskPageFromJson(
    await _api.get(
      _path('/leads'),
      query: {
        if (query.search.isNotEmpty)
          'search': query.search
        else
          ...switch (query.filter) {
            LeadFilter.due => const {'due': 1},
            LeadFilter.open => const {'open': 1},
            LeadFilter.trial => {'status': LeadStatus.trial.api},
            LeadFilter.joined => {'status': LeadStatus.joined.api},
            LeadFilter.lost => {'status': LeadStatus.lost.api},
          },
        'page': page,
      },
    ),
    deskLeadFromJson,
  );

  /// One lead with their history.
  Future<DeskLead> lead(int leadId) async => _read(await _api.get(_path('/leads/$leadId')));

  /// Adds someone who asked about joining. If their phone has an open or
  /// lost lead, this is added to that one's history and that one comes back,
  /// without its history when it is at a branch they don't work at.
  Future<DeskLead> add(NewLead lead) async => _read(
    await _api.post(
      _path('/leads'),
      body: {
        'full_name': lead.name.trim(),
        'phone': EthiopianPhone.normalize(lead.phone) ?? lead.phone.trim(),
        'source': lead.source.api,
        if (lead.email.trim().isNotEmpty) 'email': lead.email.trim(),
        if (lead.interest.trim().isNotEmpty) 'interest': lead.interest.trim(),
        'branch_id': ?lead.branchId,
        'next_follow_up_on': ?lead.followUpOn?.toIso(),
        ...?lead.sentBy?.toApi(),
      },
    ),
  );

  /// Changes what is different from [lead]. The phone stays: another number
  /// is another lead.
  Future<DeskLead> change(
    DeskLead lead, {
    required String name,
    required String email,
    required LeadSource source,
    required String interest,
    required int? branchId,
  }) async {
    String? typed(String text) => text.trim().isEmpty ? null : text.trim();
    return _read(
      await _api.patch(
        _path('/leads/${lead.id}'),
        body: {
          if (name.trim() != lead.name) 'full_name': name.trim(),
          if (typed(email) != lead.email) 'email': typed(email),
          if (source != lead.source) 'source': source.api,
          if (typed(interest) != lead.interest) 'interest': typed(interest),
          if (branchId != lead.branch?.id) 'branch_id': branchId,
        },
      ),
    );
  }

  /// Sets the day to follow the lead up, null for none, and who does, when
  /// [assignTo] is given: null in it is nobody.
  Future<DeskLead> followUp(int leadId, LocalDate? day, {({int? staffId})? assignTo}) async => _read(
    await _api.patch(
      _path('/leads/$leadId'),
      body: {if (assignTo case (:final staffId)) 'assigned_staff_id': staffId, 'next_follow_up_on': day?.toIso()},
    ),
  );

  /// Logs a call, visit or note, and the next day to follow up; without one,
  /// the day set before stays. A call or visit makes a new lead contacted.
  Future<DeskLead> log(int leadId, LeadNoteKind kind, String body, {LocalDate? followUpOn}) async => _read(
    await _api.post(
      _path('/leads/$leadId/notes'),
      body: {'kind': kind.api, 'body': body.trim(), 'next_follow_up_on': ?followUpOn?.toIso()},
    ),
  );

  /// Gives the lead a free trial from today at the desk's branch: they
  /// become a member, whom the desk and the door let in.
  Future<DeskLead> startTrial(int leadId, int planId) async {
    final session = _session();
    final branchId = switch (session) {
      DeskSignedIn(branch: final branch?) => branch.id,
      _ => throw StateError('No branch is chosen'),
    };
    return _read(await _api.post(_path('/leads/$leadId/trial'), body: {'branch_id': branchId, 'plan_id': planId}));
  }

  /// They won't join, and nobody follows them up.
  Future<DeskLead> lose(int leadId, {required String reason}) async =>
      _read(await _api.post(_path('/leads/$leadId/lost'), body: {'reason': reason.trim()}));

  /// Follows a lost lead up again.
  Future<DeskLead> reopen(int leadId) async => _read(await _api.post(_path('/leads/$leadId/reopen')));

  /// Who may follow up leads at [branchId], or at any branch: owners,
  /// managers and receptionists who work there, by name. Only owners and
  /// managers may list the staff.
  Future<List<DeskStaffMember>> whoMayFollowUp(int? branchId) async => [
    for (final staff in await readStaff(_api, _session()))
      if (const {'owner', 'manager', 'receptionist'}.contains(staff.role))
        if (branchId == null || staff.worksAt(branchId)) staff,
  ]..sort((a, b) => a.name.compareTo(b.name));

  DeskLead _read(Object? response) => readResponse(() => deskLeadFromJson(dataObject(response)));
}

final deskLeadsRepositoryProvider = Provider<DeskLeadsRepository>(
  (ref) => DeskLeadsRepository(ref.watch(apiClientProvider), () => ref.read(deskSessionProvider)),
);

/// The leads of [LeadFilter], or, with a search, all that match it.
typedef LeadQuery = ({LeadFilter filter, String search});

final class LeadPages extends PagedNotifier<DeskLead> {
  LeadPages(this.query);

  final LeadQuery query;

  @override
  Future<DeskPage<DeskLead>> fetch(int page) => ref.read(deskLeadsRepositoryProvider).leads(query, page: page);
}

final deskLeadsProvider = NotifierProvider.autoDispose.family<LeadPages, PagedList<DeskLead>, LeadQuery>(LeadPages.new);

final deskLeadProvider = FutureProvider.autoDispose.family<DeskLead, int>(
  (ref, leadId) => ref.read(deskLeadsRepositoryProvider).lead(leadId),
);

/// Who may follow up a lead at a branch, or, for null, at any.
final leadFollowersProvider = FutureProvider.autoDispose.family<List<DeskStaffMember>, int?>(
  (ref, branchId) => ref.read(deskLeadsRepositoryProvider).whoMayFollowUp(branchId),
);

/// Loads every open list of leads and every open lead again with
/// [invalidate], after a change to any of them.
void reloadLeads(void Function(ProviderOrFamily provider) invalidate) =>
    [deskLeadsProvider, deskLeadProvider].forEach(invalidate);
