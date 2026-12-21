import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_driver.dart';

/// Group classes against the fake backend (the gym platform's ADR 0055):
/// `0930 30 30 30` is booked into Yoga tomorrow at 7:00, waits for a place
/// in tomorrow's full HIIT, can't book Pilates, and would book Boxing with a
/// class pass. Their plan is a visit pack: Yoga holds one of its visits.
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

  Finder inClass(String id, Finder finder) => find.descendant(of: find.byKey(Key('class-$id')), matching: finder);

  Future<void> openMembership(WidgetTester tester) async {
    await startApp(tester);
    await signInWith(tester, phone: '0930303030');
    await tester.tap(find.byTooltip('Membership'));
    await tester.pumpAndSettle();
  }

  Future<void> openTimetable(WidgetTester tester) async {
    await openMembership(tester);
    await tapInView(tester, find.text('See the timetable'));
    expect(find.byKey(const Key('timetable')), findsOneWidget);
  }

  testWidgets('the Membership tab shows the places to come, soonest first', (tester) async {
    await openMembership(tester);
    expect(find.text('7 visits left · 1 held for a booked class'), findsOneWidget);

    final classes = find.byKey(const Key('classes'));
    await bringIntoView(tester, classes);
    expect(find.descendant(of: classes, matching: find.text('Group classes')), findsOneWidget);
    expect(find.descendant(of: classes, matching: find.text("You're booked")), findsOneWidget);
    expect(find.descendant(of: classes, matching: find.text("You're on the waiting list")), findsOneWidget);
    // The class already attended is over, so it isn't listed.
    expect(find.descendant(of: classes, matching: find.text('Spinning')), findsNothing);
    expect(
      tester.getTopLeft(find.descendant(of: classes, matching: find.text('Yoga'))).dy,
      lessThan(tester.getTopLeft(find.descendant(of: classes, matching: find.text('HIIT'))).dy),
    );
  });

  testWidgets('the timetable says what the member can do about each class', (tester) async {
    await openTimetable(tester);
    await bringIntoView(tester, find.byKey(const Key('class-701')));
    expect(inClass('701', find.text("You're booked")), findsOneWidget);
    expect(inClass('701', find.text('5 places left')), findsOneWidget);
    expect(inClass('701', find.text('Give up your place')), findsOneWidget);
    expect(inClass('701', find.text('With Hana Girma · Bole · Studio 2')), findsOneWidget);

    await bringIntoView(tester, find.byKey(const Key('class-702')));
    expect(inClass('702', find.text('Full · 3 waiting')), findsOneWidget);
    expect(inClass('702', find.text("You're on the waiting list")), findsOneWidget);
    expect(inClass('702', find.text('Leave the waiting list')), findsOneWidget);

    await bringIntoView(tester, find.byKey(const Key('class-704')));
    expect(inClass('704', find.text('Full')), findsOneWidget);
    expect(inClass('704', find.text('Join the waiting list')), findsOneWidget);

    await bringIntoView(tester, find.byKey(const Key('class-705')));
    expect(
      inClass('705', find.text('No valid membership or class pass that day includes this class at this branch.')),
      findsOneWidget,
    );
    expect(inClass('705', find.text('Book a place')), findsNothing);

    await bringIntoView(tester, find.byKey(const Key('class-706')));
    expect(inClass('706', find.text('Uses your 5 classes pass')), findsOneWidget);
    expect(inClass('706', find.text('Book a place')), findsOneWidget);
  });

  testWidgets('booking a place holds a visit, and the place shows on the Membership tab', (tester) async {
    await openTimetable(tester);
    await tapInView(tester, inClass('703', find.text('Book a place')));
    expect(find.text('Your place is booked.'), findsOneWidget);
    expect(inClass('703', find.text("You're booked")), findsOneWidget);
    expect(inClass('703', find.text('6 places left')), findsOneWidget);

    await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
    await tester.pumpAndSettle();
    expect(find.text('6 visits left · 2 held for booked classes'), findsOneWidget);
    await bringIntoView(tester, find.byKey(const Key('classes')));
    expect(find.descendant(of: find.byKey(const Key('classes')), matching: find.text('Spinning')), findsOneWidget);
  });

  testWidgets('a full class puts the member on its waiting list', (tester) async {
    await openTimetable(tester);
    await tapInView(tester, inClass('704', find.text('Join the waiting list')));
    expect(find.text("You're on the waiting list. We'll let you know if a place frees up."), findsOneWidget);
    expect(inClass('704', find.text("You're on the waiting list")), findsOneWidget);
    expect(inClass('704', find.text('Full · 1 waiting')), findsOneWidget);
  });

  testWidgets('the member gives up a place after saying so', (tester) async {
    await openTimetable(tester);
    await tapInView(tester, inClass('701', find.text('Give up your place')));
    expect(find.text('Give up your place?'), findsOneWidget);
    await tester.tap(find.text('Keep it'));
    await tester.pumpAndSettle();
    expect(inClass('701', find.text("You're booked")), findsOneWidget);

    await tapInView(tester, inClass('701', find.text('Give up your place')));
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Give up your place')));
    await tester.pumpAndSettle();
    expect(find.text('Your place is given up.'), findsOneWidget);
    expect(inClass('701', find.text('Book a place')), findsOneWidget);
    expect(inClass('701', find.text('6 places left')), findsOneWidget);
  });

  testWidgets('the member leaves a waiting list', (tester) async {
    await openTimetable(tester);
    await tapInView(tester, inClass('702', find.text('Leave the waiting list')));
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Leave the waiting list')));
    await tester.pumpAndSettle();
    expect(find.text('You left the waiting list.'), findsOneWidget);
    expect(inClass('702', find.text('Full · 2 waiting')), findsOneWidget);
    expect(inClass('702', find.text('Join the waiting list')), findsOneWidget);
  });

  testWidgets('a gym without classes shows no classes section', (tester) async {
    await startApp(tester);
    await signInWith(tester, phone: '0920202020');
    await tester.tap(find.byTooltip('Membership'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('classes')), findsNothing);
  });
}
