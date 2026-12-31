import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/staff/fake_front_desk.dart';
import 'package:material_ui/material_ui.dart';

import '../support/desk_driver.dart';
import '../support/test_doubles.dart';

/// Cancelling late for a member, and no-shows, at a gym with fees (the gym
/// platform's ADR 0087): 50 ETB to cancel a class less than 2 hours before
/// and 100 to miss it, 150 and 250 for a session, less than 12 hours before.
/// Spinning is at 18:00 with Meron; Hana trains with Sara at 17:00.
void main() {
  /// 16:30, an hour and a half before Spinning.
  final late = testNow.add(const Duration(hours: 7));

  Future<void> choose(WidgetTester tester, String item) async {
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(item));
    await tester.pumpAndSettle();
  }

  Future<void> openClass(WidgetTester tester, FakeFrontDesk fake, String name) async {
    await startDesk(tester, backend: fake);
    await openScanner(tester);
    await choose(tester, 'Group classes');
    await tapInView(tester, find.text(name));
  }

  Finder key(String name) => find.byKey(Key(name));
  final charge = key('charge-fee');

  Future<void> giveUp(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Give up the place'));
    await tester.pumpAndSettle();
  }

  testWidgets('a place given up late is charged, on an invoice raised by itself', (tester) async {
    final fake = FakeFrontDesk(latency: Duration.zero, now: () => late);
    await openClass(tester, fake, 'Spinning');
    await giveUp(tester);
    expect(find.text('Charge the late cancel fee: 50.00 ETB'), findsOneWidget);
    expect(tester.widget<SwitchListTile>(charge).value, isTrue);
    await tester.tap(key('confirm-give-up'));
    await tester.pumpAndSettle();
    expect(find.text("Meron Bekele's place is given up. They get an invoice for 50.00 ETB."), findsOneWidget);
    expect(fake.feesLeftOff, isEmpty);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await choose(tester, 'Invoices');
    await tester.tap(key('invoices-all'));
    await tester.pumpAndSettle();
    await tapInView(tester, find.textContaining('Meron Bekele').first);
    expect(find.text('Late cancel: Spinning'), findsOneWidget);
    expect(find.text('Oct 14, 2026 · by itself'), findsOneWidget);
  });

  testWidgets('the desk can leave the fee off', (tester) async {
    final fake = FakeFrontDesk(latency: Duration.zero, now: () => late);
    await openClass(tester, fake, 'Spinning');
    await giveUp(tester);
    await tester.tap(charge);
    await tester.pumpAndSettle();
    await tester.tap(key('confirm-give-up'));
    await tester.pumpAndSettle();
    expect(find.text("Meron Bekele's place is given up. The fee of 50.00 ETB is left off."), findsOneWidget);
    expect(fake.feesLeftOff, ['Spinning: 5000']);
  });

  testWidgets('it asks about the fee when it got too late with the page open', (tester) async {
    var now = testNow;
    final fake = FakeFrontDesk(latency: Duration.zero, now: () => now);
    await openClass(tester, fake, 'Spinning');
    await giveUp(tester);
    expect(charge, findsNothing, reason: 'free for hours yet');
    await tester.tap(find.text('Keep it'));
    await tester.pumpAndSettle();

    now = late;
    await giveUp(tester);
    expect(charge, findsOneWidget);
    await tester.tap(find.text('Keep it'));
    await tester.pumpAndSettle();
    expect(find.text('Meron Bekele'), findsOneWidget);
  });

  testWidgets('a started class says what a no-show costs, where there is a fee', (tester) async {
    final fake = FakeFrontDesk(latency: Duration.zero, now: () => testNow);
    await openClass(tester, fake, 'Yoga');
    await bringIntoView(tester, key('no-show-fee'));
    expect(
      find.text(
        'Members marked as not coming are charged up to 100.00 ETB about an hour later, unless you mark that they came.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a gym that stopped using invoices has no fees', (tester) async {
    final fake = FakeFrontDesk(latency: Duration.zero, now: () => late)..fewerFeatures = true;
    await openClass(tester, fake, 'Yoga');
    await bringIntoView(tester, find.textContaining('Abebe'));
    expect(key('no-show-fee'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tapInView(tester, find.text('Spinning'));
    await giveUp(tester);
    expect(charge, findsNothing);
  });

  testWidgets('a session cancelled late is charged or not, and a no-show says it may be', (tester) async {
    final fake = FakeFrontDesk(latency: Duration.zero, now: () => testNow);
    await startDesk(tester, backend: fake);
    await openScanner(tester);
    await choose(tester, 'Personal training');
    await tapInView(tester, key('no-show-804'));
    expect(find.textContaining('They may also be charged a fee for not coming, about an hour later.'), findsOneWidget);
    await tester.tap(find.text('Keep it'));
    await tester.pumpAndSettle();

    await tapInView(tester, key('cancel-session-807'));
    expect(find.text('Charge the late cancel fee: 150.00 ETB'), findsOneWidget);
    await tester.tap(charge);
    await tester.pumpAndSettle();
    await tester.tap(key('confirm-session-change'));
    await tester.pumpAndSettle();
    expect(find.text('Session cancelled. The fee of 150.00 ETB is left off.'), findsOneWidget);
    expect(fake.feesLeftOff, ['Training with Sara Alemu: 15000']);
  });
}
