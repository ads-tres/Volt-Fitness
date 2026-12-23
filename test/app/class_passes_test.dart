import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_mobile/app/app.dart';
import 'package:gym_mobile/app/router.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_driver.dart';

/// Class passes against the fake backend (the gym platform's ADR 0057):
/// `0930 30 30 30` has a 5 classes pass for Boxing and Spinning, 3 classes
/// left and 600 ETB still owed, sold at the desk, and a used-up drop-in.
/// Bole Iron Gym sells a drop-in, 5 classes and 10 classes.
void main() {
  /// Scrolls [finder] to the middle of the screen, clear of the tab bar.
  Future<void> bringIntoView(WidgetTester tester, Finder finder) async {
    // A list builds only what is near the screen: scroll until it is built.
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

  Finder inPass(String id, Finder finder) => find.descendant(of: find.byKey(Key('class-pass-$id')), matching: finder);

  GoRouter router(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(VoltApp))).read(routerProvider);

  Future<void> openMembership(WidgetTester tester) async {
    await startApp(tester);
    await signInWith(tester, phone: '0930303030');
    await tester.tap(find.byTooltip('Membership'));
    await tester.pumpAndSettle();
  }

  Future<void> payInFakeCheckout(WidgetTester tester) async {
    await tester.pumpAndSettle();
    expect(find.text('Pay with Chapa'), findsOneWidget);
    await tester.tap(find.text('Pay with telebirr'));
    await pumpFor(tester, const Duration(seconds: 7));
    await tester.pumpAndSettle();
  }

  testWidgets('the Membership tab shows the pass in use, and what is still owed on it', (tester) async {
    await openMembership(tester);
    await bringIntoView(tester, find.byKey(const Key('class-pass-51')));
    expect(inPass('51', find.text('5 classes')), findsOneWidget);
    expect(inPass('51', find.text('Active')), findsOneWidget);
    expect(inPass('51', find.textContaining('Only Boxing, Spinning · Bole')), findsOneWidget);
    expect(inPass('51', find.text('3 of 5 classes left to book')), findsOneWidget);
    expect(inPass('51', find.text('600.00 ETB still owed')), findsOneWidget);
    expect(inPass('51', find.text('Pay now')), findsOneWidget);
    // The drop-in is used up and paid: history, not shown.
    expect(find.byKey(const Key('class-pass-48')), findsNothing);
  });

  testWidgets('booking with the pass holds one of its classes', (tester) async {
    await openMembership(tester);
    await tapInView(tester, find.text('See the timetable'));
    await tapInView(tester, find.descendant(of: find.byKey(const Key('class-706')), matching: find.text('Book a place')));
    expect(find.text('Your place is booked.'), findsOneWidget);

    await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    await bringIntoView(tester, find.byKey(const Key('class-pass-51')));
    expect(inPass('51', find.text('2 of 5 classes left to book · 1 booked')), findsOneWidget);
  });

  testWidgets('the member pays what is owed on a pass sold at the desk', (tester) async {
    await openMembership(tester);
    await tapInView(tester, inPass('51', find.text('Pay now')));
    await payInFakeCheckout(tester);
    expect(find.text('Payment received'), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('timetable')), findsOneWidget);
    router(tester).go(AppRoutes.membership);
    await tester.pumpAndSettle();
    await bringIntoView(tester, find.byKey(const Key('class-pass-51')));
    expect(inPass('51', find.text('600.00 ETB still owed')), findsNothing);
    expect(inPass('51', find.text('Pay now')), findsNothing);
  });

  testWidgets('a member buys a class pass at the branch they choose', (tester) async {
    await openMembership(tester);
    await tapInView(tester, find.text('Buy a class pass'));

    expect(find.text('Drop-in'), findsOneWidget);
    expect(find.text('200.00 ETB a class'), findsOneWidget);
    await tapInView(tester, find.text('10 classes'));

    // Sold at two branches: none is chosen for the member.
    expect(find.descendant(of: find.byKey(const Key('pass-branches')), matching: find.text('Megenagna')), findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Pay 2,000.00 ETB')).onPressed, isNull);
    await tester.tap(find.text('Megenagna'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pay 2,000.00 ETB'));
    await payInFakeCheckout(tester);
    expect(find.text('Payment received'), findsOneWidget);

    // Done opens the timetable, to book with it.
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('timetable')), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);

    router(tester).go(AppRoutes.membership);
    await tester.pumpAndSettle();
    await bringIntoView(tester, find.byKey(const Key('class-pass-72')));
    expect(inPass('72', find.text('10 of 10 classes left to book')), findsOneWidget);
    expect(inPass('72', find.textContaining('Every class · Megenagna')), findsOneWidget);
  });

  testWidgets('a pass running low opens it again, ready to buy', (tester) async {
    await openMembership(tester);
    router(tester).go(AppRoutes.buyClassPassAgain('62'));
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsOneWidget);
    // Sold at Bole only, so the branch is chosen already.
    expect(find.byKey(const Key('pass-branches')), findsNothing);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Pay 1,200.00 ETB')).onPressed, isNotNull);
  });

  testWidgets('a class the plan does not include offers a class pass', (tester) async {
    await openMembership(tester);
    await tapInView(tester, find.text('See the timetable'));
    final pilates = find.byKey(const Key('class-705'));
    await bringIntoView(tester, pilates);
    await tester.tap(find.descendant(of: pilates, matching: find.text('Buy a class pass')));
    await tester.pumpAndSettle();
    expect(find.text('Class passes'), findsOneWidget);
  });
}
