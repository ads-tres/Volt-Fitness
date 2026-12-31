import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/desk_driver.dart';

void main() {
  Future<void> openNumbers(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Numbers'));
    await tester.pumpAndSettle();
  }

  Finder inFigure(String name, String text) => find.descendant(of: find.byKey(Key(name)), matching: find.text(text));

  testWidgets('the owner sees check-ins, money and members; a scan at the desk counts', (tester) async {
    final camera = FakeCamera();
    await startDesk(tester, camera: camera);
    await openScanner(tester);
    camera.show('GQ1:01K7Z3M6Q8V2N4R5T9W1X0Y2AB:59275728:4F1A2B3C4D5E6F70');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('check-in-result')));
    await tester.pumpAndSettle();

    await openNumbers(tester);

    expect(textOf(tester, 'taken'), '4,500 ETB');
    expect(inFigure('check-ins', '2'), findsOneWidget, reason: 'one seeded, one scanned');
    expect(find.byKey(const Key('owed')), findsOneWidget);
    await bringIntoView(tester, find.text('1 refund to make'));
    await bringIntoView(tester, find.text('The branch is closed now'));

    await tapInView(tester, find.text('7 days'));
    expect(find.byKey(const Key('taken')), findsOneWidget, reason: 'the week loads too');
  });

  testWidgets('a receptionist sees no money', (tester) async {
    await startDesk(tester);
    await signInAtDesk(tester, phone: '0911 00 00 02');
    await tester.tap(find.text('Demo Gym'));
    await tester.pumpAndSettle();

    await openNumbers(tester);

    expect(find.byKey(const Key('check-ins')), findsOneWidget);
    expect(find.byKey(const Key('taken')), findsNothing);
    expect(find.byKey(const Key('owed')), findsNothing);
    await bringIntoView(tester, find.text('Members'));
    expect(find.text('Money'), findsNothing);
  });

  testWidgets('the members to call show their plan, end, visits and what they owe, with a call button', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openNumbers(tester);

    await bringIntoView(tester, find.text('Members to call'));
    await tester.pumpAndSettle();
    expect(find.text('Abebe Kebede'), findsOneWidget);
    expect(find.text('Monthly · ends Oct 17, 2026'), findsOneWidget);
    expect(find.text('10 Visits · ends Nov 23, 2026 · 1 visit left'), findsOneWidget);
    expect(find.byTooltip('Call 0911\u00a023\u00a045\u00a067'), findsOneWidget);
  });
}
