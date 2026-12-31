import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/staff/fake_front_desk.dart';
import 'package:material_ui/material_ui.dart';

import '../support/desk_driver.dart';
import '../support/test_doubles.dart';

/// The desk at a gym without all of the platform (ADR 0081 and 0082), which
/// the fake is with [FakeFrontDesk.fewerFeatures]: no shop, online payments
/// or insights; training, progress, invoices and leads to finish; shifts.
void main() {
  FakeFrontDesk fewer() => FakeFrontDesk(latency: Duration.zero, now: () => testNow)..fewerFeatures = true;

  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String item) async {
    await openMenu(tester);
    await tester.tap(find.text(item));
    await tester.pumpAndSettle();
  }

  Future<void> searchMeron(WidgetTester tester) async {
    await tester.tap(find.text('Desk'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'meron');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
  }

  Finder key(String name) => find.byKey(Key(name));

  testWidgets('the menu lists what the gym has, and the demo switch changes it', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openMenu(tester);
    for (final item in ['Group classes', 'Personal training', 'Shop', 'Leads', 'Invoices']) {
      expect(find.text(item), findsOneWidget, reason: item);
    }

    await tester.ensureVisible(find.text('Fewer features (demo)'));
    await tester.tap(find.text('Fewer features (demo)'));
    await tester.pumpAndSettle();
    await openMenu(tester);
    expect(find.text('Shop'), findsNothing);
    for (final item in ['Group classes', 'Personal training', 'Leads', 'Invoices']) {
      expect(find.text(item), findsOneWidget, reason: '$item has something to finish');
    }
  });

  testWidgets('a member\'s page shows what is there, without starting anything new in it', (tester) async {
    await startDesk(tester, backend: fewer());
    await openScanner(tester);
    await searchMeron(tester);
    await tester.tap(find.text('Meron Bekele').first);
    await tester.pumpAndSettle();

    expect(key('member-page-sell'), findsOneWidget);
    expect(key('member-page-sell-pass'), findsOneWidget, reason: 'classes are still included');
    for (final gone in ['member-page-sell-training', 'member-page-sell-products', 'member-page-invoice']) {
      expect(key(gone), findsNothing, reason: gone);
    }

    await tapInView(tester, key('member-progress'));
    expect(find.text('Record measurements'), findsNothing);
    expect(find.text('Set a goal'), findsNothing);
    await bringIntoView(tester, find.text('Goals'));
    expect(find.text('Goals'), findsOneWidget);
  });

  testWidgets('money is still taken, with no pay link to text', (tester) async {
    await startDesk(tester, backend: fewer());
    await openScanner(tester);
    await searchMeron(tester);
    await tester.tap(key('take-payment-4'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('INV-9').first);
    await tester.pumpAndSettle();

    expect(find.text('Record payment'), findsOneWidget);
    expect(find.text('Text a pay link instead'), findsNothing);
  });

  testWidgets('leads are followed up but not added', (tester) async {
    await startDesk(tester, backend: fewer());
    await openScanner(tester);
    await choose(tester, 'Leads');
    expect(find.text('Rahel Assefa'), findsWidgets);
    expect(key('add-lead'), findsNothing);
  });

  testWidgets('a trainer is told to ask for time off where the gym plans shifts', (tester) async {
    await startDesk(tester, backend: fewer());
    await signInAtDesk(tester, phone: '0911 00 00 04');
    if (find.text('Main Branch').evaluate().isNotEmpty) {
      await tester.tap(find.text('Main Branch').first);
      await tester.pumpAndSettle();
    }
    await choose(tester, 'Personal training');
    await tester.tap(key('trainer-hours'));
    await tester.pumpAndSettle();

    await bringIntoView(tester, key('time-off-ask'));
    expect(key('add-time-off'), findsNothing);
    expect(find.byIcon(Icons.close_rounded), findsNothing);
  });

  testWidgets('an owner still adds a trainer\'s time off there', (tester) async {
    await startDesk(tester, backend: fewer());
    await openScanner(tester);
    await choose(tester, 'Personal training');
    await tester.tap(key('trainer-hours'));
    await tester.pumpAndSettle();
    await bringIntoView(tester, key('add-time-off'));
    expect(key('time-off-ask'), findsNothing);
  });

  testWidgets('a receptionist at a gym without offers types no promo code', (tester) async {
    final fake = FakeFrontDesk(latency: Duration.zero, now: () => testNow)..features = {'offers': 'not_included'};
    await startDesk(tester, backend: fake);
    await signInAtDesk(tester, phone: '0911 00 00 02');
    await tester.tap(find.text('Demo Gym'));
    await tester.pumpAndSettle();
    await searchMeron(tester);
    await tester.tap(key('sell-plan-4'));
    await tester.pumpAndSettle();

    expect(find.text('Monthly'), findsWidgets);
    expect(key('sell-promo-code'), findsNothing);
  });

  testWidgets('something the gym lost since goes from the screen once the API refuses it', (tester) async {
    final fake = FakeFrontDesk(latency: Duration.zero, now: () => testNow);
    await startDesk(tester, backend: fake);
    await openScanner(tester);
    fake.features = {'shop': 'not_included'};

    await choose(tester, 'Shop');
    expect(find.textContaining("platform plan doesn't include this: shop"), findsWidgets, reason: "the API's words");
    await tester.pageBack();
    await tester.pumpAndSettle();
    await openMenu(tester);
    expect(find.text('Shop'), findsNothing);
  });

  testWidgets('a gym full by its plan says so when a member is added', (tester) async {
    final fake = FakeFrontDesk(latency: Duration.zero, now: () => testNow)..mostMembers = 4;
    await startDesk(tester, backend: fake);
    await openScanner(tester);
    await tester.tap(find.text('Desk'));
    await tester.pumpAndSettle();
    await tester.tap(key('add-member'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('new-member-name')), 'Sara Alemu');
    await tester.enterText(find.byKey(const Key('new-member-phone')), '0912 34 56 78');
    // A focused field scrolls itself back into view; let go of it first.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tapInView(tester, find.widgetWithText(FilledButton, 'Add member'));
    expect(find.textContaining('allows 4 members with a running membership'), findsOneWidget);
  });

  testWidgets('Numbers says how long a member counts as inside, and leaves insights and the shop out', (tester) async {
    final fake = fewer()..insideMinutes = 120;
    await startDesk(tester, backend: fake);
    await openScanner(tester);
    await choose(tester, 'Numbers');
    expect(find.text('let in during the last 120 minutes'), findsOneWidget);
    expect(key('month-by-month'), findsNothing);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(find.text('let in a short while ago'), findsOneWidget, reason: 'each branch may have its own');
    expect(key('see-shop'), findsNothing);
  });

  testWidgets('messages about what the gym does not have are not offered', (tester) async {
    await startDesk(tester, backend: fewer());
    await openScanner(tester);
    await choose(tester, 'Notifications');
    expect(key('online_payments.push'), findsNothing);
    await bringIntoView(tester, key('classes.push'));
  });
}
