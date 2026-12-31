import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/staff/features/shifts/data/rota_repository.dart';
import 'package:gym_mobile/staff/features/shifts/domain/rota.dart';
import 'package:material_ui/material_ui.dart';

import '../support/desk_driver.dart';
import '../support/rota_driver.dart';

/// Hours worked, and putting right when staff came and went (the gym
/// platform's ADR 0079). At the fake the receptionist forgot to clock out on
/// Tuesday the 6th, and nobody knows when Sara left on Sunday the 11th.
void main() {
  testWidgets('a time nobody clocked out of is found from the hours worked, and corrected', (tester) async {
    await openDeskAt(tester);
    await choose(tester, 'Hours worked');
    expect(find.text('October 2026'), findsOneWidget);
    await seek(tester, key('hours-2'));
    expect(inside('hours-2', find.text('11 shifts · 88 h')), findsOneWidget);
    expect(inside('hours-2', find.text('1 shift')), findsOneWidget, reason: 'missed');
    await seek(tester, key('without-hours'));
    expect(tester.widget<Text>(key('without-hours')).data, 'Demo Accountant, Demo Owner');

    await seekAndTap(tester, key('to-check-2'));
    expect(tester.widget<ChoiceChip>(key('times-toCheck')).selected, isTrue);
    expect(find.text('Tue, Oct 6 · ${hours(8, 16)}'), findsOneWidget);
    await tap(tester, find.text('Tue, Oct 6 · ${hours(8, 16)}'));
    expect(find.text('For the shift ${hours(8, 16)}'), findsOneWidget);
    expect(find.textContaining('closed at the end of their shift'), findsOneWidget);
    await tap(tester, key('correct-time'));
    expect(find.text('Correct the time of Demo Receptionist'), findsOneWidget);
    await setTime(tester, 'time-out', '2', '30', isAfternoon: true);
    expect(inside('time-out', find.text(at(14, 30))), findsOneWidget);
    await write(tester, 'time-reason', 'Asked them');
    await tapInView(tester, key('save-time'));
    expect(find.text('Time corrected.'), findsOneWidget);
    expect(find.text('No such times.'), findsOneWidget);

    await tap(tester, key('times-byHand'));
    await tap(tester, find.text('Tue, Oct 6 · ${at(8)} – ${at(14, 30)}'));
    expect(find.text('Changed Oct 6, ${hours(8, 16)} into Oct 6, ${at(8)} – ${at(14, 30)}.'), findsOneWidget);
    expect(find.text('Asked them'), findsOneWidget);
    Navigator.of(tester.element(key('time-moments'))).pop();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tap(tester, find.byType(BackButton));
    expect(key('to-check-2'), findsNothing, reason: 'nothing left to check');
  });

  testWidgets('a time closed without hours needs when they left', (tester) async {
    await openDeskAt(tester);
    await choose(tester, 'Hours worked');
    await tap(tester, key('open-times'));
    await tap(tester, key('times-toCheck'));
    await tap(tester, find.text('Sun, Oct 11 · ${at(10)} – not known'));
    expect(find.text('Extra, for no shift'), findsWidgets);
    await tap(tester, key('correct-time'));
    await write(tester, 'time-reason', 'Asked them');
    expect(isReady(tester, 'time'), isFalse, reason: 'they aren\'t still in');
    await setTime(tester, 'time-out', '1', '00', isAfternoon: true);
    await tapInView(tester, key('save-time'));
    await tap(tester, key('times-byHand'));
    expect(find.text('Sun, Oct 11 · ${hours(10, 13)}'), findsOneWidget);
  });

  testWidgets('a time is recorded for whoever is chosen, and removed with a reason', (tester) async {
    await openDeskAt(tester);
    await choose(tester, 'Hours worked');
    await tap(tester, key('open-times'));
    await tap(tester, key('record-time'));
    await pick(tester, key('time-person'), 'Demo Receptionist');
    expect(inside('time-in', find.text('Choose the time')), findsOneWidget);
    expect(inside('time-out', find.text('Still in')), findsOneWidget);
    await setTime(tester, 'time-in', '8', '10', isAfternoon: false);
    await write(tester, 'time-reason', 'Phone was off');
    await tapInView(tester, key('save-time'));
    expect(find.text('Time recorded for Demo Receptionist.'), findsOneWidget);

    await tap(tester, find.text('Wed, Oct 14 · ${at(8, 10)} – still in'));
    expect(find.text('Recorded Oct 14, ${at(8, 10)} – still in.'), findsOneWidget);
    await tap(tester, key('remove-time'));
    expect(tester.widget<FilledButton>(key('confirm-remove-time')).onPressed, isNull);
    await tester.enterText(key('remove-time-note'), 'It was Liya');
    await tester.pumpAndSettle();
    await tap(tester, key('confirm-remove-time'));
    expect(find.text('Time removed.'), findsOneWidget);
    expect(find.text('Wed, Oct 14 · ${at(8, 10)} – still in'), findsNothing);
    await tap(tester, key('times-removed'));
    expect(find.text('Wed, Oct 14 · ${at(8, 10)} – still in'), findsOneWidget);
    await tap(tester, find.text('Wed, Oct 14 · ${at(8, 10)} – still in'));
    expect(find.text('It was Liya'), findsOneWidget);
    expect(key('correct-time'), findsNothing);
  });

  testWidgets('correcting when they left keeps when they came to the second, and may be the next morning', (
    tester,
  ) async {
    await openDeskAt(tester);
    final rota = ProviderScope.containerOf(
      tester.element(find.byType(Scaffold).first),
      listen: false,
    ).read(rotaRepositoryProvider);
    final came = DateTime(2026, 10, 12, 22, 4, 31);
    await tester.runAsync(
      () => rota.recordTime(staffId: 1, branchId: 1, inAt: came, outAt: DateTime(2026, 10, 12, 23), reason: 'Late'),
    );
    await choose(tester, 'Hours worked');
    await tap(tester, key('open-times'));
    await seekAndTap(tester, find.text('Mon, Oct 12 · ${at(22, 4)} – ${at(23)}'));
    await tap(tester, key('correct-time'));
    await setTime(tester, 'time-out', '6', '00', isAfternoon: false);
    await write(tester, 'time-reason', 'Stayed the night');
    await tapInView(tester, key('save-time'));
    expect(find.text('Time corrected.'), findsOneWidget);
    final times = await tester.runAsync(
      () => rota.times((filter: TimesFilter.byHand, staffId: 1, branchId: null, month: null)),
    );
    expect(times!.items.single.inAt, came.toUtc());
    expect(times.items.single.outAt, DateTime(2026, 10, 13, 6).toUtc());
  });
}
