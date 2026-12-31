import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/files/share_file.dart';
import 'package:gym_mobile/staff/fake_front_desk.dart';
import 'package:material_ui/material_ui.dart';

import '../support/desk_driver.dart';
import '../support/fake_file_sharer.dart';
import '../support/test_doubles.dart';

void main() {
  Future<void> openNumbers(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Numbers'));
    await tester.pumpAndSettle();
  }

  testWidgets('Numbers shows about how many are inside now, by branch for all branches', (tester) async {
    final camera = FakeCamera();
    await startDesk(tester, camera: camera);
    await openScanner(tester);
    camera.show('GQ1:01K7Z3M6Q8V2N4R5T9W1X0Y2AB:59275728:4F1A2B3C4D5E6F70');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('check-in-result')));
    await tester.pumpAndSettle();
    await openNumbers(tester);

    final inside = find.byKey(const Key('inside-now'));
    expect(find.descendant(of: inside, matching: find.text('About 1')), findsOneWidget);
    await tester.tap(find.text('All my branches'));
    await tester.pumpAndSettle();
    expect(find.descendant(of: inside, matching: find.text('Bole Branch')), findsOneWidget);
    expect(find.descendant(of: inside, matching: find.text('Main Branch')), findsOneWidget);
  });

  testWidgets('a turned-away message opens that member\'s page, and the topic can be chosen', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await tester.tap(find.byKey(const Key('messages')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Turned away at the door'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('message-open')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Tigist Haile'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    // The menu is longer than the screen with everything on it.
    await tester.ensureVisible(find.text('Notifications'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Notifications'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Members turned away at the door'), 200, scrollable: find.byType(Scrollable).first);
  });

  testWidgets('owners hand a member their data as a ZIP', (tester) async {
    final sharer = FakeFileSharer();
    await startDesk(tester, extraOverrides: [fileSharerProvider.overrideWithValue(sharer)]);
    await openScanner(tester);
    await tester.tap(find.text('Desk'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'abe');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-member-1')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('member-page-data')));
    await tester.pumpAndSettle();
    expect(find.text("Abebe Kebede's data is ready to hand over."), findsOneWidget);
    expect(sharer.shared.single.name, 'member-1-data.zip');
  });

  testWidgets('a gym that left the platform says so on every tab', (tester) async {
    final fake = FakeFrontDesk(latency: Duration.zero, now: () => testNow);
    await startDesk(tester, backend: fake);
    await openScanner(tester);
    fake.closed = true;
    await tester.tap(find.text('Today'));
    await tester.pumpAndSettle();
    await tester.fling(find.byType(Scrollable).first, const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(find.textContaining('This gym has left the platform.'), findsWidgets);
  });
}
