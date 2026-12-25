import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/errors/failure.dart';
import 'package:gym_mobile/core/network/api_client.dart';
import 'package:gym_mobile/core/time/local_date.dart';
import 'package:gym_mobile/staff/core/desk_session.dart';
import 'package:gym_mobile/staff/fake_front_desk.dart';
import 'package:gym_mobile/staff/features/desk/data/new_member_repository.dart';
import 'package:gym_mobile/staff/features/leads/data/desk_leads_repository.dart';
import 'package:gym_mobile/staff/features/leads/domain/desk_lead.dart';
import 'package:gym_mobile/staff/features/member/data/member_profile_repository.dart';
import 'package:gym_mobile/staff/features/memberships/data/desk_memberships_repository.dart';
import 'package:gym_mobile/staff/features/payments/data/desk_payments_repository.dart';
import 'package:gym_mobile/staff/features/plans/data/desk_plans_repository.dart';
import 'package:gym_mobile/staff/features/referrals/data/desk_referrals_repository.dart';

import '../support/test_doubles.dart';

/// Who sent someone, as the staff API takes and answers it (the gym
/// platform's ADR 0076), and the rules the desk's fake keeps.
void main() {
  Future<ProviderContainer> desk({StubAdapter? adapter, FakeFrontDesk? fake}) async {
    final container = ProviderContainer.test(
      overrides: await testOverrides(
        fakeBackend: adapter == null,
        fakeAdapter: fake ?? FakeFrontDesk(latency: Duration.zero, now: () => testNow),
      ),
    );
    if (adapter != null) container.read(dioProvider).httpClientAdapter = adapter;
    final session = container.read(deskSessionProvider.notifier);
    await session.signIn(
      token: adapter == null ? 'fake-desk-token:${FakeFrontDesk.staffPhone}' : '9|desk',
      name: 'Demo',
      gyms: [const DeskGym(slug: 'demo-gym', name: 'Demo Gym', role: 'owner', worksAtAllBranches: true)],
    );
    await session.selectBranch(const DeskBranch(id: 1, name: 'Main Branch'));
    return container;
  }

  Matcher refused(String field, String message) =>
      throwsA(isA<ValidationFailure>().having((failure) => failure.fieldErrors[field]?.first, field, message));

  NewLead leadFrom(WhoSentThem? sentBy, {String phone = '0955 000 077'}) =>
      NewLead(name: 'Bethel Alemu', phone: phone, source: LeadSource.referral, sentBy: sentBy);

  NewMember memberFrom(WhoSentThem? sentBy, {String phone = '0955 000 077'}) =>
      NewMember(fullName: 'Bethel Alemu', phone: phone, sentBy: sentBy);

  test('an invite code is six of the letters and digits the API uses, however it is typed', () {
    expect(SentByCode.from(' mrn 7k2 ')?.code, 'MRN7K2');
    expect(SentByCode.from('MRN7K'), isNull, reason: 'five');
    expect(SentByCode.from('MRN7K0'), isNull, reason: 'a zero is never in a code');
    expect(SentByCode.from('0911 23'), isNull, reason: 'a phone number');
    expect(SentByCode.from('Meron Bekele'), isNull);
  });

  test('a lead, a new member and a member already registered name who sent them, by member or by code', () async {
    final adapter = StubAdapter(
      (request) => switch (request.path) {
        '/organizations/demo-gym/leads' => jsonResponse(201, {
          'data': {
            'id': 910,
            'full_name': 'Bethel Alemu',
            'phone': '+251955000077',
            'source': 'referral',
            'status': 'new',
            'referred_by': {'id': 4, 'name': 'Meron Bekele'},
            'added_at': '2026-10-14T06:30:00+00:00',
            'history': <Object>[],
          },
        }),
        _ => jsonResponse(200, {
          'data': {
            'id': 15,
            'full_name': 'Bethel Alemu',
            'phone': '+251955000077',
            'referral_code': 'BTH4K8',
            'referred_by': {'id': 4, 'name': 'Meron Bekele', 'recorded_at': '2026-10-14T06:30:00+00:00'},
            'friends': {'sent': 2, 'joined': 1, 'rewarded': 1},
          },
        }),
      },
    );
    final container = await desk(adapter: adapter);
    final lead = await container.read(deskLeadsRepositoryProvider).add(leadFrom(const SentByMember(4, 'Meron Bekele')));
    await container.read(newMemberRepositoryProvider).add(memberFrom(const SentByCode('MRN7K2')));
    final member = await container
        .read(deskReferralsRepositoryProvider)
        .record(15, const SentByMember(4, 'Meron Bekele'));

    expect(lead.referredBy?.name, 'Meron Bekele');
    final [addLead, addMember, record] = adapter.requests;
    expect(addLead.data, containsPair('referred_by_member_id', 4));
    expect(addMember.data, containsPair('referral_code', 'MRN7K2'));
    expect(addMember.data, isNot(contains('referred_by_member_id')));
    expect('${record.method} ${record.path}', 'PATCH /organizations/demo-gym/members/15');
    expect(record.data, {'referred_by_member_id': 4});
    expect(member.inviteCode, 'BTH4K8');
    expect(member.sentBy, (id: 4, name: 'Meron Bekele', on: const LocalDate(2026, 10, 14)));
    expect(member.friends, (sent: 2, joined: 1, rewarded: 1));
  });

  test('editing a member leaves who sent them out', () async {
    final adapter = StubAdapter((request) => jsonResponse(200, {'data': <String, Object?>{}}));
    final container = await desk(adapter: adapter);
    await container
        .read(newMemberRepositoryProvider)
        .update(15, memberFrom(const SentByCode('MRN7K2')), homeBranchId: 1);
    expect(adapter.requests.single.data, isNot(contains('referral_code')));
  });

  test('settings say whether it is on; an API without it counts as off', () async {
    Future<bool> onWith(Map<String, Object?> settings) async {
      final container = await desk(adapter: StubAdapter((request) => jsonResponse(200, {'data': settings})));
      return container.read(deskReferralsRepositoryProvider).isOn();
    }

    expect(
      await onWith({
        'refer_a_friend': {'on': true, 'reward': '300', 'welcome': null},
      }),
      isTrue,
    );
    expect(
      await onWith({
        'refer_a_friend': {'on': false, 'reward': null, 'welcome': null},
      }),
      isFalse,
    );
    expect(await onWith({'message_language': 'en'}), isFalse);
  });

  test('a real plan is one bought: not a trial, a free one or one cancelled', () {
    bool isReal({String status = 'expired', int price = 150000, bool forTrials = false}) => deskMembershipFromJson({
      'id': 1,
      'plan': {'id': 2, 'name': 'Monthly', 'for_trials': forTrials},
      'status': status,
      'starts_on': '2026-09-01',
      'ends_on': '2026-09-30',
      'price': {'amount_minor': price, 'currency': 'ETB', 'formatted': '…'},
      'freezes': <Object>[],
    }, any: true)!.isRealPlan;

    expect(isReal(), isTrue);
    expect(isReal(status: 'cancelled'), isFalse);
    expect(isReal(price: 0), isFalse);
    expect(isReal(forTrials: true), isFalse);
  });

  group('in the demo', () {
    test('it refuses an unknown code, themselves and someone who had a plan', () async {
      final container = await desk();
      final leads = container.read(deskLeadsRepositoryProvider);
      final members = container.read(newMemberRepositoryProvider);
      const unknown = 'No member has this invite code.';
      await expectLater(leads.add(leadFrom(const SentByCode('ZZZZ99'))), refused('referral_code', unknown));
      await expectLater(members.add(memberFrom(const SentByCode('ZZZZ99'))), refused('referral_code', unknown));

      final referrals = container.read(deskReferralsRepositoryProvider);
      await expectLater(
        referrals.record(5, const SentByMember(5, 'Rahel Assefa')),
        refused('referred_by_member_id', "Someone can't be sent by themselves."),
      );
      // Tigist's plan ended, but they were here before.
      const notNew = 'Only someone new can be sent by a member: this phone number already had a plan here.';
      await expectLater(referrals.record(2, const SentByCode('MRN7K2')), refused('referral_code', notNew));
      await expectLater(
        leads.add(leadFrom(const SentByMember(4, 'Meron Bekele'), phone: '0922 345 678')),
        refused('referred_by_member_id', notNew),
      );
    });

    test('the first member recorded stays, and a lead passes theirs on', () async {
      final container = await desk();
      final referrals = container.read(deskReferralsRepositoryProvider);
      await expectLater(
        referrals.record(5, const SentByMember(1, 'Abebe Kebede')),
        refused('referred_by_member_id', 'Meron Bekele already sent them.'),
      );
      expect((await referrals.record(5, const SentByCode('MRN7K2'))).sentBy?.id, 4, reason: 'the same one is fine');

      final leads = container.read(deskLeadsRepositoryProvider);
      final members = container.read(newMemberRepositoryProvider);
      await leads.add(leadFrom(const SentByCode('ABK4T9')));
      await expectLater(
        members.add(memberFrom(const SentByMember(4, 'Meron Bekele'))),
        refused('referred_by_member_id', 'Abebe Kebede already sent them.'),
      );
      final added = await members.add(memberFrom(null));
      final profiles = container.read(memberProfileRepositoryProvider);
      expect((await profiles.member(added.id)).sentBy?.name, 'Abebe Kebede');
      expect((await profiles.member(1)).friends, (sent: 1, joined: 0, rewarded: 0), reason: 'one phone, once');
    });

    test("a friend's first plan counts them as joined, and earns a code once it is paid in full", () async {
      final container = await desk();
      final profiles = container.read(memberProfileRepositoryProvider);
      expect((await profiles.member(4)).friends, (sent: 1, joined: 0, rewarded: 0), reason: "Rahel's trial isn't one");

      final sold = await container.read(deskPlansRepositoryProvider).sell(5, 2);
      expect((await profiles.member(4)).friends, (sent: 1, joined: 1, rewarded: 0));
      await container
          .read(deskPaymentsRepositoryProvider)
          .record(DueKind.membership, sold.id, amount: sold.balanceDue, method: DeskPaymentMethod.cash);
      expect((await profiles.member(4)).friends, (sent: 1, joined: 1, rewarded: 1));
    });
  });
}
