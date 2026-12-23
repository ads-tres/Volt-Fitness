import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_driver.dart';

/// Promo codes on training and class passes (the gym platform's ADR 0058),
/// and the codes the gym gave one member (ADR 0061), against the fake:
/// `0930 30 30 30` has ABEBE15, 15% off anything, and PASS200, 200 ETB off
/// a class pass. NEWYEAR covers plans only.
void main() {
  /// Scrolls [finder] to the middle of the screen, clear of the tab bar.
  Future<void> bringIntoView(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);
    }
    await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
    await tester.pumpAndSettle();
  }

  Future<void> tapInView(WidgetTester tester, Finder finder) async {
    await bringIntoView(tester, finder);
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> openMembership(WidgetTester tester, {String phone = '0930303030'}) async {
    await startApp(tester);
    await signInWith(tester, phone: phone);
    await tester.tap(find.byTooltip('Membership'));
    await tester.pumpAndSettle();
  }

  Future<void> typeCode(WidgetTester tester, String code) async {
    await tester.tap(find.text('Have a promo code?'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('promo-code')), code);
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
  }

  Future<void> payInFakeCheckout(WidgetTester tester) async {
    await tester.pumpAndSettle();
    expect(find.text('Pay with Chapa'), findsOneWidget);
    await tester.tap(find.text('Pay with telebirr'));
    await pumpFor(tester, const Duration(seconds: 7));
    await tester.pumpAndSettle();
  }

  testWidgets('the member\'s own codes show where they can be used, and apply with a tap', (tester) async {
    await startApp(tester);
    await signInWith(tester, phone: '0930303030');
    await tester.tap(find.byTooltip('Payments'));
    await tester.pumpAndSettle();

    // On plans: ABEBE15 only, as PASS200 is for class passes.
    final mine = find.byKey(const Key('my-promo-codes'));
    await bringIntoView(tester, mine);
    expect(find.descendant(of: mine, matching: find.text('Your codes')), findsOneWidget);
    expect(find.byKey(const Key('my-code-ABEBE15')), findsOneWidget);
    expect(find.byKey(const Key('my-code-PASS200')), findsNothing);
    expect(find.textContaining('ABEBE15 · 15% off · until'), findsOneWidget);

    await tester.tap(find.byKey(const Key('my-code-ABEBE15')));
    await tester.pumpAndSettle();
    expect(find.text('ABEBE15 applied'), findsOneWidget);
    expect(find.text('1,275.00 ETB', skipOffstage: false), findsOneWidget, reason: 'Monthly, 15% off');
  });

  testWidgets('a code takes money off training, and buying charges its price', (tester) async {
    await openMembership(tester);
    await tapInView(tester, find.text('Buy personal training'));
    expect(find.byKey(const Key('my-code-PASS200')), findsNothing);
    await tester.tap(find.byKey(const Key('my-code-ABEBE15')));
    await tester.pumpAndSettle();
    expect(find.text('3,825.00 ETB'), findsOneWidget, reason: '10 sessions, 15% off');
    expect(find.text('ABEBE15'), findsNWidgets(2), reason: 'both packages');

    await tapInView(tester, find.text('10 sessions'));
    await tester.tap(find.text('Hana Girma'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pay 3,825.00 ETB'));
    await tester.pumpAndSettle();
    expect(find.text('Pay with Chapa'), findsOneWidget);
    expect(find.textContaining('3,825.00 ETB'), findsWidgets);
  });

  testWidgets('a class pass bought with a code uses it up', (tester) async {
    await openMembership(tester);
    await tapInView(tester, find.text('Buy a class pass'));
    expect(find.byKey(const Key('my-code-ABEBE15')), findsOneWidget);
    await tester.tap(find.byKey(const Key('my-code-PASS200')));
    await tester.pumpAndSettle();
    expect(find.text('PASS200 applied'), findsOneWidget);
    expect(find.text('1,800.00 ETB'), findsOneWidget, reason: '10 classes, 200 ETB off');

    await tapInView(tester, find.text('10 classes'));
    await tester.tap(find.text('Bole'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pay 1,800.00 ETB'));
    await payInFakeCheckout(tester);
    expect(find.text('Payment received'), findsOneWidget);
    expect(find.text('1,800.00 ETB'), findsOneWidget);

    // Used once, it is gone, and no code is kept for the next purchase.
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Membership'));
    await tester.pumpAndSettle();
    await tapInView(tester, find.text('Buy a class pass'));
    expect(find.byKey(const Key('my-code-PASS200')), findsNothing);
    expect(find.byKey(const Key('my-code-ABEBE15')), findsOneWidget);
    expect(find.text('PASS200 applied'), findsNothing);
    expect(find.text('2,000.00 ETB'), findsOneWidget);
  });

  testWidgets('a code that covers plans only leaves class passes at their price', (tester) async {
    await openMembership(tester);
    await tapInView(tester, find.text('Buy a class pass'));
    await typeCode(tester, 'NEWYEAR');
    expect(find.text('NEWYEAR applied'), findsOneWidget);
    expect(find.text('2,000.00 ETB'), findsOneWidget);
    expect(find.text('NEWYEAR'), findsNothing, reason: 'no pass is discounted');
  });

  testWidgets('another member\'s code is refused in the API words', (tester) async {
    await startApp(tester);
    await signInWith(tester, phone: '0912345678');
    await tester.tap(find.byTooltip('Membership'));
    await tester.pumpAndSettle();
    await tapInView(tester, find.text('Buy personal training'));
    expect(find.byKey(const Key('my-promo-codes')), findsNothing);
    await typeCode(tester, 'ABEBE15');
    expect(find.text('This promo code is for another member.'), findsOneWidget);
    expect(find.text('ABEBE15 applied'), findsNothing);
  });
}
