import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_driver.dart';

/// Progress against the fake backend (the gym platform's ADR 0074):
/// `0920 20 20 20` measured weight and waist three times, the middle time
/// with Dawit, who set them a goal of 76 kg from 82; their waist goal of
/// 90 cm is reached, and the day of their body fat goal has passed. They now
/// weigh 79.1 kg.
void main() {
  /// Scrolls [finder] to the middle of the screen, clear of the tab bar.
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

  Finder within(String key, Finder finder) => find.descendant(of: find.byKey(Key(key)), matching: finder);

  Future<void> openProgress(WidgetTester tester) async {
    await startApp(tester);
    await signInWith(tester, phone: '0920202020');
    await tapInView(tester, find.byKey(const Key('progress-card')));
    expect(find.byKey(const Key('progress')), findsOneWidget);
  }

  testWidgets('home shows the latest weight and the goal on the way', (tester) async {
    await startApp(tester);
    await signInWith(tester, phone: '0920202020');
    final card = find.byKey(const Key('progress-card'));
    await bringIntoView(tester, card);
    expect(find.descendant(of: card, matching: find.text('Progress')), findsOneWidget);
    expect(find.descendant(of: card, matching: find.textContaining('Weight 79.1 kg · −2.9 kg since')), findsOneWidget);
    expect(find.descendant(of: card, matching: find.byType(LinearProgressIndicator)), findsOneWidget);
  });

  testWidgets('a member who never measured is asked to start', (tester) async {
    await startApp(tester);
    await signInWith(tester, phone: '0912345678');
    final card = find.byKey(const Key('progress-card'));
    await bringIntoView(tester, card);
    expect(
      find.descendant(of: card, matching: find.text('Track your weight, waist and more, and set goals.')),
      findsOneWidget,
    );
  });

  testWidgets('the page shows each measure, the BMI, goals and every day measured', (tester) async {
    await openProgress(tester);
    expect(within('latest', find.text('79.1 kg')), findsOneWidget);
    expect(within('latest', find.text('88.5 cm')), findsOneWidget);
    expect(within('latest', find.text('175.0 cm')), findsOneWidget);
    expect(within('latest', find.text('24.5 %')), findsOneWidget);
    expect(find.text('BMI 25.8'), findsOneWidget);

    await bringIntoView(tester, find.byKey(const Key('goal-41')));
    expect(within('goal-41', find.text('On the way')), findsOneWidget);
    expect(within('goal-41', find.textContaining('82.0 kg → 76.0 kg · by')), findsOneWidget);
    expect(within('goal-41', find.text('Set by Dawit Tesfaye')), findsOneWidget);
    await bringIntoView(tester, find.byKey(const Key('goal-40')));
    expect(within('goal-40', find.text('Goal reached')), findsOneWidget);
    expect(within('goal-40', find.text('Stop the goal')), findsNothing);

    await bringIntoView(tester, find.byKey(const Key('chart-weight')));
    await bringIntoView(tester, find.byKey(const Key('measurement-302')));
    expect(within('measurement-302', find.text('Recorded by Dawit Tesfaye')), findsOneWidget);
    expect(within('measurement-302', find.text('After the first month')), findsOneWidget);
    expect(within('measurement-302', find.byTooltip('Delete')), findsNothing, reason: "Dawit's to delete");
    await bringIntoView(tester, find.byKey(const Key('measurement-303')));
    expect(within('measurement-303', find.byTooltip('Delete')), findsOneWidget);
  });

  testWidgets('recording a weight that reaches the goal marks it reached', (tester) async {
    await openProgress(tester);
    await tapInView(tester, find.text('Record measurements'));
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Save')).onPressed, isNull);

    await tester.enterText(find.byKey(const Key('measure-weight')), '500');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Weight must be from 20 to 400 kg.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('measure-weight')), '75.8');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Measurements recorded.'), findsOneWidget);
    expect(within('latest', find.text('75.8 kg')), findsOneWidget);
    await bringIntoView(tester, find.byKey(const Key('goal-41')));
    expect(within('goal-41', find.text('Goal reached')), findsOneWidget);
  });

  testWidgets('the member deletes a measurement they recorded', (tester) async {
    await openProgress(tester);
    await tapInView(tester, within('measurement-303', find.byTooltip('Delete')));
    expect(find.text('Delete this measurement?'), findsOneWidget);
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Delete')));
    await tester.pumpAndSettle();
    expect(find.text('Measurement deleted.'), findsOneWidget);
    expect(find.byKey(const Key('measurement-303')), findsNothing);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
    await tester.pumpAndSettle();
    expect(within('latest', find.text('80.4 kg')), findsOneWidget);
  });

  testWidgets('the member sets a goal for a measure without one, and stops another', (tester) async {
    await openProgress(tester);
    await tapInView(tester, find.text('Set a goal'));
    // Weight has a goal open already.
    final measures = find.byKey(const Key('goal-measures'));
    expect(find.descendant(of: measures, matching: find.text('Weight')), findsNothing);
    await tester.tap(find.descendant(of: measures, matching: find.text('Waist')));
    await tester.pumpAndSettle();
    expect(find.text('Waist: 88.5 cm'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('goal-target')), '85');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Set a goal'));
    await tester.pumpAndSettle();
    expect(find.text('Goal set.'), findsOneWidget);
    await bringIntoView(tester, find.byKey(const Key('goal-50')));
    expect(within('goal-50', find.text('88.5 cm → 85.0 cm')), findsOneWidget);
    // Let "Goal set." go, so the next message isn't queued behind it.
    await pumpFor(tester, const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tapInView(tester, within('goal-41', find.text('Stop the goal')));
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Stop the goal')));
    await tester.pumpAndSettle();
    expect(find.text('Goal stopped.'), findsOneWidget);
    await bringIntoView(tester, find.byKey(const Key('goal-41')));
    expect(within('goal-41', find.text('Stopped')), findsOneWidget);
  });

  testWidgets('a missed goal is stopped to set another for the same measure', (tester) async {
    await openProgress(tester);
    await bringIntoView(tester, find.byKey(const Key('goal-42')));
    expect(within('goal-42', find.text('Missed')), findsOneWidget);
    await tapInView(tester, within('goal-42', find.text('Stop the goal')));
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Stop the goal')));
    await tester.pumpAndSettle();
    await bringIntoView(tester, find.byKey(const Key('goal-42')));
    expect(within('goal-42', find.text('Stopped')), findsOneWidget);

    await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
    await tester.pumpAndSettle();
    await tapInView(tester, find.text('Set a goal'));
    await tester.tap(
      find.descendant(of: find.byKey(const Key('goal-measures')), matching: find.text('Body fat')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('goal-target')), '22');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Set a goal'));
    await tester.pumpAndSettle();
    await bringIntoView(tester, find.byKey(const Key('goal-50')));
    expect(within('goal-50', find.text('24.5 % → 22.0 %')), findsOneWidget);
  });
}
