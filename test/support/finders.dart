import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/design/widgets/controls.dart';
import 'package:gym_mobile/core/design/widgets/surfaces.dart';
import 'package:material_ui/material_ui.dart';

/// Finding things on the screens of both apps, and reading what they say.

/// Scrolls until [finder] is built and in the middle of the screen.
Future<void> bringIntoView(WidgetTester tester, Finder finder) async {
  if (!_isBuilt(finder)) {
    // Not a row of tabs or days above the list.
    final list = find.byWidgetPredicate(
      (widget) => widget is Scrollable && axisDirectionToAxis(widget.axisDirection) == Axis.vertical,
    );
    // From the top, since rows out of view aren't built.
    tester.state<ScrollableState>(list.first).position.jumpTo(0);
    await tester.pumpAndSettle();
    for (var step = 0; step < 50 && !_isBuilt(finder); step++) {
      await tester.drag(list.first, const Offset(0, -200), warnIfMissed: false);
      await tester.pumpAndSettle();
    }
    expect(_isBuilt(finder), isTrue, reason: 'not found by scrolling to the end');
  }
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  await tester.pumpAndSettle();
}

/// `finder.first` throws where there is none.
bool _isBuilt(Finder finder) {
  try {
    return finder.evaluate().isNotEmpty;
  } on StateError {
    return false;
  }
}

Future<void> tapInView(WidgetTester tester, Finder finder) async {
  await bringIntoView(tester, finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// The row of a list with [text] on it, and [what] in that row.
Finder rowOf(String text) => find.ancestor(of: find.text(text), matching: find.byType(LineRow)).first;
Finder onRowOf(String text, Finder what) => find.descendant(of: rowOf(text), matching: what);

/// [what] in the open sheet, and not on the page behind it.
Finder inSheet(Finder what) => find.descendant(of: find.byType(BottomSheet), matching: what);

/// What the text, status or large amount with [key] says.
String textOf(WidgetTester tester, String key) => switch (tester.widget(find.byKey(Key(key)))) {
  final Text text => text.data ?? text.textSpan!.toPlainText(),
  final StatusText status => status.label,
  BigAmount(:final number, :final unit) => '$number $unit',
  final other => throw StateError('No text on a ${other.runtimeType}'),
};

/// Whether the day, part or choice with [key] is the one chosen.
bool isSelected(WidgetTester tester, String key) {
  final part = find.byKey(Key(key));
  final chip = find.descendant(of: part, matching: find.byType(ChoiceChip), matchRoot: true);
  if (chip.evaluate().isNotEmpty) return tester.widget<ChoiceChip>(chip).selected;
  return tester
      .widgetList<Semantics>(find.descendant(of: part, matching: find.byType(Semantics)))
      .any((semantics) => semantics.properties.selected ?? false);
}

/// Lets the message at the bottom go, which covers what is under it.
Future<void> waitForMessage(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

/// Whether the button with [key] can be tapped now.
bool canTap(WidgetTester tester, String key) => switch (tester.widget(find.byKey(Key(key)))) {
  RoundButton(:final onPressed) || PrimaryButton(:final onPressed) || IconButton(:final onPressed) => onPressed != null,
  final ButtonStyleButton button => button.onPressed != null,
  final other => throw StateError('No button on a ${other.runtimeType}'),
};
