import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_driver.dart';

/// Personal training against the fake backend (the gym platform's ADR 0052
/// to 0054): `0920 20 20 20` trains with Dawit, 5 sessions left to book, one
/// booked in two days and one asked for, and owes 2,000 ETB on it.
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

  Future<void> openTraining(WidgetTester tester) async {
    await startApp(tester);
    await signInWith(tester, phone: '0920202020');
    await tester.tap(find.byTooltip('Membership'));
    await tester.pumpAndSettle();
    await tapInView(tester, find.descendant(of: find.byKey(const Key('training')), matching: find.text('10 sessions')));
  }

  Future<void> payInFakeCheckout(WidgetTester tester) async {
    await tester.pumpAndSettle();
    expect(find.text('Pay with Chapa'), findsOneWidget);
    await tester.tap(find.text('Pay with telebirr'));
    await pumpFor(tester, const Duration(seconds: 7));
    await tester.pumpAndSettle();
  }

  testWidgets('the Membership tab shows the training, current first', (tester) async {
    await startApp(tester);
    await signInWith(tester, phone: '0920202020');
    await tester.tap(find.byTooltip('Membership'));
    await tester.pumpAndSettle();

    final training = find.byKey(const Key('training'));
    await bringIntoView(tester, training);
    expect(find.descendant(of: training, matching: find.text('Personal training')), findsOneWidget);
    expect(find.descendant(of: training, matching: find.text('5 of 10 sessions left to book')), findsOneWidget);
    expect(find.descendant(of: training, matching: find.text('2,000.00 ETB still owed')), findsOneWidget);
    expect(find.descendant(of: training, matching: find.text('Ended')), findsOneWidget);
    expect(find.descendant(of: training, matching: find.text('Buy personal training')), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('10 sessions')).dy,
      lessThan(tester.getTopLeft(find.text('5 sessions')).dy),
    );
  });

  testWidgets('a training lists its sessions, coming first', (tester) async {
    await openTraining(tester);
    expect(find.text('With Dawit Tesfaye'), findsOneWidget);
    expect(find.text('3 used · 2 booked'), findsOneWidget);
    expect(find.text('Booked'), findsOneWidget);
    expect(find.text('Waiting for the trainer'), findsOneWidget);
    expect(find.text('Declined'), findsOneWidget);
    expect(find.text('Done'), findsNWidgets(3));
    // The booked session, in two days, comes before the one asked for.
    expect(
      tester.getTopLeft(find.text('Booked')).dy,
      lessThan(tester.getTopLeft(find.text('Waiting for the trainer')).dy),
    );
  });

  testWidgets('the member asks Dawit for a session at one of his free times', (tester) async {
    await openTraining(tester);
    await tapInView(tester, find.text('Ask for a session'));
    expect(find.text('Ask Dawit Tesfaye for a session'), findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Choose a time')).onPressed, isNull);

    // From tomorrow, the first day with a free time (none on Sundays).
    final days = find.descendant(of: find.byKey(const Key('session-days')), matching: find.byType(ChoiceChip));
    for (var day = 1; find.byKey(const Key('free-times')).evaluate().isEmpty; day++) {
      await tester.ensureVisible(days.at(day));
      await tester.tap(days.at(day));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.descendant(of: find.byKey(const Key('free-times')), matching: find.byType(ChoiceChip)).first);
    await tester.pumpAndSettle();
    await tapInView(tester, find.textContaining(RegExp(r'^Ask for (?!a session)')));

    expect(find.text('Asked. Dawit Tesfaye will confirm or decline it.'), findsOneWidget);
    expect(find.text('4 of 10 sessions left to book'), findsOneWidget);
    expect(find.text('Waiting for the trainer'), findsNWidgets(2));
  });

  testWidgets('a booked session is cancelled and its session is free again', (tester) async {
    await openTraining(tester);
    final booked = find.ancestor(of: find.text('Booked'), matching: find.byType(Row)).first;
    await tapInView(tester, find.descendant(of: booked, matching: find.text('Cancel')));
    expect(find.text('Cancel this session?'), findsOneWidget);
    await tester.tap(find.text('Cancel session'));
    await tester.pumpAndSettle();

    expect(find.text('Session cancelled.'), findsOneWidget);
    expect(find.text('Booked'), findsNothing);
    expect(find.text('6 of 10 sessions left to book'), findsOneWidget);
  });

  testWidgets('what is owed on the training is paid, and its receipt names it', (tester) async {
    await openTraining(tester);
    expect(find.text('2,000.00 ETB'), findsOneWidget);
    await tapInView(tester, find.text('Pay now'));
    await payInFakeCheckout(tester);

    expect(find.text('Payment received'), findsOneWidget);
    // Paying for training says nothing of the plan's dates.
    expect(find.text('Thank you. Your receipt is ready.'), findsOneWidget);
    await tester.tap(find.text('View receipt'));
    await tester.pumpAndSettle();
    expect(find.text('10 sessions'), findsWidgets);

    await tester.tap(find.byTooltip('Membership'));
    await tester.pumpAndSettle();
    expect(find.text('2,000.00 ETB still owed'), findsNothing);
  });

  testWidgets('a member buys training with the trainer they choose', (tester) async {
    await startApp(tester);
    await signInWith(tester, phone: '0912345678');
    await tester.tap(find.byTooltip('Membership'));
    await tester.pumpAndSettle();
    await tapInView(tester, find.text('Buy personal training'));

    expect(find.text('5 sessions'), findsOneWidget);
    expect(find.text('450.00 ETB a session'), findsOneWidget);
    await tapInView(tester, find.text('10 sessions'));

    // Bole has two trainers: none is chosen for the member.
    expect(find.descendant(of: find.byKey(const Key('trainers')), matching: find.text('Dawit Tesfaye')), findsOneWidget);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Pay 4,500.00 ETB')).onPressed, isNull);
    await tester.tap(find.text('Hana Girma'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pay 4,500.00 ETB'));
    await payInFakeCheckout(tester);
    expect(find.text('Payment received'), findsOneWidget);

    // Done opens the training bought, ready to ask for a session.
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('With Hana Girma'), findsOneWidget);
    expect(find.text('10 of 10 sessions left to book'), findsOneWidget);
    expect(find.text('Ask for a session'), findsOneWidget);
  });

  testWidgets('a session booked notification opens the training', (tester) async {
    await startApp(tester);
    await signInWith(tester, phone: '0920202020');
    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Session booked'));
    await tester.pumpAndSettle();
    expect(find.text('With Dawit Tesfaye'), findsOneWidget);
  });
}
