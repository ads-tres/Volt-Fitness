import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/errors/failure.dart';
import 'package:gym_mobile/core/network/api_client.dart';
import 'package:gym_mobile/core/time/local_date.dart';
import 'package:gym_mobile/staff/core/desk_session.dart';
import 'package:gym_mobile/staff/fake_front_desk.dart';
import 'package:gym_mobile/staff/features/desk/data/member_search.dart';
import 'package:gym_mobile/staff/features/leads/data/desk_leads_repository.dart';
import 'package:gym_mobile/staff/features/leads/domain/desk_lead.dart';
import 'package:gym_mobile/staff/features/numbers/data/numbers_repository.dart';
import 'package:gym_mobile/staff/features/plans/data/desk_plans_repository.dart';

import '../support/test_doubles.dart';

/// Leads and free trials at the desk, as the staff API describes them (the
/// gym platform's ADR 0075).
void main() {
  const today = LocalDate(2026, 10, 14);

  Map<String, Object?> leadOf({Map<String, Object?> extra = const {}}) => {
    'id': 902,
    'full_name': 'Yared Mekonnen',
    'phone': '+251955000002',
    'email': null,
    'source': 'phone_call',
    'interest': 'A monthly plan, mornings',
    'status': 'contacted',
    'branch': {'id': 1, 'name': 'Main Branch'},
    'assigned_to': {'id': 2, 'name': 'Hana Bekele'},
    'next_follow_up_on': '2026-10-15',
    'member_id': null,
    'referred_by': null,
    'added_at': '2026-10-13T08:00:00+00:00',
    'added_by': {'id': 2, 'name': 'Hana Bekele'},
    'trial_started_at': null,
    'joined_at': null,
    'lost': null,
    ...extra,
  };

  Future<ProviderContainer> desk({
    StubAdapter? adapter,
    String phone = FakeFrontDesk.staffPhone,
    String role = 'owner',
    int branchId = 1,
  }) async {
    final container = ProviderContainer.test(
      overrides: await testOverrides(
        fakeBackend: adapter == null,
        fakeAdapter: FakeFrontDesk(latency: Duration.zero, now: () => testNow),
      ),
    );
    if (adapter != null) container.read(dioProvider).httpClientAdapter = adapter;
    final session = container.read(deskSessionProvider.notifier);
    await session.signIn(
      token: adapter == null ? 'fake-desk-token:$phone' : '9|desk',
      name: 'Demo',
      gyms: [DeskGym(slug: 'demo-gym', name: 'Demo Gym', role: role, worksAtAllBranches: true)],
    );
    await session.selectBranch(DeskBranch(id: branchId, name: branchId == 1 ? 'Main Branch' : 'Bole Branch'));
    return container;
  }

  Matcher refused(String field, String message) =>
      throwsA(isA<ValidationFailure>().having((failure) => failure.fieldErrors[field], field, [message]));

  Future<List<int>> idsOf(DeskLeadsRepository leads, LeadFilter filter, {String search = ''}) async => [
    for (final lead in (await leads.leads((filter: filter, search: search))).items) lead.id,
  ];

  test('reads a lead, with their history only when it is sent', () {
    final listed = deskLeadFromJson(leadOf());
    expect((listed.name, listed.source, listed.status), ('Yared Mekonnen', LeadSource.phoneCall, LeadStatus.contacted));
    expect((listed.branch?.name, listed.assignedTo?.id, listed.addedBy), ('Main Branch', 2, 'Hana Bekele'));
    expect((listed.nextFollowUpOn, listed.email, listed.memberId), (const LocalDate(2026, 10, 15), null, null));
    expect(listed.history, isNull);

    final lost = deskLeadFromJson(
      leadOf(
        extra: {
          'status': 'lost',
          'branch': null,
          'assigned_to': null,
          'next_follow_up_on': null,
          'referred_by': {'id': 4, 'name': 'Meron Bekele'},
          'lost': {'at': '2026-10-14T06:00:00+00:00', 'reason': 'Too far'},
          'history': [
            {'id': 2, 'kind': 'lost', 'body': 'Too far', 'by': null, 'at': '2026-10-14T06:00:00+00:00'},
            {
              'id': 1,
              'kind': 'something_new',
              'body': '…',
              'by': {'id': 2, 'name': 'Hana'},
              'at': '2026-10-13T06:00:00+00:00',
            },
          ],
        },
      ),
    );
    expect((lost.lostReason, lost.referredBy?.name, lost.branch), ('Too far', 'Meron Bekele', null));
    expect(lost.history!.map((note) => (note.kind, note.by)), [(LeadNoteKind.lost, null), (LeadNoteKind.note, 'Hana')]);

    final newer = deskLeadFromJson(leadOf(extra: {'status': 'on_hold', 'source': 'billboard'}));
    expect((newer.status, newer.status.isOpen, newer.source), (LeadStatus.unknown, false, LeadSource.other));
  });

  test('a lead is due on its day and after, while it is open', () {
    DeskLead on(String? day, {String status = 'new'}) =>
        deskLeadFromJson(leadOf(extra: {'next_follow_up_on': day, 'status': status}));
    expect(on('2026-10-14').isDue(today), isTrue);
    expect(on('2026-10-01').isDue(today), isTrue);
    expect(on('2026-10-15').isDue(today), isFalse);
    expect(on(null).isDue(today), isFalse);
    expect(on('2026-10-14', status: 'lost').isDue(today), isFalse);
  });

  test('asks for the leads of a filter, or for all that match a search', () async {
    final adapter = StubAdapter(
      (_) => jsonResponse(200, {
        'data': [leadOf()],
        'links': {'next': 'https://gym.test?page=2'},
      }),
    );
    final leads = (await desk(adapter: adapter)).read(deskLeadsRepositoryProvider);
    for (final filter in LeadFilter.values) {
      expect((await leads.leads((filter: filter, search: ''))).hasMore, isTrue);
    }
    await leads.leads((filter: LeadFilter.lost, search: 'yared'), page: 2);

    expect(adapter.requests.first.path, '/organizations/demo-gym/leads');
    expect(adapter.requests.map((request) => request.queryParameters), [
      {'due': 1, 'page': 1},
      {'open': 1, 'page': 1},
      {'status': 'trial', 'page': 1},
      {'status': 'joined', 'page': 1},
      {'status': 'lost', 'page': 1},
      {'search': 'yared', 'page': 2},
    ]);
  });

  test('sends what was typed, and only what changed', () async {
    final adapter = StubAdapter((_) => jsonResponse(200, {'data': leadOf()}));
    final leads = (await desk(adapter: adapter)).read(deskLeadsRepositoryProvider);
    final lead = deskLeadFromJson(leadOf());

    await leads.add(
      const NewLead(
        name: ' Yared ',
        phone: '0955 00 00 02',
        source: LeadSource.phoneCall,
        branchId: 1,
        followUpOn: today,
      ),
    );
    await leads.add(const NewLead(name: 'Yared', phone: '0955000002', source: LeadSource.desk));
    await leads.change(lead, name: lead.name, email: '', source: lead.source, interest: '', branchId: null);
    await leads.change(
      lead,
      name: 'Yared M.',
      email: 'y@example.com',
      source: LeadSource.referral,
      interest: lead.interest!,
      branchId: 1,
    );
    await leads.followUp(902, today);
    await leads.followUp(902, null, assignTo: (staffId: null));
    await leads.log(902, LeadNoteKind.visit, ' Came by ', followUpOn: today);
    await leads.log(902, LeadNoteKind.note, 'Shy');
    await leads.startTrial(902, 5);
    await leads.lose(902, reason: ' Too far ');
    await leads.reopen(902);

    expect(
      [
        for (final request in adapter.requests)
          [request.method, request.path.replaceFirst('/organizations/demo-gym/', ''), request.data],
      ],
      [
        [
          'POST',
          'leads',
          {
            'full_name': 'Yared',
            'phone': '+251955000002',
            'source': 'phone_call',
            'branch_id': 1,
            'next_follow_up_on': '2026-10-14',
          },
        ],
        [
          'POST',
          'leads',
          {'full_name': 'Yared', 'phone': '+251955000002', 'source': 'desk'},
        ],
        [
          'PATCH',
          'leads/902',
          {'interest': null, 'branch_id': null},
        ],
        [
          'PATCH',
          'leads/902',
          {'full_name': 'Yared M.', 'email': 'y@example.com', 'source': 'referral'},
        ],
        [
          'PATCH',
          'leads/902',
          {'next_follow_up_on': '2026-10-14'},
        ],
        [
          'PATCH',
          'leads/902',
          {'assigned_staff_id': null, 'next_follow_up_on': null},
        ],
        [
          'POST',
          'leads/902/notes',
          {'kind': 'visit', 'body': 'Came by', 'next_follow_up_on': '2026-10-14'},
        ],
        [
          'POST',
          'leads/902/notes',
          {'kind': 'note', 'body': 'Shy'},
        ],
        [
          'POST',
          'leads/902/trial',
          {'branch_id': 1, 'plan_id': 5},
        ],
        [
          'POST',
          'leads/902/lost',
          {'reason': 'Too far'},
        ],
        ['POST', 'leads/902/reopen', null],
      ],
    );
  });

  test('plans for free trials are for leads, and never on sale', () async {
    final adapter = StubAdapter((_) {
      Map<String, Object?> plan(int id, String name, {bool trial = false, int? branchId}) => {
        'id': id,
        'name': name,
        'price': {'amount_minor': trial ? 0 : 150000, 'currency': 'ETB', 'formatted': '…'},
        'duration': {'count': 1, 'unit': trial ? 'day' : 'month'},
        'visit_limit': null,
        'for_trials': trial,
        'available_at_all_branches': branchId == null,
        'branches': [
          if (branchId != null) {'id': branchId, 'name': 'Branch $branchId'},
        ],
      };
      return jsonResponse(200, {
        'data': [
          plan(2, 'Monthly'),
          plan(5, 'Trial day', trial: true),
          plan(6, 'Trial at Main', trial: true, branchId: 1),
          plan(7, 'Trial at Bole', trial: true, branchId: 2),
        ],
      });
    });
    final container = await desk(adapter: adapter);
    expect((await container.read(deskPlansProvider.future)).map((plan) => plan.name), ['Monthly']);
    expect((await container.read(trialPlansProvider.future)).map((plan) => plan.name), ['Trial day', 'Trial at Main']);
  });

  group('the fake', () {
    test('lists leads by what is asked, and only to those who work with them', () async {
      final leads = (await desk()).read(deskLeadsRepositoryProvider);
      expect(await idsOf(leads, LeadFilter.due), [901, 903]);
      expect(await idsOf(leads, LeadFilter.open), [901, 902, 903, 906]);
      expect(await idsOf(leads, LeadFilter.trial), [903]);
      expect(await idsOf(leads, LeadFilter.joined), [904]);
      expect(await idsOf(leads, LeadFilter.lost), [905]);
      expect(await idsOf(leads, LeadFilter.due, search: 'KALEB'), [905]);
      expect(await idsOf(leads, LeadFilter.due, search: '0955 00 00 02'), [902]);

      final reception = (await desk(
        phone: FakeFrontDesk.twoGymsPhone,
        role: 'receptionist',
      )).read(deskLeadsRepositoryProvider);
      expect(await idsOf(reception, LeadFilter.open), [901, 902, 903], reason: 'Lidya asked at Bole Branch');
      await expectLater(reception.lead(906), throwsA(isA<ForbiddenFailure>()));
      for (final phone in [FakeFrontDesk.trainerPhone, FakeFrontDesk.accountantPhone]) {
        final other = (await desk(phone: phone)).read(deskLeadsRepositoryProvider);
        await expectLater(idsOf(other, LeadFilter.open), throwsA(isA<ForbiddenFailure>()));
      }
    });

    test('adds a phone once: asking again is history, and reopens a lost lead', () async {
      final reception = (await desk(
        phone: FakeFrontDesk.twoGymsPhone,
        role: 'receptionist',
      )).read(deskLeadsRepositoryProvider);
      NewLead asking(String phone, {LocalDate? on}) => NewLead(
        name: 'Someone',
        phone: phone,
        source: LeadSource.desk,
        interest: 'Mornings',
        branchId: 1,
        followUpOn: on,
      );

      final added = await reception.add(asking('0922 33 44 55'));
      expect((added.status, added.addedBy), (LeadStatus.fresh, 'Demo Receptionist'));
      expect(added.history, isEmpty);

      final again = await reception.add(asking('0922 33 44 55', on: today));
      expect((again.id, again.nextFollowUpOn), (added.id, today));
      expect(again.history!.single.body, 'Asked again: At the desk. Mornings');

      final lost = await reception.add(asking('0955 00 00 05'));
      expect((lost.id, lost.status, lost.lostReason), (905, LeadStatus.fresh, null));
      expect(lost.history!.map((note) => note.kind), [LeadNoteKind.note, LeadNoteKind.reopened, LeadNoteKind.lost]);

      final elsewhere = await reception.add(asking('0955 00 00 06'));
      expect((elsewhere.id, elsewhere.history), (906, null), reason: 'its history stays at Bole Branch');

      await expectLater(
        reception.add(asking('0944 56 78 90')),
        refused('phone', 'Meron Bekele is already a member with a membership now.'),
      );
      await expectLater(
        reception.add(asking('0922 33 44 66', on: const LocalDate(2026, 10, 13))),
        refused('next_follow_up_on', "The follow-up day can't be before today."),
      );
    });

    test('follows a lead up: a call makes them contacted, and closed leads are left alone', () async {
      final leads = (await desk()).read(deskLeadsRepositoryProvider);
      expect((await leads.log(901, LeadNoteKind.note, 'Prefers calls')).status, LeadStatus.fresh);
      final called = await leads.log(
        901,
        LeadNoteKind.call,
        'Coming tomorrow',
        followUpOn: const LocalDate(2026, 10, 15),
      );
      expect((called.status, called.nextFollowUpOn), (LeadStatus.contacted, const LocalDate(2026, 10, 15)));
      expect((called.history!.first.body, called.history!.first.by), ('Coming tomorrow', 'Demo Owner'));

      final assigned = await leads.followUp(901, null, assignTo: (staffId: 2));
      expect((assigned.assignedTo?.name, assigned.nextFollowUpOn), ('Demo Receptionist', null));
      await expectLater(
        leads.followUp(906, null, assignTo: (staffId: 2)),
        refused('assigned_staff_id', "Choose a staff member who works with leads at the lead's branch."),
      );

      expect((await leads.lose(901, reason: 'Moved away')).lostReason, 'Moved away');
      await expectLater(
        leads.log(901, LeadNoteKind.call, 'Hi'),
        refused('lead', 'This lead has joined or is lost. Reopen it first.'),
      );
      expect((await leads.reopen(901)).status, LeadStatus.contacted, reason: 'they were spoken to');
      await expectLater(leads.reopen(901), refused('lead', 'Only a lost lead can be reopened.'));
    });

    test('a trial makes them a member once, and a plan makes them joined', () async {
      final container = await desk();
      final leads = container.read(deskLeadsRepositoryProvider);
      final plans = container.read(deskPlansRepositoryProvider);
      final trialDay = (await container.read(trialPlansProvider.future)).single;
      expect((await container.read(deskPlansProvider.future)).map((plan) => plan.name), isNot(contains('Trial day')));

      final onTrial = await leads.startTrial(902, trialDay.id);
      expect((onTrial.status, onTrial.history!.first.body), (LeadStatus.trial, 'Trial day at Main Branch.'));
      final member = (await container.read(memberSearchProvider('0955000002').future)).single;
      expect((member.id, member.planName, member.status), (onTrial.memberId, 'Trial day', 'active'));
      await expectLater(
        leads.startTrial(902, trialDay.id),
        refused('lead', 'This phone number already had a free trial.'),
      );
      await expectLater(
        leads.startTrial(901, 2),
        refused('plan_id', 'Choose a plan for trials. Owners mark one in Plans.'),
      );
      await expectLater(
        plans.sell(member.id, trialDay.id),
        refused('plan_id', 'This plan is for free trials. Start a trial from the lead instead, or sell another plan.'),
      );

      await plans.sell(member.id, 2);
      final joined = await leads.lead(902);
      expect(
        (joined.status, joined.nextFollowUpOn, joined.history!.first.body),
        (LeadStatus.joined, null, 'Bought Monthly.'),
      );
    });

    test('leads can be given to whoever works with them at their branch', () async {
      final leads = (await desk()).read(deskLeadsRepositoryProvider);
      Future<List<String>> names(int? branchId) async => [
        for (final staff in await leads.whoMayFollowUp(branchId)) staff.name,
      ];
      expect(await names(1), ['Demo Owner', 'Demo Receptionist', 'Liya Mekonnen']);
      expect(await names(2), ['Demo Owner']);
      expect(await names(null), ['Demo Owner', 'Demo Receptionist', 'Liya Mekonnen']);
    });

    test('Numbers counts leads for those who work with them', () async {
      Future<({int added, int trials, int joined, int? shareJoined})?> leadsOf(String phone, {int days = 1}) async =>
          (await (await desk(
            phone: phone,
          )).read(numbersRepositoryProvider).load(from: today.addDays(1 - days), to: today)).leads;
      expect(await leadsOf(FakeFrontDesk.staffPhone), (added: 1, trials: 0, joined: 0, shareJoined: 0));
      expect(await leadsOf(FakeFrontDesk.staffPhone, days: 30), (added: 6, trials: 1, joined: 1, shareJoined: 17));
      expect((await leadsOf(FakeFrontDesk.twoGymsPhone, days: 30))?.added, 5);
      expect(await leadsOf(FakeFrontDesk.trainerPhone), isNull);
    });
  });
}
