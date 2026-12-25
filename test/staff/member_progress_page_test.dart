import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/desk_driver.dart';

/// Members' progress at the desk against its fake (the gym platform's ADR
/// 0074), on 14 October 2026. Dawit trains Meron and measured them twice, the
/// owner once, and Meron weighed 81.5 kg at home two days ago, on the way
/// from 84 to a goal of 78. Hana trains with Sara.
void main() {
  const dawit = '0911 00 00 04', receptionist = '0911 00 00 02';

  /// Signs in and opens the member's page from the search.
  Future<void> openMember(WidgetTester tester, String name, int id, {String? phone}) async {
    await startDesk(tester);
    if (phone == null) {
      await openScanner(tester);
    } else {
      await signInAtDesk(tester, phone: phone);
      if (phone == receptionist) {
        await tester.tap(find.text('Demo Gym'));
        await tester.pumpAndSettle();
      }
      if (find.text('Main Branch').evaluate().isNotEmpty && find.text('Desk').evaluate().isEmpty) {
        await tester.tap(find.text('Main Branch'));
        await tester.pumpAndSettle();
      }
    }
    await tester.tap(find.text('Desk'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), name);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('open-member-$id')));
    await tester.pumpAndSettle();
  }

  Finder within(String key, Finder finder) => find.descendant(of: find.byKey(Key(key)), matching: finder);

  Future<void> confirm(WidgetTester tester, String label) async {
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text(label)));
    await tester.pumpAndSettle();
  }

  testWidgets("a trainer opens their member's progress from the member's page", (tester) async {
    await openMember(tester, 'meron', 4, phone: dawit);
    await bringIntoView(tester, find.byKey(const Key('member-progress')));
    expect(within('member-progress', find.text('Weight 81.5 kg · −2.5 kg since Sep 24')), findsOneWidget);
    expect(within('member-progress', find.text('Weight: 84.0 kg → 78.0 kg')), findsOneWidget);

    await tapInView(tester, find.byKey(const Key('member-progress')));
    expect(find.byKey(const Key('member-progress-page')), findsOneWidget);
    expect(find.text('Meron Bekele'), findsOneWidget);
    expect(
      find.text('Body measurements and goals, seen only by the member, their trainers, owners and managers.'),
      findsOneWidget,
    );
    expect(within('latest', find.text('81.5 kg')), findsOneWidget);
    expect(within('latest', find.text('91.8 cm')), findsOneWidget);
    expect(within('latest', find.text('72 bpm')), findsOneWidget);
    expect(find.text('BMI 28.9'), findsOneWidget);

    await bringIntoView(tester, find.byKey(const Key('goal-52')));
    expect(within('goal-52', find.text('84.0 kg → 78.0 kg · by Dec 23, 2026')), findsOneWidget);
    await bringIntoView(tester, find.byKey(const Key('goal-51')));
    expect(within('goal-51', find.text('Goal reached')), findsOneWidget);
    await bringIntoView(tester, find.byKey(const Key('chart-weight')));

    // Theirs to delete: what they recorded themselves.
    await bringIntoView(tester, find.byKey(const Key('measurement-504')));
    expect(within('measurement-504', find.text('Recorded by the member')), findsOneWidget);
    expect(within('measurement-504', find.byTooltip('Delete')), findsNothing);
    await bringIntoView(tester, find.byKey(const Key('measurement-503')));
    expect(within('measurement-503', find.byTooltip('Delete')), findsOneWidget);
    await bringIntoView(tester, find.byKey(const Key('measurement-502')));
    expect(within('measurement-502', find.text('Recorded by Demo Owner')), findsOneWidget);
    expect(within('measurement-502', find.byTooltip('Delete')), findsNothing);
  });

  testWidgets('a trainer records what they measured, and a goal it reaches is marked', (tester) async {
    await openMember(tester, 'meron', 4, phone: dawit);
    // By way of the training this time.
    await tapInView(tester, find.byKey(const Key('training-601')));
    await tapInView(tester, find.byKey(const Key('training-progress')));
    await tapInView(tester, find.text('Record measurements'));
    expect(
      find.text(
        'Fill in what was measured for Meron Bekele; leave the rest empty. '
        'A goal reached is marked and the member told.',
      ),
      findsOneWidget,
    );
    await tester.enterText(find.byKey(const Key('measure-weight')), '780');
    await tester.pumpAndSettle();
    await tapInView(tester, find.widgetWithText(FilledButton, 'Save'));
    expect(find.text('Weight must be from 20 to 400 kg.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('measure-weight')), '78');
    await tester.pumpAndSettle();
    await tapInView(tester, find.widgetWithText(FilledButton, 'Save'));

    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text('Measurements recorded.'), findsOneWidget);
    expect(within('latest', find.text('78.0 kg')), findsOneWidget);
    await bringIntoView(tester, find.byKey(const Key('goal-52')));
    expect(within('goal-52', find.text('Goal reached')), findsOneWidget);
    await bringIntoView(tester, find.byKey(const Key('measurement-520')));
    expect(within('measurement-520', find.text('Recorded by Dawit Tesfaye')), findsOneWidget);
    expect(within('measurement-520', find.byTooltip('Delete')), findsOneWidget);

    // The pages underneath show it too.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await bringIntoView(tester, find.byKey(const Key('member-progress')));
    expect(within('member-progress', find.text('Weight 78.0 kg · −6.0 kg since Sep 24')), findsOneWidget);
  });

  testWidgets("a trainer doesn't see the progress of a member they don't train", (tester) async {
    await openMember(tester, 'hana', 3, phone: dawit);
    await bringIntoView(tester, find.text('Visits'));
    expect(find.text('Progress'), findsNothing);
    expect(find.byKey(const Key('member-progress')), findsNothing);
  });

  testWidgets("a receptionist doesn't see anyone's progress", (tester) async {
    await openMember(tester, 'meron', 4, phone: receptionist);
    await tapInView(tester, find.byKey(const Key('training-601')));
    expect(find.byKey(const Key('book-session')), findsOneWidget);
    expect(find.byKey(const Key('training-progress')), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await bringIntoView(tester, find.text('Visits'));
    expect(find.byKey(const Key('member-progress')), findsNothing);
  });

  testWidgets('the owner deletes an entry by anyone, stops a goal and sets another', (tester) async {
    await openMember(tester, 'meron', 4);
    await tapInView(tester, find.byKey(const Key('member-progress')));
    await tapInView(tester, within('measurement-504', find.byTooltip('Delete')));
    expect(find.descendant(of: find.byType(AlertDialog), matching: find.text('Oct 12, 2026')), findsOneWidget);
    await confirm(tester, 'Delete');
    expect(find.byKey(const Key('measurement-504')), findsNothing);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
    await tester.pumpAndSettle();
    expect(within('latest', find.text('82.3 kg')), findsOneWidget);
    await tapInView(tester, within('goal-52', find.text('Stop the goal')));
    expect(find.text("The goal is no longer followed. It stays in the member's history."), findsOneWidget);
    await confirm(tester, 'Stop the goal');
    await bringIntoView(tester, find.byKey(const Key('goal-52')));
    expect(within('goal-52', find.text('Stopped')), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tapInView(tester, find.widgetWithText(TextButton, 'Set a goal'));
    expect(
      find.text(
        'A target for one measure, from its latest value, by a day if you like. '
        'The member is told when a measurement reaches it.',
      ),
      findsOneWidget,
    );
    await tester.enterText(find.byKey(const Key('goal-target')), '80');
    await tester.pumpAndSettle();
    await tapInView(tester, find.widgetWithText(FilledButton, 'Set a goal'));
    expect(find.text('Goal set.'), findsOneWidget);
    await bringIntoView(tester, find.byKey(const Key('goal-60')));
    expect(within('goal-60', find.text('82.3 kg → 80.0 kg')), findsOneWidget);
    expect(within('goal-60', find.text('Set by Demo Owner')), findsOneWidget);
  });

  testWidgets('the owner starts the progress of a member never measured', (tester) async {
    await openMember(tester, 'abebe', 1);
    await bringIntoView(tester, find.byKey(const Key('member-progress')));
    expect(within('member-progress', find.text('No measurements yet.')), findsOneWidget);
    await tapInView(tester, find.byKey(const Key('member-progress')));
    expect(find.text('Nothing measured yet. Goals start from the first measurements.'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Set a goal'), findsNothing);
    await tapInView(tester, find.text('Record measurements'));
    await tester.enterText(find.byKey(const Key('measure-weight')), '70.5');
    await tester.pumpAndSettle();
    await tapInView(tester, find.widgetWithText(FilledButton, 'Save'));
    expect(within('latest', find.text('70.5 kg')), findsOneWidget);
    expect(find.text('No goals yet.'), findsOneWidget);
  });
}
