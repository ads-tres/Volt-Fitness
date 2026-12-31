import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/design/widgets/controls.dart';
import 'package:gym_mobile/staff/fake_front_desk.dart';
import 'package:material_ui/material_ui.dart';

import '../support/desk_driver.dart';
import '../support/test_doubles.dart';

/// Changing a member's plan at the desk against its fake, on 14 October.
/// Hana paid 1,500 ETB for Monthly, with 919 of it not used. Meron paid
/// 4,000 for 3 months, with 2,109 not used.
void main() {
  Future<void> openMember(WidgetTester tester, String name) async {
    await tester.tap(find.text('Desk'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, name.split(' ').first);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.tap(find.text(name).first);
    await tester.pumpAndSettle();
  }

  Future<void> openChange(WidgetTester tester, String name, int membershipId) async {
    await openMember(tester, name);
    await tapInView(tester, find.byKey(const Key('member-page-membership')));
    await tapInView(tester, find.byKey(Key('change-plan-$membershipId')));
  }

  Finder inQuote(String text) =>
      find.descendant(of: find.byKey(const Key('plan-change-quote')), matching: find.text(text));

  bool mayChange(WidgetTester tester) =>
      tester.widget<PrimaryButton>(find.byKey(const Key('save-plan-change'))).onPressed != null;

  testWidgets('a receptionist changes a plan knowing what it comes to, and takes the rest', (tester) async {
    await startDesk(tester);
    await signInAtDesk(tester, phone: '0911 00 00 02');
    await tester.tap(find.text('Demo Gym'));
    await tester.pumpAndSettle();
    await openChange(tester, 'Hana Girma', 103);
    expect(find.text("Change Hana Girma's plan"), findsOneWidget);
    expect(find.textContaining('From Monthly, until Nov 4, 2026.'), findsOneWidget);
    expect(find.byKey(const Key('change-to-2')), findsNothing, reason: 'they are on it');
    expect(find.byKey(const Key('change-to-5')), findsNothing, reason: 'trials are for leads');
    expect(find.byKey(const Key('sell-discount')), findsNothing);
    expect(mayChange(tester), isFalse, reason: 'no plan is chosen');

    await tapInView(tester, find.byKey(const Key('change-to-3')));
    expect(inQuote('Monthly not used'), findsOneWidget);
    expect(inQuote('19 of 31 days'), findsOneWidget);
    expect(inQuote('Oct 14, 2026 – Jan 13, 2027'), findsOneWidget);
    expect(inQuote('− 919 ETB'), findsOneWidget);
    expect(inQuote('3,081 ETB'), findsOneWidget);
    expect(inQuote('To give back'), findsNothing);

    // The sum follows the price.
    await tester.enterText(find.byKey(const Key('sell-promo-code')), 'volt10');
    await tester.pump();
    expect(find.byKey(const Key('plan-change-quote')), findsNothing);
    expect(mayChange(tester), isFalse);
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();
    expect(inQuote('2,681 ETB'), findsOneWidget);

    await tapInView(tester, find.byKey(const Key('save-plan-change')));
    expect(find.text('Changed to 3 months, until Jan 13, 2027.'), findsOneWidget);
    expect(find.text('Up to 2,681 ETB is due'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await bringIntoView(tester, find.text('Changed to 3 months'));
    expect(find.textContaining('Not used: 919 ETB'), findsOneWidget);
    expect(onRowOf('3 months', find.text('Active')), findsOneWidget);
    expect(find.textContaining('Changed from Monthly'), findsOneWidget);
  });

  testWidgets('a wrong promo code shows on its field, and can\'t be used', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openChange(tester, 'Hana Girma', 103);
    await tapInView(tester, find.byKey(const Key('change-to-3')));
    await tester.enterText(find.byKey(const Key('sell-promo-code')), 'NOPE');
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();
    expect(find.text("This promo code doesn't exist. Check how it is spelled."), findsOneWidget);
    expect(mayChange(tester), isFalse);
  });

  testWidgets('money to give back waits for an owner, who gives it now or later', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openChange(tester, 'Meron Bekele', 104);
    await tapInView(tester, find.byKey(const Key('change-to-2')));
    expect(inQuote('To give back'), findsOneWidget);
    expect(inQuote('609 ETB'), findsOneWidget);
    expect(inQuote('Not in the new plan, so these places are cancelled:'), findsOneWidget);
    expect(find.textContaining('· Spinning, Sat, Oct 17'), findsOneWidget);
    await tapInView(tester, find.byKey(const Key('save-plan-change')));

    expect(find.text('Give Meron Bekele money back'), findsOneWidget);
    // Not now.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.textContaining('Changed to Monthly, until Nov 13, 2026.'), findsOneWidget);

    await tapInView(tester, find.byKey(const Key('give-back-104')));
    await tester.enterText(find.byKey(const Key('give-back-amount')), '700');
    await tester.pumpAndSettle();
    await tapInView(tester, find.byKey(const Key('save-give-back')));
    expect(find.text('Only 609.00 ETB is left to refund on this membership.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('give-back-amount')), '609');
    await tester.pumpAndSettle();
    await tapInView(tester, find.byKey(const Key('save-give-back')));
    expect(find.textContaining('609 ETB given back · receipt 102'), findsOneWidget);
    expect(find.byKey(const Key('give-back-104')), findsNothing);
  });

  testWidgets('a receptionist is told a change needs an owner', (tester) async {
    await startDesk(tester);
    await signInAtDesk(tester, phone: '0911 00 00 02');
    await tester.tap(find.text('Demo Gym'));
    await tester.pumpAndSettle();
    await openChange(tester, 'Meron Bekele', 104);
    await tapInView(tester, find.byKey(const Key('change-to-2')));
    expect(
      inQuote('An owner or manager has to make this change, because it leaves money to give back.'),
      findsOneWidget,
    );
    expect(mayChange(tester), isFalse);
  });

  testWidgets('a slow answer for a plan tapped before doesn\'t replace the newer one', (tester) async {
    final fake = _SlowFor(FakeFrontDesk(latency: Duration.zero, now: () => testNow), planId: 3);
    await startDesk(tester, backend: fake);
    await openScanner(tester);
    await openChange(tester, 'Hana Girma', 103);
    await tester.tap(find.byKey(const Key('change-to-3')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('change-to-4')));
    await tester.pumpAndSettle();
    expect(inQuote('10 visits'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(fake.answeredLate, isTrue);
    expect(inQuote('10 visits'), findsOneWidget);
    expect(inQuote('3 months'), findsNothing);
  });

  testWidgets('demo plans run today, whenever that is', (tester) async {
    await startDesk(
      tester,
      backend: FakeFrontDesk(latency: Duration.zero, now: () => DateTime(2027, 5, 3, 9, 30)),
    );
    await openScanner(tester);
    await openMember(tester, 'Hana Girma');
    expect(textOf(tester, 'member-status'), 'Active');
    expect(find.textContaining('Monthly · until'), findsOneWidget);
  });
}

/// Answers what changing to one plan comes to 3 seconds late.
final class _SlowFor implements HttpClientAdapter {
  _SlowFor(this._fake, {required this.planId});

  final FakeFrontDesk _fake;
  final int planId;
  var answeredLate = false;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.path.endsWith('/plan-change') && options.queryParameters['plan_id'] == planId) {
      await Future<void>.delayed(const Duration(seconds: 3));
      answeredLate = true;
    }
    return _fake.fetch(options, requestStream, cancelFuture);
  }

  @override
  void close({bool force = false}) => _fake.close(force: force);
}
