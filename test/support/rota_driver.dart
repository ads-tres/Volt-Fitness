import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'desk_driver.dart';

/// Driving the desk's rota, hours worked and times. It is Wednesday 14
/// October at the fake.

Finder key(String name) => find.byKey(Key(name));

Finder keyLike(String start) => find.byWidgetPredicate(
  (widget) => widget.key is ValueKey<String> && (widget.key! as ValueKey<String>).value.startsWith(start),
);

Finder inside(String name, Finder finder) => find.descendant(of: key(name), matching: finder);

String at(int hour, [int minute = 0]) => DateFormat.jm('en').format(DateTime(2026, 10, 14, hour, minute));
String hours(int from, int to) => '${at(from)} – ${at(to)}';

Future<void> openDeskAt(WidgetTester tester, {String phone = '0911 00 00 01', HttpClientAdapter? backend}) async {
  await startDesk(tester, backend: backend);
  await signInAtDesk(tester, phone: phone);
  // Who works at two gyms chooses one first.
  if (find.text('Bole Fitness').evaluate().isNotEmpty) await tap(tester, find.text('Demo Gym'));
  if (key('messages').evaluate().isEmpty) await tap(tester, find.text('Main Branch'));
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Opens something from the menu, which is longer than the screen.
Future<void> choose(WidgetTester tester, String item) async {
  await tap(tester, find.byTooltip('Menu'));
  await tester.ensureVisible(find.text(item));
  await tester.pumpAndSettle();
  await tap(tester, find.text(item));
}

/// Finds something from the top of the page down: rows out of view aren't
/// built.
Future<void> seek(WidgetTester tester, Finder finder) async {
  final page = find
      .byWidgetPredicate((widget) => widget is Scrollable && widget.axisDirection == AxisDirection.down)
      .first;
  tester.state<ScrollableState>(page).position.jumpTo(0);
  await tester.pump();
  if (finder.evaluate().isEmpty) await tester.scrollUntilVisible(finder, 200, scrollable: page);
  await tester.ensureVisible(finder.first);
  await tester.pumpAndSettle();
}

Future<void> seekAndTap(WidgetTester tester, Finder finder) async {
  await seek(tester, finder);
  await tap(tester, finder.first);
}

/// Chooses from a dropdown, whose menu may be longer than the screen.
Future<void> pick(WidgetTester tester, Finder dropdown, String choice) async {
  await tapInView(tester, dropdown);
  final menu = find.byType(Scrollable).last;
  final item = find.descendant(of: menu, matching: find.text(choice));
  tester.state<ScrollableState>(menu).position.jumpTo(0);
  await tester.pump();
  await tester.scrollUntilVisible(item, 150, scrollable: menu);
  await tester.ensureVisible(item);
  await tester.pumpAndSettle();
  await tap(tester, item);
}

/// Types into a sheet's field, and leaves it so that it stays put.
Future<void> write(WidgetTester tester, String field, String text) async {
  await tapInView(tester, key(field));
  await tester.enterText(key(field), text);
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pumpAndSettle();
}

/// Types a time in the clock that opens on [field].
Future<void> setTime(WidgetTester tester, String field, String hour, String minute, {required bool isAfternoon}) async {
  await tapInView(tester, key(field));
  final fields = find.descendant(of: find.byType(TimePickerDialog), matching: find.byType(TextField));
  await tester.enterText(fields.first, hour);
  await tester.enterText(fields.last, minute);
  await tap(tester, find.text(isAfternoon ? 'PM' : 'AM'));
  await tap(tester, find.text('OK'));
}

bool isReady(WidgetTester tester, String name) =>
    tester
        .widget<FilledButton>(find.descendant(of: key('save-$name'), matching: find.byType(FilledButton)))
        .onPressed !=
    null;
