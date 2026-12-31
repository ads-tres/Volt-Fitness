import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/staff/fake_front_desk.dart';
import 'package:intl/intl.dart';
import 'package:gym_mobile/staff/features/shifts/presentation/shift_tile.dart';
import 'package:material_ui/material_ui.dart';

import '../support/desk_driver.dart';
import '../support/test_doubles.dart';

/// The fake front desk on a bad line: asking for time off is done, but its
/// answer never comes.
final class LostAnswer implements HttpClientAdapter {
  final _fake = FakeFrontDesk(latency: Duration.zero, now: () => testNow);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final answer = await _fake.fetch(options, requestStream, cancelFuture);
    if (options.method == 'POST' && options.path.endsWith('/leave-requests')) {
      throw DioException.connectionError(requestOptions: options, reason: 'Lost on the way');
    }
    return answer;
  }

  @override
  void close({bool force = false}) => _fake.close(force: force);
}

/// Asking for time off, days of leave and swapping shifts at the desk (the
/// gym platform's ADR 0085). It is Wednesday 14 October at the fake, where
/// Dawit asks for the 16th and 17th off.
void main() {
  const receptionist = '0911 00 00 02', trainer = '0911 00 00 04', liya = '0911 00 00 06', owner = '0911 00 00 01';
  Finder key(String name) => find.byKey(Key(name));
  Finder within(String name, Finder finder) => find.descendant(of: key(name), matching: finder);
  String at(int hour) => DateFormat.jm('en').format(DateTime(2026, 10, 14, hour));
  FakeFrontDesk demo() => FakeFrontDesk(latency: Duration.zero, now: () => testNow);

  Future<void> signInAs(WidgetTester tester, String phone) async {
    await signInAtDesk(tester, phone: phone);
    for (final choice in ['Demo Gym', 'Main Branch']) {
      if (key('messages').evaluate().isEmpty && find.text(choice).evaluate().isNotEmpty) {
        await tester.tap(find.text(choice).first);
        await tester.pumpAndSettle();
      }
    }
    expect(key('messages'), findsOneWidget);
  }

  Future<void> openDeskAs(WidgetTester tester, String phone, {HttpClientAdapter? backend}) async {
    await startDesk(tester, backend: backend);
    await signInAs(tester, phone);
  }

  Future<void> choose(WidgetTester tester, String item) async {
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await bringIntoView(tester, find.text(item));
    await tester.pumpAndSettle();
    await tester.tap(find.text(item));
    await tester.pumpAndSettle();
  }

  /// Back to the scanner, then in as someone else at the same gym.
  Future<void> switchTo(WidgetTester tester, String phone) async {
    while (find.byTooltip('Back').evaluate().isNotEmpty) {
      await tester.tap(find.byTooltip('Back').last);
      await tester.pumpAndSettle();
    }
    // What was just said covers the end of the menu for a moment.
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await choose(tester, 'Sign out');
    await signInAs(tester, phone);
  }

  Future<void> openMessage(WidgetTester tester, String title) async {
    await tester.tap(key('messages'));
    await tester.pumpAndSettle();
    await tapInView(tester, find.text(title));
    await tester.tap(key('message-open'));
    await tester.pumpAndSettle();
  }

  Future<void> confirm(WidgetTester tester, String name) async {
    await tester.tap(key('confirm-$name'));
    await tester.pumpAndSettle();
  }

  /// The shift of a day in a list of them.
  Finder shiftOn(String day) => find.byWidgetPredicate((widget) => widget is DayMark && widget.day.toIso() == day);

  bool isReady(WidgetTester tester, String name) =>
      tester
          .widget<FilledButton>(find.descendant(of: key('save-$name'), matching: find.byType(FilledButton)))
          .onPressed !=
      null;

  testWidgets('a receptionist asks for time off, sees what it takes, and takes it back', (tester) async {
    await openDeskAs(tester, receptionist);
    await choose(tester, 'My shifts');
    await bringIntoView(tester, key('my-leave-left'));
    expect(within('my-leave-left', find.text('11 of 16 days, until Dec 31, 2026')), findsOneWidget);
    await tapInView(tester, key('ask-time-off'));
    expect(isReady(tester, 'ask-time-off'), isFalse, reason: 'not without saying what for');
    await tester.tap(find.widgetWithText(ChoiceChip, 'Annual leave'));
    await tester.pumpAndSettle();
    await tapInView(tester, key('ask-time-off-to'));
    await tester.tap(find.text('15'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tapInView(tester, key('save-ask-time-off'));

    expect(find.text('Asked. You are told when it is answered.'), findsOneWidget);
    expect(find.text('Oct 14, 2026 – Oct 15, 2026'), findsOneWidget);
    expect(find.text('It takes 2 working days. Shifts: 16 h.'), findsOneWidget);
    expect(find.text('9 annual days left after it until Dec 31, 2026.'), findsOneWidget);
    expect(find.textContaining('off then'), findsNothing, reason: 'only who answers sees who else is off');
    expect(key('approve-time-off'), findsNothing);

    await tapInView(tester, key('withdraw-time-off'));
    await confirm(tester, 'withdraw');
    expect(textOf(tester, 'time-off-status'), 'Taken back');
    expect(key('withdraw-time-off'), findsNothing);
    expect(find.text('What it means'), findsNothing);
  });

  testWidgets('days asked for twice are refused in the API\'s words', (tester) async {
    await openDeskAs(tester, trainer);
    await choose(tester, 'Time off');
    expect(find.text('Oct 16, 2026 – Oct 17, 2026'), findsOneWidget);
    expect(key('tab-swaps'), findsNothing, reason: 'trainers keep their own hours');
    await tester.tap(key('ask-time-off'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Sick leave'));
    await tapInView(tester, key('ask-time-off-from'));
    await tester.tap(find.text('17'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tapInView(tester, key('save-ask-time-off'));
    expect(find.text('You asked for time off on some of these days already. Take that back first.'), findsOneWidget);
  });

  testWidgets('asked although the answer was lost, the request is in the list', (tester) async {
    await openDeskAs(tester, receptionist, backend: LostAnswer());
    await choose(tester, 'Time off and swaps');
    expect(find.text('Waiting for an answer'), findsNothing);
    await tester.tap(key('ask-time-off'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Other'));
    await tapInView(tester, key('save-ask-time-off'));
    expect(key('save-ask-time-off'), findsOneWidget, reason: 'it says there is no internet');
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(within('time-off-request-5', find.textContaining('Waiting for an answer')), findsOneWidget);
  });

  testWidgets('the owner opens a request from the message and approves it', (tester) async {
    await openDeskAs(tester, owner);
    await openMessage(tester, 'Time off asked for');
    expect(find.text('Dawit Tesfaye'), findsOneWidget);
    expect(find.text("My sister's wedding"), findsOneWidget);
    for (final line in [
      'It takes 2 working days. Shifts: 12 h.',
      '1 annual day more than there is until Dec 31, 2026.',
      '1 training session on those days is cancelled, and the member told.',
      '2 classes on those days need another trainer.',
      'Also off then: Liya Mekonnen.',
    ]) {
      expect(find.text(line), findsOneWidget, reason: line);
    }
    await tapInView(tester, key('approve-time-off'));
    await confirm(tester, 'approve');
    expect(find.text('Approved. They are told.'), findsOneWidget);
    expect(textOf(tester, 'time-off-status'), 'Approved');
    expect(find.text('Demo Owner'), findsOneWidget);
    expect(key('approve-time-off'), findsNothing);
  });

  testWidgets('a refusal says why, and the person reads it', (tester) async {
    await openDeskAs(tester, owner, backend: demo());
    await choose(tester, 'Time off and swaps');
    expect(key('ask-time-off'), findsNothing, reason: 'owners add their own');
    await tester.tap(key('time-off-request-4'));
    await tester.pumpAndSettle();
    await tapInView(tester, key('refuse-time-off'));
    await tester.enterText(key('refuse-note'), 'Liya is off too');
    await confirm(tester, 'refuse');
    expect(textOf(tester, 'time-off-status'), 'Refused');

    await switchTo(tester, trainer);
    await choose(tester, 'Time off');
    await tester.tap(key('time-off-request-4'));
    await tester.pumpAndSettle();
    expect(find.text('Liya is off too'), findsOneWidget);
  });

  testWidgets('a trainer asks for time off from their hours', (tester) async {
    await openDeskAs(tester, trainer);
    await choose(tester, 'Personal training');
    await tapInView(tester, key('trainer-hours'));
    await bringIntoView(tester, key('open-requests'));
    expect(find.text('This gym plans shifts, so an owner or manager approves your time off.'), findsOneWidget);
    await tapInView(tester, key('ask-time-off'));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Unpaid leave'));
    await tester.pumpAndSettle();
    await tapInView(tester, key('save-ask-time-off'));
    expect(find.text('Unpaid leave'), findsOneWidget);
    expect(find.textContaining('annual day'), findsNothing, reason: 'only annual leave comes out of the days');
  });

  testWidgets('a shift is exchanged: asked, agreed to, approved, and on the rota', (tester) async {
    await openDeskAs(tester, receptionist, backend: demo());
    await choose(tester, 'My shifts');
    // Tomorrow's.
    const mine = 'swap-2002870';
    await tapInView(tester, key(mine));
    expect(find.textContaining('Thu, Oct 15 · ${at(8)} – ${at(16)} · Main Branch. It stays yours'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Exchange it for one of theirs'));
    await tester.pumpAndSettle();
    expect(isReady(tester, 'swap'), isFalse, reason: 'for which of theirs?');
    await tapInView(tester, find.text('Wed, Oct 14 · ${at(16)} – ${at(22)} · Main Branch'));
    await tester.enterText(key('swap-note'), 'I have an exam');
    await tapInView(tester, key('save-swap'));
    expect(find.text('Asked. You are told when it is answered.'), findsOneWidget);
    expect(key(mine), findsNothing);
    await bringIntoView(tester, key('open-swap-5'));
    expect(within('open-swap-5', find.text('Swap waits for Liya Mekonnen')), findsOneWidget);

    await switchTo(tester, liya);
    await choose(tester, 'Time off and swaps');
    await tester.tap(key('tab-swaps'));
    await tester.pumpAndSettle();
    expect(within('shift-swap-5', find.text('I have an exam')), findsOneWidget);
    await tapInView(tester, key('accept-swap-5'));
    await confirm(tester, 'accept');
    expect(find.text('Agreed. It waits for approval now.'), findsOneWidget);
    expect(key('accept-swap-5'), findsNothing);
    expect(key('decline-swap-5'), findsOneWidget, reason: 'until it is approved');

    await switchTo(tester, owner);
    await choose(tester, 'Time off and swaps');
    await tester.tap(key('tab-swaps'));
    await tester.pumpAndSettle();
    await tapInView(tester, key('approve-swap-5'));
    expect(
      find.text('Liya Mekonnen works Thu, Oct 15 · ${at(8)} – ${at(16)} · Main Branch instead of Demo Receptionist.'),
      findsOneWidget,
    );
    expect(
      find.text('Demo Receptionist works Wed, Oct 14 · ${at(16)} – ${at(22)} · Main Branch instead of Liya Mekonnen.'),
      findsOneWidget,
    );
    await confirm(tester, 'approve');

    await switchTo(tester, receptionist);
    await choose(tester, 'My shifts');
    await bringIntoView(tester, find.text('${at(16)} – ${at(22)}'));
    expect(find.text('Swapped with Liya Mekonnen'), findsWidgets);
    await bringIntoView(tester, shiftOn('2026-10-16'));
    expect(shiftOn('2026-10-15'), findsNothing, reason: 'the day before it is free now');
  });

  testWidgets('a swap asked for opens from the message, first in the list, and is declined', (tester) async {
    await openDeskAs(tester, receptionist);
    await openMessage(tester, 'Exchange shifts?');
    final first = tester.widgetList(find.byWidgetPredicate((widget) => '${widget.key}'.contains('shift-swap-'))).first;
    expect(first.key, const Key('shift-swap-3'));
    expect(within('shift-swap-3', find.text('In return')), findsOneWidget);
    await tapInView(tester, key('decline-swap-3'));
    await confirm(tester, 'decline');
    expect(within('shift-swap-3', find.text('Declined')), findsOneWidget);
    expect(key('swap-gone'), findsNothing);
  });

  testWidgets('an offered shift someone else took is not theirs to take any more', (tester) async {
    final fake = demo();
    await openDeskAs(tester, receptionist, backend: fake);
    await choose(tester, 'Time off and swaps');
    await tester.tap(key('tab-swaps'));
    await tester.pumpAndSettle();
    await tapInView(tester, key('accept-swap-4'));
    expect(find.text('Take this shift?'), findsOneWidget);
    fake.takeSwapFor(4, 1);
    await confirm(tester, 'accept');
    expect(
      find.text("This swap isn't open to you any more. Someone else may have taken it, or it was taken back."),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(key('shift-swap-4'), findsNothing, reason: 'the list loaded again behind the dialog');
  });

  testWidgets('a shift nobody could take is only exchanged, and one offered goes to everyone', (tester) async {
    await openDeskAs(tester, receptionist);
    await choose(tester, 'My shifts');
    // Saturday's: Liya is off.
    await tapInView(tester, key('swap-2002890'));
    expect(key('swap-nobody'), findsOneWidget);
    expect(isReady(tester, 'swap'), isFalse);
    expect(key('swap-note'), findsNothing);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    await tapInView(tester, key('swap-2002870'));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Offer it to everyone'));
    await tester.pumpAndSettle();
    expect(find.text('Liya Mekonnen'), findsNothing);
    await tapInView(tester, key('save-swap'));
    await bringIntoView(tester, find.text('Offered to everyone'));
  });

  testWidgets('the owner sees everyone\'s days of leave and gives someone more', (tester) async {
    await openDeskAs(tester, owner);
    await choose(tester, 'Time off and swaps');
    await tester.tap(key('open-leave'));
    await tester.pumpAndSettle();
    expect(find.text('Leave year from Jan 1, 2026 to Dec 31, 2026.'), findsOneWidget);
    expect(within('leave-3', find.text('Annual leave left: -1 of 16 days')), findsOneWidget);
    await bringIntoView(tester, key('leave-6'));
    expect(within('leave-6', find.text('Taken: Annual leave 3 · Sick leave 2')), findsOneWidget);
    await bringIntoView(tester, key('leave-5'));
    expect(within('leave-5', find.text('20 every year')), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, 3000));
    await tester.pumpAndSettle();
    await tapInView(tester, key('set-leave-3'));
    await tester.enterText(key('leave-extra'), '4');
    await tapInView(tester, key('save-leave'));
    expect(find.text('Saved.'), findsOneWidget);
    expect(within('leave-3', find.text('Annual leave left: 3 of 20 days')), findsOneWidget);
    expect(within('leave-3', find.text('4 extra')), findsOneWidget);

    await tester.tap(key('leave-year-after'));
    await tester.pumpAndSettle();
    expect(find.text('Leave year from Jan 1, 2027 to Dec 31, 2027.'), findsOneWidget);
    expect(within('leave-3', find.text('Annual leave left: 16 of 16 days')), findsOneWidget);
    expect(canTap(tester, 'leave-year-after'), isFalse);
  });

  testWidgets('a gym finishing with shifts answers what waits, and starts nothing new', (tester) async {
    await openDeskAs(tester, receptionist, backend: demo()..features = {'shifts': 'finishing'});
    await choose(tester, 'My shifts');
    await bringIntoView(tester, key('open-requests'));
    expect(key('ask-time-off'), findsNothing);
    await bringIntoView(tester, shiftOn('2026-10-15'));
    expect(find.text('Swap'), findsNothing);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await choose(tester, 'Time off and swaps');
    expect(key('ask-time-off'), findsNothing);
    await tester.tap(key('tab-swaps'));
    await tester.pumpAndSettle();
    await bringIntoView(tester, key('accept-swap-3'));
  });

  testWidgets('a gym without shifts shows none of it', (tester) async {
    await openDeskAs(tester, receptionist, backend: demo()..features = {'shifts': 'not_included'});
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    expect(find.text('Time off and swaps'), findsNothing);
  });
}
