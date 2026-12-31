import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/staff/fake_front_desk.dart';
import 'package:intl/intl.dart';
import 'package:gym_mobile/staff/features/shifts/presentation/shift_tile.dart';
import 'package:material_ui/material_ui.dart';

import '../support/desk_driver.dart';
import '../support/test_doubles.dart';

/// The fake front desk on a bad line: clocking in is done, and its answer
/// comes after [late], or never.
final class BadLine implements HttpClientAdapter {
  BadLine({this.late});

  final Duration? late;
  final _fake = FakeFrontDesk(latency: Duration.zero, now: () => testNow);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final answer = await _fake.fetch(options, requestStream, cancelFuture);
    if (options.method == 'POST' && options.path.endsWith('/clock-in')) {
      if (late == null) throw DioException.connectionError(requestOptions: options, reason: 'Lost on the way');
      await Future<void>.delayed(late!);
    }
    return answer;
  }

  @override
  void close({bool force = false}) => _fake.close(force: force);
}

/// My shifts, clocking in and out, and who is in now at the desk (the gym
/// platform's ADR 0079). At the fake's 09:30 the receptionist hasn't come
/// for their shift of 08:00, and Dawit is in since 06:56.
void main() {
  Finder key(String name) => find.byKey(Key(name));
  String at(int hour, [int minute = 0]) => DateFormat.jm('en').format(DateTime(2026, 10, 14, hour, minute));

  Future<void> openDeskAs(WidgetTester tester, String phone, {HttpClientAdapter? backend}) async {
    await startDesk(tester, backend: backend);
    await signInAtDesk(tester, phone: phone);
    for (final choice in ['Demo Gym', 'Main Branch']) {
      if (key('messages').evaluate().isEmpty && find.text(choice).evaluate().isNotEmpty) {
        await tester.tap(find.text(choice).first);
        await tester.pumpAndSettle();
      }
    }
    expect(key('messages'), findsOneWidget);
  }

  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String item) async {
    await openMenu(tester);
    // The menu is longer than the screen with everything on it.
    await bringIntoView(tester, find.text(item));
    await tester.pumpAndSettle();
    await tester.tap(find.text(item));
    await tester.pumpAndSettle();
  }

  Future<void> typeCode(WidgetTester tester, String code) async {
    await tester.enterText(key('clock-code'), code);
    await tester.pumpAndSettle();
    await tester.tap(key('save-clock'));
    await tester.pumpAndSettle();
  }

  /// The shift of a day in a list of them.
  Finder shiftOn(String day) => find.byWidgetPredicate((widget) => widget is DayMark && widget.day.toIso() == day);

  bool isReady(WidgetTester tester) =>
      tester
          .widget<FilledButton>(find.descendant(of: key('save-clock'), matching: find.byType(FilledButton)))
          .onPressed !=
      null;

  testWidgets('a receptionist clocks in from the top bar, and out again on My shifts', (tester) async {
    var now = testNow;
    await openDeskAs(
      tester,
      '0911 00 00 02',
      backend: FakeFrontDesk(latency: Duration.zero, now: () => now),
    );
    expect(find.byTooltip('Clock in'), findsOneWidget);
    await tester.tap(key('clock'));
    await tester.pumpAndSettle();
    expect(find.text('Demo Receptionist · Your shift: ${at(8)} – ${at(16)} at Main Branch.'), findsOneWidget);
    expect(find.text('The 4 digits on the screen at Main Branch. They change every minute.'), findsOneWidget);
    expect(isReady(tester), isFalse, reason: 'nothing typed yet');

    await typeCode(tester, FakeFrontDesk.clockInCode);
    expect(find.text('Clocked in at ${at(9, 30)}.'), findsOneWidget);
    expect(find.byTooltip('Clock out (in since ${at(9, 30)})'), findsOneWidget);

    await choose(tester, 'My shifts');
    expect(find.text('You are in at Main Branch since ${at(9, 30)}.'), findsOneWidget);
    await bringIntoView(tester, find.text('1 h 30 min late'));
    await tester.drag(find.byType(ListView), const Offset(0, 2000));
    await tester.pumpAndSettle();
    now = testNow.add(const Duration(hours: 6, minutes: 35));
    await tapInView(tester, key('clock-now'));
    await typeCode(tester, FakeFrontDesk.clockInCode);
    expect(find.text('Clocked out at ${at(16, 5)}, after 6 h 35 min.'), findsOneWidget);
    expect(find.text('Clock in'), findsOneWidget);
  });

  testWidgets('a wrong code is refused in the API\'s words and typed again', (tester) async {
    await openDeskAs(tester, '0911 00 00 02');
    await tester.tap(key('clock'));
    await tester.pumpAndSettle();
    await tester.enterText(key('clock-code'), '12ab5');
    await tester.pumpAndSettle();
    expect(isReady(tester), isFalse, reason: 'three digits');
    await typeCode(tester, '1111');
    expect(find.text("That isn't the code on the screen at Main Branch now. It changes every minute."), findsOneWidget);
    expect(tester.widget<TextField>(key('clock-code')).controller!.text, isEmpty);
    await typeCode(tester, FakeFrontDesk.clockInCode);
    expect(find.text('Clocked in at ${at(9, 30)}.'), findsOneWidget);
  });

  testWidgets('clocked in although the answer was lost, they are told so', (tester) async {
    await openDeskAs(tester, '0911 00 00 02', backend: BadLine());
    await tester.tap(key('clock'));
    await tester.pumpAndSettle();
    await typeCode(tester, FakeFrontDesk.clockInCode);
    expect(key('clock-code'), findsNothing);
    expect(find.text('Clocked in at ${at(9, 30)}.'), findsOneWidget);
    expect(find.byTooltip('Clock out (in since ${at(9, 30)})'), findsOneWidget);
  });

  testWidgets('closed before the answer came, the page under the sheet stays and the clock is right', (tester) async {
    await openDeskAs(tester, '0911 00 00 02', backend: BadLine(late: const Duration(seconds: 2)));
    await choose(tester, 'My shifts');
    await tapInView(tester, key('clock-now'));
    await tester.enterText(key('clock-code'), FakeFrontDesk.clockInCode);
    await tester.pump();
    await tester.tap(key('save-clock'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'My shifts'), findsOneWidget);
    expect(find.text('You are in at Main Branch since ${at(9, 30)}.'), findsOneWidget);
  });

  testWidgets('without internet nothing is kept to send later', (tester) async {
    final fake = FakeFrontDesk(latency: Duration.zero, now: () => testNow);
    await openDeskAs(tester, '0911 00 00 02', backend: fake);
    await tester.tap(key('clock'));
    await tester.pumpAndSettle();
    fake.noInternet = true;
    await typeCode(tester, FakeFrontDesk.clockInCode);
    expect(key('clock-code'), findsOneWidget);
    expect(find.textContaining('internet'), findsOneWidget);
    fake.noInternet = false;
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byTooltip('Clock in'), findsOneWidget);
  });

  testWidgets('without a shift their time is extra, at the branch they choose', (tester) async {
    await openDeskAs(tester, '0911 00 00 01');
    await tester.tap(key('clock'));
    await tester.pumpAndSettle();
    expect(find.textContaining('You have no shift now. Your time still counts, as extra.'), findsOneWidget);
    expect(find.textContaining('on the screen at Main Branch'), findsOneWidget, reason: 'where the desk is');
    await tester.tap(find.widgetWithText(ChoiceChip, 'Bole Branch'));
    await tester.pumpAndSettle();
    await typeCode(tester, FakeFrontDesk.clockInCode);

    await choose(tester, 'My shifts');
    expect(find.text('You are in at Bole Branch since ${at(9, 30)}.'), findsOneWidget);
    await bringIntoView(tester, find.textContaining('No shifts. They show here once'));
  });

  testWidgets('without a screen at their branch there is no clock', (tester) async {
    final fake = FakeFrontDesk(latency: Duration.zero, now: () => testNow)..clockInScreens = [];
    await openDeskAs(tester, '0911 00 00 02', backend: fake);
    expect(key('clock'), findsNothing);
    await choose(tester, 'My shifts');
    expect(key('clock-now'), findsNothing);
    await bringIntoView(tester, shiftOn('2026-10-14'));
  });

  testWidgets('My shifts lists those ahead, the last two months, and the hours of each month', (tester) async {
    await openDeskAs(tester, '0911 00 00 02');
    await choose(tester, 'My shifts');
    await bringIntoView(tester, find.text('79 h 24 min'));
    expect(find.text('October 2026'), findsWidgets);
    for (final figure in ['79 h 24 min', '11 shifts · 88 h', '2 times · 44 min', '1 time · 40 min', '1 shift']) {
      expect(find.text(figure), findsOneWidget, reason: figure);
    }
    expect(key('hours-to-check'), findsOneWidget);
    expect(canTap(tester, 'month-after'), isFalse);
    await tapInView(tester, key('month-before'));
    expect(find.text('September 2026'), findsOneWidget);

    await bringIntoView(tester, find.text('Not in yet'));
    await bringIntoView(tester, find.text('Covering the evening'));
    expect(find.text('Changed for this day'), findsOneWidget);
    await bringIntoView(tester, find.text('Swapped with Liya Mekonnen'));

    await tester.drag(find.byType(ListView), const Offset(0, 5000));
    await tester.pumpAndSettle();
    await tapInView(tester, key('shifts-past'));
    await bringIntoView(tester, find.text('22 min late'));
    expect(find.text('In ${at(8, 22)} · Out ${at(16)}'), findsOneWidget);
    expect(find.text('Not in yet'), findsNothing, reason: "today's isn't over");
    await bringIntoView(tester, find.text('Left 40 min early'));
    await bringIntoView(tester, find.text('Missed'));
  });

  testWidgets('a message about a changed shift opens them from that day', (tester) async {
    await openDeskAs(tester, '0911 00 00 02');
    await tester.tap(key('messages'));
    await tester.pumpAndSettle();
    await tapInView(tester, find.text('Your shift changed'));
    await tester.tap(key('message-open'));
    await tester.pumpAndSettle();
    expect(isSelected(tester, 'shifts-from'), isTrue);
    expect(find.text('From Oct 16'), findsOneWidget);
    await bringIntoView(tester, shiftOn('2026-10-16'));
    expect(shiftOn('2026-10-14'), findsNothing);
    await bringIntoView(tester, key('shifts-toCome'));
    await tester.tap(key('shifts-toCome'));
    await tester.pumpAndSettle();
    await bringIntoView(tester, shiftOn('2026-10-14'));
  });

  testWidgets('an owner sees who is in and who is late, by branch, from the message too', (tester) async {
    await openDeskAs(tester, '0911 00 00 01');
    await tester.tap(key('messages'));
    await tester.pumpAndSettle();
    await tapInView(tester, find.text('Demo Receptionist is late'));
    await tester.tap(key('message-open'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(AppBar, 'Staff in now'), findsOneWidget);
    expect(find.text('Not in yet'), findsOneWidget);
    expect(find.text('Receptionist · Main Branch · ${at(8)} – ${at(16)}'), findsOneWidget);
    expect(onRowOf('Trainer · Main Branch', find.text('Since ${at(6, 56)}')), findsOneWidget);
    expect(onRowOf('Trainer · Bole Branch', find.text('Since ${at(7, 30)}')), findsOneWidget);

    await tester.tap(key('in-now-2'));
    await tester.pumpAndSettle();
    expect(find.text('Dawit Tesfaye'), findsNothing);
    expect(find.text('Sara Alemu'), findsOneWidget);
    expect(find.text('Nobody is late for a shift.'), findsOneWidget);
  });

  testWidgets('a receptionist sees who is in, and nothing of who is late', (tester) async {
    await openDeskAs(tester, '0911 00 00 02');
    await choose(tester, 'Staff in now');
    expect(find.text('Dawit Tesfaye'), findsOneWidget);
    expect(find.text('Not in yet'), findsNothing);
    expect(find.text('Nobody is late for a shift.'), findsNothing);
  });

  testWidgets('a gym without shifts shows none of it', (tester) async {
    final fake = FakeFrontDesk(latency: Duration.zero, now: () => testNow)..features = {'shifts': 'not_included'};
    await openDeskAs(tester, '0911 00 00 02', backend: fake);
    expect(key('clock'), findsNothing);
    await openMenu(tester);
    expect(find.text('My shifts'), findsNothing);
    expect(find.text('Staff in now'), findsNothing);
    await tapInView(tester, find.text('Notifications'));
    await bringIntoView(tester, key('leads.sms'));
    expect(key('shifts.push'), findsNothing);
  });

  testWidgets('staff choose how they hear about shifts', (tester) async {
    await openDeskAs(tester, '0911 00 00 02');
    await choose(tester, 'Notifications');
    await bringIntoView(tester, key('shifts.sms'));
    await tester.tap(key('shifts.sms'));
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(key('shifts.sms')).value, isTrue);
  });
}
