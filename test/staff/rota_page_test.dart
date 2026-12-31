import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/staff/fake_front_desk.dart';
import 'package:material_ui/material_ui.dart';

import '../support/desk_driver.dart';
import '../support/rota_driver.dart';
import '../support/test_doubles.dart';

/// The fake front desk on a bad line: a day is changed, but the answer never
/// comes.
final class LostAnswer implements HttpClientAdapter {
  final _fake = FakeFrontDesk(latency: Duration.zero, now: () => testNow);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final answer = await _fake.fetch(options, requestStream, cancelFuture);
    if (options.method == 'PUT' && options.path.endsWith('/shifts')) {
      throw DioException.connectionError(requestOptions: options, reason: 'Lost on the way');
    }
    return answer;
  }

  @override
  void close({bool force = false}) => _fake.close(force: force);
}

/// The rota, hours worked and correcting times at the desk (the gym
/// platform's ADR 0079). It is Wednesday 14 October at the fake, where the
/// receptionist hasn't come yet, missed Thursday the 8th and forgot to clock
/// out on Tuesday the 6th.
void main() {
  const accountant = '0911 00 00 03';

  /// The week of one of the staff, from the rota.
  Future<void> openWeekOf(WidgetTester tester, int staffId) async {
    await choose(tester, 'Rota');
    await seekAndTap(tester, key('rota-$staffId'));
  }

  testWidgets('the rota says who works on a day, who is off and who isn\'t working', (tester) async {
    await openDeskAt(tester);
    await choose(tester, 'Rota');
    expect(find.text('Today · Wed, Oct 14'), findsOneWidget);
    expect(inside('rota-4', find.text('${hours(7, 11)} · Main Branch')), findsOneWidget);
    expect(inside('rota-4', find.text('${hours(15, 19)} · Main Branch')), findsOneWidget);
    expect(inside('rota-2', find.text('Not in yet')), findsOneWidget);
    expect(inside('rota-2', find.text('Receptionist · 48 h in the week')), findsOneWidget);
    expect(
      tester.getTopLeft(key('rota-4')).dy,
      lessThan(tester.getTopLeft(key('rota-2')).dy),
      reason: 'who starts first comes first',
    );
    expect(find.text('Time off'), findsNothing);
    await seek(tester, key('rota-5'));
    expect(inside('rota-5', find.text('Trainer')), findsOneWidget, reason: 'she has no hours');

    await seekAndTap(tester, key('day-2026-10-17'));
    expect(find.text('Sat, Oct 17'), findsOneWidget);
    expect(find.text('Time off'), findsOneWidget);
    expect(inside('rota-6', find.text('Annual leave')), findsOneWidget);

    await seekAndTap(tester, key('branch-2'));
    expect(key('rota-2'), findsNothing);
    expect(key('rota-5'), findsOneWidget);
    expect(find.text('Nobody works that day.'), findsOneWidget);
  });

  testWidgets('weeks go four weeks ahead, and back to this one', (tester) async {
    await openDeskAt(tester);
    await choose(tester, 'Rota');
    expect(key('this-week'), findsNothing);
    var weeks = 0;
    while (tester.widget<IconButton>(key('week-after')).onPressed != null) {
      await tap(tester, key('week-after'));
      weeks++;
    }
    expect(weeks, 4, reason: 'the last day shifts are made for is Tuesday 10 November');
    expect(find.text('Nov 9 – Nov 15'), findsOneWidget);
    await tap(tester, key('this-week'));
    expect(find.text('Oct 12 – Oct 18'), findsOneWidget);
    expect(find.text('Today · Wed, Oct 14'), findsOneWidget);
  });

  testWidgets('a day is changed with a note, and undone again', (tester) async {
    await openDeskAt(tester);
    await openWeekOf(tester, 2);
    await seek(tester, find.text('Receptionist · 48 h in the week'));
    expect(find.text('Receptionist · 48 h in the week'), findsOneWidget);
    expect(key('change-2026-10-13'), findsNothing, reason: 'gone by');
    await seekAndTap(tester, key('change-2026-10-15'));
    expect(find.text('Change a day of Demo Receptionist'), findsOneWidget);
    await pick(tester, keyLike('from-0-'), at(22));
    expect(find.text('Until the next morning'), findsOneWidget, reason: 'it still ends at four');
    await pick(tester, keyLike('to-0-'), at(6));
    await write(tester, 'day-note', 'Night shift this once');
    await tapInView(tester, key('save-day'));

    expect(find.text('Thu, Oct 15 saved for Demo Receptionist.'), findsOneWidget);
    await seek(tester, find.text(hours(22, 6)));
    expect(find.text('Night shift this once'), findsWidgets);
    await seek(tester, find.text('Off the rota'));

    await seekAndTap(tester, key('undo-2026-10-15'));
    await tap(tester, key('confirm-undo'));
    expect(find.text('Change undone.'), findsOneWidget);
    expect(find.text(hours(22, 6)), findsNothing);
    expect(key('undo-2026-10-15'), findsNothing);
  });

  testWidgets('today keeps the shift that started, and hours over it are refused in the API\'s words', (tester) async {
    await openDeskAt(tester);
    await openWeekOf(tester, 2);
    await seekAndTap(tester, key('change-2026-10-14'));
    expect(find.text('Already started, so it stays: ${hours(8, 16)}.'), findsOneWidget);
    await tapInView(tester, key('add-hours'));
    expect(find.text(at(17)), findsOneWidget, reason: 'an hour after it');
    await pick(tester, keyLike('from-0-'), at(15));
    await tapInView(tester, key('save-day'));
    expect(find.text('This person already has a shift at that time.'), findsOneWidget);
    await pick(tester, keyLike('from-0-'), at(17));
    expect(find.text('This person already has a shift at that time.'), findsNothing);
    await tapInView(tester, key('save-day'));
    await seek(tester, find.text(hours(17, 21)));
  });

  testWidgets('a day whose answer was lost shows as it is now', (tester) async {
    await openDeskAt(tester, backend: LostAnswer());
    await openWeekOf(tester, 2);
    await seekAndTap(tester, key('change-2026-10-15'));
    await tapInView(tester, key('remove-hours-0'));
    expect(find.text("They don't work that day."), findsOneWidget);
    await tapInView(tester, key('save-day'));
    expect(find.textContaining('connection'), findsOneWidget);
    Navigator.of(tester.element(key('save-day'))).pop();
    await tester.pumpAndSettle();
    await seek(tester, find.text('Receptionist · 40 h in the week'));
    expect(find.text('Receptionist · 40 h in the week'), findsOneWidget);
  });

  testWidgets('a week is set for the weekdays that are alike', (tester) async {
    await openDeskAt(tester);
    await openWeekOf(tester, 2);
    await tap(tester, key('set-week'));
    expect(find.text('48 h a week'), findsOneWidget);
    await tapInView(tester, key('weekday-0-6'));
    await pick(tester, keyLike('to-0-'), at(14));
    expect(find.text('30 h a week'), findsOneWidget);
    await tapInView(tester, key('add-hours'));
    await tapInView(tester, key('weekday-1-7'));
    expect(
      tester.widget<FilterChip>(key('weekday-1-6')).selected,
      isTrue,
      reason: 'the days without hours are chosen to begin with',
    );
    await tapInView(tester, key('weekday-1-6'));
    expect(isReady(tester, 'week'), isFalse, reason: 'hours on no day');
    await tapInView(tester, key('weekday-1-6'));
    await tapInView(tester, key('save-week'));

    expect(find.text('Week saved for Demo Receptionist.'), findsOneWidget);
    // Two days gone by, today and Friday, which was changed, stay.
    await seek(tester, find.text('Receptionist · 44 h in the week'));
    expect(find.text('Receptionist · 44 h in the week'), findsOneWidget);
    await seekAndTap(tester, key('week-after'));
    await tester.pump(const Duration(seconds: 5));
    await seek(tester, find.text('Sun, Oct 25'));
    expect(find.text(hours(8, 14)), findsWidgets);
  });

  testWidgets('a missed shift is taken off the rota, put back, or gets a time by hand', (tester) async {
    await openDeskAt(tester);
    await openWeekOf(tester, 2);
    await seekAndTap(tester, key('week-before'));
    await seekAndTap(tester, keyLike('take-off-'));
    await tester.enterText(key('take-off-note'), 'The branch had no power');
    await tap(tester, key('confirm-take-off'));
    expect(find.text('Shift taken off the rota.'), findsOneWidget);
    expect(find.text('The branch had no power'), findsOneWidget);
    expect(find.text('Off the rota'), findsOneWidget);

    await seekAndTap(tester, keyLike('put-back-'));
    await tap(tester, key('confirm-put-back'));
    expect(find.text('Shift put back on the rota.'), findsOneWidget);
    expect(find.text('Missed'), findsOneWidget);

    await seekAndTap(tester, keyLike('record-'));
    expect(inside('time-day', find.text('Thu, Oct 8')), findsOneWidget);
    expect(inside('time-in', find.text(at(8))), findsOneWidget, reason: 'the shift\'s own times to begin with');
    expect(inside('time-out', find.text(at(16))), findsOneWidget);
    expect(isReady(tester, 'time'), isFalse, reason: 'not without a reason');
    await write(tester, 'time-reason', 'The tablet was off');
    await tapInView(tester, key('save-time'));
    expect(find.text('Time recorded for Demo Receptionist.'), findsOneWidget);
    expect(find.text('Missed'), findsNothing);
  });

  testWidgets('days off take the shifts away until they are removed', (tester) async {
    await openDeskAt(tester);
    await openWeekOf(tester, 2);
    await tap(tester, key('add-time-off'));
    expect(find.text('Time off for Demo Receptionist'), findsOneWidget);
    expect(find.text('Annual leave left until Dec 31, 2026: 11 of 16 days.'), findsOneWidget);
    await tap(tester, find.widgetWithText(ChoiceChip, 'Sick leave'));
    await tapInView(tester, key('ask-time-off-to'));
    await tester.tap(find.text('15'));
    await tap(tester, find.text('OK'));
    await tapInView(tester, key('save-ask-time-off'));

    expect(find.text('Time off added for Demo Receptionist.'), findsOneWidget);
    expect(find.text('Oct 14, 2026 – Oct 15, 2026'), findsOneWidget);
    expect(find.text('Sick leave'), findsOneWidget);
    await seek(tester, find.text('Receptionist · 32 h in the week'));
    expect(find.text('Receptionist · 32 h in the week'), findsOneWidget);
    expect(key('change-2026-10-15'), findsNothing);

    await seekAndTap(tester, keyLike('remove-time-off-'));
    await tap(tester, key('confirm-remove-time-off'));
    await seek(tester, find.text('Receptionist · 48 h in the week'));
    expect(find.text('Receptionist · 48 h in the week'), findsOneWidget);
    expect(find.text('Sick leave'), findsNothing);
  });

  testWidgets('a trainer\'s shifts are changed with their hours', (tester) async {
    await openDeskAt(tester);
    await openWeekOf(tester, 4);
    await seek(tester, find.text('Trainer · 44 h in the week'));
    expect(find.text('Trainer · 44 h in the week'), findsOneWidget);
    expect(key('set-week'), findsNothing);
    expect(keyLike('change-'), findsNothing);
    await tap(tester, key('open-trainer-hours'));
    expect(tester.widget<ChoiceChip>(key('trainer-4')).selected, isTrue);
    await tapInView(tester, find.text('Set hours'));
    await tapInView(tester, keyLike('remove-hours-').last);
    await tapInView(tester, key('save-hours'));
    await tap(tester, find.byType(BackButton));
    await seek(tester, find.text('Trainer · 40 h in the week'));
    expect(find.text('Trainer · 40 h in the week'), findsOneWidget, reason: 'without Saturday morning');
  });

  testWidgets('an accountant sees it all and changes nothing', (tester) async {
    await openDeskAt(tester, phone: accountant);
    await openWeekOf(tester, 2);
    await seek(tester, find.text('Receptionist · 48 h in the week'));
    expect(find.text('Receptionist · 48 h in the week'), findsOneWidget);
    for (final name in ['set-week', 'add-time-off', 'open-trainer-hours']) {
      expect(key(name), findsNothing);
    }
    await seekAndTap(tester, key('week-before'));
    await seek(tester, find.text('Missed'));
    for (final start in ['change-', 'take-off-', 'record-', 'undo-']) {
      expect(keyLike(start), findsNothing);
    }
    await seekAndTap(tester, key('open-times'));
    expect(key('times-person'), findsOneWidget);
    expect(key('record-time'), findsNothing);
    await tap(tester, keyLike('time-').hitTestable().first);
    expect(key('time-moments'), findsOneWidget);
    expect(key('correct-time'), findsNothing);
  });

  testWidgets('someone late opens on the rota from who is in now', (tester) async {
    await openDeskAt(tester);
    await choose(tester, 'Staff in now');
    await tap(tester, keyLike('late-'));
    await seek(tester, find.text('Receptionist · 48 h in the week'));
    expect(find.text('Receptionist · 48 h in the week'), findsOneWidget);
  });

  testWidgets('a gym finishing with shifts corrects what has passed, and plans nothing', (tester) async {
    await openDeskAt(
      tester,
      backend: FakeFrontDesk(latency: Duration.zero, now: () => testNow)..features = {'shifts': 'finishing'},
    );
    await openWeekOf(tester, 2);
    expect(key('set-week'), findsNothing);
    expect(keyLike('change-'), findsNothing);
    expect(keyLike('undo-'), findsNothing);
    await seekAndTap(tester, key('week-before'));
    expect(keyLike('record-'), findsNothing, reason: 'nothing new is recorded');
    await seek(tester, keyLike('take-off-'));
    await seekAndTap(tester, key('open-times'));
    expect(key('record-time'), findsNothing);
    await tap(tester, keyLike('time-').hitTestable().first);
    expect(key('correct-time'), findsOneWidget);
  });

  testWidgets('a receptionist has no rota', (tester) async {
    await openDeskAt(tester, phone: '0911 00 00 06');
    await tap(tester, find.byTooltip('Menu'));
    expect(find.text('Staff in now'), findsOneWidget);
    expect(find.text('Rota'), findsNothing);
    expect(find.text('Hours worked'), findsNothing);
  });
}
