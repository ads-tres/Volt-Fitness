import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/network/fake_backend.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_driver.dart';
import '../support/test_doubles.dart';

/// Fees for cancelling late and not coming (the gym platform's ADR 0087).
/// `0990 90 90 90` is booked into Yoga within the hour and Yoga tomorrow at
/// 7:00, and trains with Dawit in 5 hours and in 2 days. A class costs 50
/// ETB to cancel late and 100 to miss; a session 150 and 250.
void main() {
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

  Finder inClass(String id, Finder finder) => find.descendant(of: find.byKey(Key('class-$id')), matching: finder);
  Finder inDialog(String text) => find.descendant(of: find.byType(AlertDialog), matching: find.text(text));

  String text(WidgetTester tester, Finder finder) => tester.widget<Text>(finder).data!;
  String classTerms(WidgetTester tester, String id) => text(tester, inClass(id, find.byKey(const Key('cancel-terms'))));

  Future<void> openMembership(WidgetTester tester, FakeBackend backend) async {
    await startApp(tester, backend: backend);
    await signInWith(tester, phone: '0990909090');
    await tester.tap(find.byTooltip('Membership'));
    await tester.pumpAndSettle();
  }

  Future<void> openTimetable(WidgetTester tester, FakeBackend backend) async {
    await openMembership(tester, backend);
    await tapInView(tester, find.text('See the timetable'));
  }

  Future<void> openTraining(WidgetTester tester, FakeBackend backend) async {
    await openMembership(tester, backend);
    await tapInView(tester, find.text('10 sessions'));
  }

  FakeBackend fake() => FakeBackend(latency: Duration.zero, now: () => testNow);

  const cancelNow =
      'It is too late to cancel free. Cancelling now costs 50.00 ETB, on an invoice due in 7 days.';

  testWidgets('every class says until when it is free to cancel, and what it costs later', (tester) async {
    await openTimetable(tester, fake());
    await bringIntoView(tester, find.byKey(const Key('class-708')));
    expect(classTerms(tester, '708'), 'Cancelling now costs 50.00 ETB. Not coming costs 100.00 ETB.');
    await bringIntoView(tester, find.byKey(const Key('class-709')));
    expect(classTerms(tester, '709'), 'Once booked, cancelling costs 50.00 ETB. Not coming costs 100.00 ETB.');
    expect(inClass('709', find.text('Book a place')), findsOneWidget);
    for (final id in ['701', '702', '703']) {
      await bringIntoView(tester, find.byKey(Key('class-$id')));
      expect(classTerms(tester, id), startsWith('Free to cancel until '), reason: id);
      expect(classTerms(tester, id), endsWith('After that it costs 50.00 ETB. Not coming costs 100.00 ETB.'));
    }
    // One they can't book has nothing to cancel.
    await bringIntoView(tester, find.byKey(const Key('class-705')));
    expect(inClass('705', find.byKey(const Key('cancel-terms'))), findsNothing);
  });

  testWidgets('a place is given up late for the fee, which is an invoice to pay', (tester) async {
    await openTimetable(tester, fake());
    await tapInView(tester, inClass('708', find.text('Give up your place')));
    expect(inDialog(cancelNow), findsOneWidget);
    await tester.tap(find.text('Keep it'));
    await tester.pumpAndSettle();
    expect(inClass('708', find.text("You're booked")), findsOneWidget);

    await tapInView(tester, inClass('708', find.text('Give up your place')));
    await tester.tap(find.text('Cancel for 50.00 ETB'));
    await tester.pumpAndSettle();
    expect(find.text('Cancelled. The invoice for 50.00 ETB is in Payments.'), findsOneWidget);
    expect(inClass('708', find.text('Book a place')), findsOneWidget);

    await tester.tap(find.byTooltip('Payments'));
    await tester.pumpAndSettle();
    await bringIntoView(tester, find.textContaining('Late cancel: Yoga'));
    expect(find.textContaining("Didn't come: Spinning"), findsOneWidget);
  });

  testWidgets('one with time left is given up free, as before', (tester) async {
    await openTimetable(tester, fake());
    await tapInView(tester, inClass('701', find.text('Give up your place')));
    expect(find.byKey(const Key('cancel-fee')), findsNothing);
    await tester.tap(inDialog('Give up your place'));
    await tester.pumpAndSettle();
    expect(find.text('Your place is given up.'), findsOneWidget);
  });

  testWidgets('a fee that changed while they looked is asked about again', (tester) async {
    final backend = fake();
    await openTimetable(tester, backend);
    await tapInView(tester, inClass('708', find.text('Give up your place')));
    backend.lateFees['class_late_cancel'] = 3000;
    await tester.tap(find.text('Cancel for 50.00 ETB'));
    await tester.pumpAndSettle();
    // Nothing is cancelled or charged for an amount they didn't see.
    expect(inDialog(cancelNow.replaceFirst('50.00', '30.00')), findsOneWidget);
    expect(find.textContaining('Cancelled.'), findsNothing);
    await tester.tap(find.text('Cancel for 30.00 ETB'));
    await tester.pumpAndSettle();
    expect(find.text('Cancelled. The invoice for 30.00 ETB is in Payments.'), findsOneWidget);
  });

  testWidgets('one that got too late while they looked is asked about with the fee', (tester) async {
    var now = testNow;
    await openTimetable(tester, FakeBackend(latency: Duration.zero, now: () => now));
    await tapInView(tester, inClass('701', find.text('Give up your place')));
    expect(find.byKey(const Key('cancel-fee')), findsNothing);
    // 6:00 at the gym, an hour before the class.
    now = DateTime.utc(2026, 10, 15, 3);
    await tester.tap(inDialog('Give up your place'));
    await tester.pumpAndSettle();
    expect(inDialog(cancelNow), findsOneWidget);
    await tester.tap(find.text('Keep it'));
    await tester.pumpAndSettle();
    // The day has changed, so the class is at the top now.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
    await tester.pumpAndSettle();
    await bringIntoView(tester, find.byKey(const Key('class-701')));
    expect(inClass('701', find.text("You're booked")), findsOneWidget);
    expect(classTerms(tester, '701'), startsWith('Cancelling now costs 50.00 ETB.'));
  });

  testWidgets('without a fee, too late means calling the gym', (tester) async {
    final backend = fake();
    backend.lateFees.updateAll((_, _) => 0);
    await openTimetable(tester, backend);
    await bringIntoView(tester, find.byKey(const Key('class-708')));
    expect(classTerms(tester, '708'), "It is too late to cancel in the app. Call the gym if you can't come.");
    expect(inClass('708', find.text('Give up your place')), findsNothing);
    await bringIntoView(tester, find.byKey(const Key('class-709')));
    expect(classTerms(tester, '709'), "Once booked, it can't be cancelled in the app.");
  });

  testWidgets('a training session is cancelled late for its fee too', (tester) async {
    await openTraining(tester, fake());
    final soon = find.byKey(const Key('cancel-terms-921'));
    await bringIntoView(tester, soon);
    expect(text(tester, soon), 'Cancelling now costs 150.00 ETB. Not coming costs 250.00 ETB.');
    final later = text(tester, find.byKey(const Key('cancel-terms-922')));
    expect(later, startsWith('Free to cancel until '));
    expect(later, endsWith('After that it costs 150.00 ETB. Not coming costs 250.00 ETB.'));
    expect(find.byKey(const Key('cancel-terms-920')), findsNothing, reason: 'it is done');

    await tapInView(tester, find.text('Cancel').first);
    await tester.tap(find.text('Cancel for 150.00 ETB'));
    await tester.pumpAndSettle();
    expect(find.text('Cancelled. The invoice for 150.00 ETB is in Payments.'), findsOneWidget);
    expect(find.byKey(const Key('cancel-terms-921')), findsNothing);
  });

  testWidgets('a session\'s fee that changed is asked about again', (tester) async {
    final backend = fake();
    await openTraining(tester, backend);
    await tapInView(tester, find.text('Cancel').first);
    backend.lateFees['session_late_cancel'] = 20000;
    await tester.tap(find.text('Cancel for 150.00 ETB'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel for 200.00 ETB'));
    await tester.pumpAndSettle();
    expect(find.text('Cancelled. The invoice for 200.00 ETB is in Payments.'), findsOneWidget);
  });

  testWidgets('the fees show before a session is asked for', (tester) async {
    await openTraining(tester, fake());
    await tapInView(tester, find.text('Ask for a session'));
    expect(
      text(tester, find.byKey(const Key('session-fees'))),
      'Cancelling late costs 150.00 ETB. Not coming costs 250.00 ETB.',
    );
  });
}
