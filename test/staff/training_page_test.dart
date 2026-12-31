import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/time/clock.dart';
import 'package:gym_mobile/staff/fake_front_desk.dart';
import 'package:gym_mobile/core/design/widgets/controls.dart';
import 'package:material_ui/material_ui.dart';

import '../support/desk_driver.dart';
import '../support/test_doubles.dart';

/// Personal training at the desk against its fake, on Wednesday 14 October
/// at 09:30. Meron has 10 sessions with Dawit: one of yesterday and one of
/// 08:00 today to mark, one booked for tomorrow at 16:00, and one asked for
/// in the app. Hana trains with Sara at 17:00.
void main() {
  Future<void> openMenu(WidgetTester tester, String item) async {
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(item));
    await tester.pumpAndSettle();
  }

  Future<void> openTraining(WidgetTester tester) => openMenu(tester, 'Personal training');

  /// Signs in as Dawit or the receptionist, at Main Branch.
  Future<void> openDeskAs(WidgetTester tester, String phone, {bool twoGyms = false}) async {
    await signInAtDesk(tester, phone: phone);
    if (twoGyms) {
      await tester.tap(find.text('Demo Gym'));
      await tester.pumpAndSettle();
    }
    if (find.text('Main Branch').evaluate().isNotEmpty) {
      await tester.tap(find.text('Main Branch').first);
      await tester.pumpAndSettle();
    }
  }

  Finder onSession(int id, Finder what) => find.descendant(of: find.byKey(Key('session-$id')), matching: what);

  Future<void> confirmChange(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('confirm-session-change')));
    await tester.pumpAndSettle();
  }

  /// Opens Meron's page from the desk's search.
  Future<void> openMember(WidgetTester tester, String search, String name) async {
    await tester.tap(find.text('Desk'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, search);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.tap(find.text(name).first);
    await tester.pumpAndSettle();
  }

  testWidgets('a session of today is marked done, after a warning that it is final', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openTraining(tester);
    await bringIntoView(tester, find.byKey(const Key('session-804')));
    expect(onSession(804, find.text('Meron Bekele')), findsOneWidget);
    expect(onSession(804, find.text('10 sessions · with Dawit Tesfaye')), findsOneWidget);
    expect(onSession(804, find.text('Legs and core')), findsOneWidget);

    await tester.tap(find.byKey(const Key('done-804')));
    await tester.pumpAndSettle();
    expect(find.text("Mark Meron Bekele's session done?"), findsOneWidget);
    expect(find.textContaining("can't be changed afterwards"), findsOneWidget);
    await tester.tap(find.text('Keep it'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('done-804')), findsOneWidget);

    await tester.tap(find.byKey(const Key('done-804')));
    await tester.pumpAndSettle();
    await confirmChange(tester);
    expect(find.text('Marked done.'), findsOneWidget);
    expect(onSession(804, find.text('Done')), findsOneWidget);
    expect(find.byKey(const Key('done-804')), findsNothing);
    expect(find.byKey(const Key('cancel-session-804')), findsNothing);

    // Hana's is this evening: nothing to mark yet.
    await bringIntoView(tester, find.byKey(const Key('session-807')));
    expect(find.byKey(const Key('done-807')), findsNothing);
    expect(find.byKey(const Key('cancel-session-807')), findsOneWidget);
  });

  testWidgets('the marks show by themselves when the session starts', (tester) async {
    var now = DateTime(2026, 10, 14, 16, 59);
    await startDesk(
      tester,
      backend: FakeFrontDesk(latency: Duration.zero, now: () => now),
      extraOverrides: [serverClockProvider.overrideWithValue(ServerClock(InMemoryPreferencesStore(), () => now))],
    );
    await openScanner(tester);
    await openTraining(tester);
    await bringIntoView(tester, find.byKey(const Key('session-807')));
    expect(find.byKey(const Key('done-807')), findsNothing);
    now = DateTime(2026, 10, 14, 17, 0, 1);
    await tester.pump(const Duration(seconds: 61));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('done-807')), findsOneWidget);
  });

  testWidgets('sessions asked for in the app are confirmed or declined, and yesterday\'s still marked', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openTraining(tester);
    expect(find.text('Asked for in the app'), findsOneWidget);
    expect(onSession(806, find.text('My back is still sore.')), findsOneWidget);
    expect(onSession(806, find.textContaining('Fri, Oct 16')), findsOneWidget);
    await tapInView(tester, find.byKey(const Key('confirm-806')));
    expect(find.text('Session confirmed. The member is told.'), findsOneWidget);
    expect(find.text('Asked for in the app'), findsNothing);

    await tapInView(tester, find.byKey(const Key('day-2026-10-16')));
    expect(isSelected(tester, 'day-2026-10-16'), isTrue);
    expect(onSession(806, find.text('Booked')), findsOneWidget);

    await bringIntoView(tester, find.byKey(const Key('session-803')));
    expect(find.text('Still to mark, from the last two weeks'), findsOneWidget);
    await tester.tap(find.byKey(const Key('no-show-803')));
    await tester.pumpAndSettle();
    expect(find.text('Mark Meron Bekele a no-show?'), findsOneWidget);
    await confirmChange(tester);
    expect(find.byKey(const Key('session-803')), findsNothing);
    expect(find.text('Still to mark, from the last two weeks'), findsNothing);
  });

  testWidgets('a trainer declines a session asked for, from their message', (tester) async {
    await startDesk(tester);
    await openDeskAs(tester, '0911 00 00 04');
    await tester.tap(find.byKey(const Key('messages')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Session asked for'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('message-open')));
    await tester.pumpAndSettle();

    // Meron's training, without its money for a trainer.
    expect(find.text('With Dawit Tesfaye · Active'), findsOneWidget);
    expect(find.text('Price'), findsNothing);
    expect(find.textContaining('ETB'), findsNothing);
    expect(find.byKey(const Key('pay-training')), findsNothing);
    expect(find.byKey(const Key('book-session')), findsOneWidget);

    await tapInView(tester, find.byKey(const Key('decline-806')));
    expect(find.text("The member is told Dawit Tesfaye can't take it, and asks for another time."), findsOneWidget);
    await confirmChange(tester);
    expect(onSession(806, find.text('Declined')), findsOneWidget);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
    await tester.pumpAndSettle();
    expect(find.text('5 / 10'), findsOneWidget, reason: 'given back');
    expect(find.byKey(const Key('cancel-training')), findsNothing);
  });

  testWidgets('a trainer sees only their own sessions and members', (tester) async {
    await startDesk(tester);
    await openDeskAs(tester, '0911 00 00 04');
    await openTraining(tester);
    await bringIntoView(tester, find.byKey(const Key('session-804')));
    expect(find.byKey(const Key('session-807')), findsNothing);
    await tester.drag(find.byType(Scrollable).last, const Offset(0, 3000));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Members' training"));
    await tester.pumpAndSettle();
    expect(find.text('Meron Bekele'), findsOneWidget);
    expect(find.text('Hana Girma'), findsNothing);
    expect(find.textContaining('ETB'), findsNothing);
  });

  testWidgets('an accountant sees sessions, but can do nothing about them', (tester) async {
    await startDesk(tester);
    await openDeskAs(tester, '0911 00 00 03');
    await openTraining(tester);
    await bringIntoView(tester, find.byKey(const Key('session-804')));
    for (final key in ['done-804', 'no-show-804', 'cancel-session-804', 'confirm-806']) {
      expect(find.byKey(Key(key)), findsNothing);
    }
    await tapInView(tester, find.byKey(const Key('session-804')));
    expect(find.byKey(const Key('book-session')), findsNothing);
    expect(find.text('Take payment'), findsOneWidget);
  });

  testWidgets('a session is booked at one of the trainer\'s free times', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openMember(tester, 'meron', 'Meron Bekele');
    await bringIntoView(tester, find.byKey(const Key('training-601')));
    expect(find.text('10 sessions · Active'), findsOneWidget);
    expect(find.textContaining('4 of 10 sessions left to book'), findsOneWidget);
    await tester.tap(find.byKey(const Key('training-601')));
    await tester.pumpAndSettle();
    expect(find.text('4 / 10'), findsOneWidget);
    expect(find.text('3,000 ETB'), findsOneWidget);

    await tapInView(tester, find.byKey(const Key('book-session')));
    expect(find.text('A session for Meron Bekele with Dawit Tesfaye'), findsOneWidget);
    expect(find.text('Choose a time'), findsOneWidget);
    expect(find.text('9:30 AM'), findsNothing, reason: 'it has passed');
    await tapInView(tester, find.text('Sun, Oct 18'));
    expect(find.text('Dawit Tesfaye has no free time that day. Try another day.'), findsOneWidget);
    await tapInView(tester, find.text('Thu, Oct 15'));
    await tapInView(tester, find.text('30 min'));
    expect(find.text('4:00 PM'), findsNothing, reason: 'Meron is there already');
    await tapInView(tester, find.text('5:30 PM'));
    await tester.enterText(find.byKey(const Key('session-note')), 'Shoulders');
    await tapInView(tester, find.text('Book Thu, Oct 15, 5:30 PM'));

    expect(find.text('Session booked for Thu, Oct 15, 5:30 PM. The member is told.'), findsOneWidget);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
    await tester.pumpAndSettle();
    expect(find.text('3 / 10'), findsOneWidget);
    await bringIntoView(tester, find.text('Shoulders'));
    expect(find.textContaining('30 min'), findsOneWidget);
  });

  testWidgets('any other day of the training is in the calendar', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openMember(tester, 'meron', 'Meron Bekele');
    await tapInView(tester, find.byKey(const Key('training-601')));
    await tapInView(tester, find.byKey(const Key('book-session')));
    await tapInView(tester, find.byKey(const Key('session-other-day')));
    await tester.tap(find.text('30'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Fri, Oct 30')).selected, isTrue);
    expect(find.text('7:00 AM'), findsOneWidget);
  });

  testWidgets('the owner sells training with a trainer, takes the payment, and cancels it', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openMember(tester, 'tig', 'Tigist Haile');
    await tapInView(tester, find.byKey(const Key('member-page-sell-training')));
    expect(find.text('Personal training for Tigist Haile'), findsOneWidget);
    expect(find.textContaining('5 sessions · use within 30 days'), findsOneWidget);
    expect(find.text('Pick a trainer'), findsOneWidget);
    expect(find.textContaining('An owner or manager sees the others too.'), findsNothing);
    await tapInView(tester, find.byKey(const Key('training-package-1')));
    await tapInView(tester, find.byKey(const Key('trainer-5')));
    await tapInView(tester, find.byKey(const Key('sell-promo-code')));
    await tester.enterText(find.byKey(const Key('sell-promo-code')), 'NOPE');
    await tester.pumpAndSettle();
    await tapInView(tester, find.byKey(const Key('confirm-sell-training')));
    expect(find.text("This promo code doesn't exist. Check how it is spelled."), findsOneWidget);
    await tester.enterText(find.byKey(const Key('sell-promo-code')), 'volt10');
    await tester.pumpAndSettle();
    await tapInView(tester, find.byKey(const Key('confirm-sell-training')));

    expect(find.textContaining('10 sessions (with Sara Alemu) sold to Tigist Haile'), findsOneWidget);
    expect(find.text('Up to 4,500 ETB is due'), findsOneWidget);
    await tapInView(tester, find.text('Record payment'));
    // The receipt goes away.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tapInView(tester, find.byKey(const Key('training-603')));
    expect(find.text('Promo code VOLT10'), findsOneWidget);
    expect(find.byKey(const Key('pay-training')), findsNothing, reason: 'it is paid');

    await tapInView(tester, find.byKey(const Key('cancel-training')));
    await tester.enterText(find.byKey(const Key('cancel-training-reason')), 'They moved away');
    await tester.tap(find.byKey(const Key('confirm-cancel-training')));
    await tester.pumpAndSettle();
    expect(find.text('Training cancelled.'), findsOneWidget);
    await bringIntoView(tester, find.text('With Sara Alemu · Cancelled'));
    expect(find.text('They moved away'), findsOneWidget);
    expect(find.byKey(const Key('book-session')), findsNothing);
  });

  testWidgets('a receptionist sells with the trainers the desk knows, and is told about the others', (tester) async {
    await startDesk(tester);
    await openDeskAs(tester, '0911 00 00 02', twoGyms: true);
    await openMember(tester, 'tig', 'Tigist Haile');
    await tapInView(tester, find.byKey(const Key('member-page-sell-training')));
    await bringIntoView(tester, find.byKey(const Key('trainer-4')));
    expect(find.byKey(const Key('trainer-5')), findsOneWidget);
    expect(find.textContaining('An owner or manager sees the others too.'), findsOneWidget);
    expect(find.byKey(const Key('sell-discount')), findsNothing);
  });

  testWidgets('the owner sets a trainer\'s hours', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openTraining(tester);
    await tapInView(tester, find.byKey(const Key('trainer-hours')));
    for (final day in ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday']) {
      await bringIntoView(tester, find.text(day));
      final row = find.ancestor(of: find.text(day), matching: find.byType(DetailRow));
      expect(find.descendant(of: row, matching: find.text('7:00 AM – 11:00 AM · Main Branch\n3:00 PM – 7:00 PM · Main Branch')), findsOneWidget);
    }
    await bringIntoView(tester, find.text('Sunday'));
    expect(find.text('Off'), findsOneWidget, reason: 'Sunday');
    await tester.drag(find.byType(ListView), const Offset(0, 3000));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('trainer-5')));
    await tester.pumpAndSettle();
    expect(find.text('Whenever the branch is open'), findsOneWidget);

    await tester.tap(find.byKey(const Key('set-hours')));
    await tester.pumpAndSettle();
    expect(find.text("Sara Alemu's hours"), findsOneWidget);
    await tester.tap(find.byKey(const Key('add-hours-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('8:00 AM'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('10:00 AM').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-hours-2')));
    await tester.pumpAndSettle();
    expect(find.text('6:00 PM'), findsOneWidget, reason: 'an hour after the others end');
    await tapInView(tester, find.byKey(const Key('remove-hours-1')));
    await tapInView(tester, find.byKey(const Key('save-hours')));
    expect(find.text('Hours saved for Sara Alemu.'), findsOneWidget);
    expect(find.textContaining('10:00 AM – 5:00 PM'), findsOneWidget);
    expect(find.text('Off'), findsNWidgets(6));
  });

  testWidgets('a trainer adds time off, told first how many sessions it cancels, and takes it back', (tester) async {
    // Where the gym plans shifts, they ask for it instead.
    final fake = FakeFrontDesk(latency: Duration.zero, now: () => testNow)..features = {'shifts': 'not_included'};
    await startDesk(tester, backend: fake);
    await openDeskAs(tester, '0911 00 00 04');
    await openTraining(tester);
    await tapInView(tester, find.byKey(const Key('trainer-hours')));
    expect(find.text('My hours'), findsOneWidget);
    expect(find.byKey(const Key('set-hours')), findsNothing);
    await bringIntoView(tester, find.text('Family visit'));

    await tapInView(tester, find.byKey(const Key('add-time-off')));
    expect(find.text('1 session on those days will be cancelled.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('time-off-to')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('16'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('2 sessions on those days will be cancelled.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('time-off-reason')), 'A course');
    await tapInView(tester, find.byKey(const Key('confirm-time-off')));
    expect(find.text('Time off added for Dawit Tesfaye. 2 sessions are cancelled.'), findsOneWidget);
    await bringIntoView(tester, find.text('A course'));

    await tapInView(tester, find.byKey(const Key('remove-time-off-72')));
    await tester.tap(find.byKey(const Key('confirm-remove-time-off')));
    await tester.pumpAndSettle();
    expect(find.text('A course'), findsNothing);
  });
}
