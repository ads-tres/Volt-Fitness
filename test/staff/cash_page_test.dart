import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/desk_driver.dart';

void main() {
  Future<void> openCash(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cash'));
    await tester.pumpAndSettle();
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    // The list builds rows as they scroll in.
    await tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('the owner closes their cash, a short count needs a note, and it lists', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openCash(tester);

    final main = find.byKey(const Key('close-1'));
    expect(find.descendant(of: main, matching: find.text('You should have 2,500.00 ETB')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('counted-1')), '2450');
    await tester.pump();
    expect(find.text('50.00 ETB short'), findsOneWidget);
    expect(find.text("Why it's off (needed)"), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('close-cash-1')));
    expect(find.text('The cash counted is -50.00 ETB off. Say why in a note.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('counted-1')), '2500');
    await tester.pump();
    expect(tester.widget<Text>(find.byKey(const Key('difference-1'))).data, 'Matches');
    await tapVisible(tester, find.byKey(const Key('close-cash-1')));
    expect(find.text('Closed: 2,500.00 ETB counted · Matches'), findsOneWidget);
    expect(find.descendant(of: main, matching: find.text('You should have 500.00 ETB')), findsOneWidget, reason: 'the float');
    await tester.scrollUntilVisible(find.byKey(const Key('count-3')), 200, scrollable: find.byType(Scrollable).first);
  });

  testWidgets('the owner checks the receptionist\'s count with a note', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openCash(tester);

    await tapVisible(tester, find.byKey(const Key('to-check')));
    await tester.scrollUntilVisible(find.byKey(const Key('count-1')), 200, scrollable: find.byType(Scrollable).first);
    expect(find.byKey(const Key('count-2')), findsNothing, reason: 'already checked');
    await tapVisible(tester, find.byKey(const Key('count-1')));
    expect(find.text("Check Demo Receptionist's count?"), findsOneWidget);
    await tester.enterText(find.byKey(const Key('check-note')), 'Talked about change');
    await tester.tap(find.byKey(const Key('confirm-check')));
    await tester.pumpAndSettle();
    expect(find.text('No counts yet.'), findsOneWidget, reason: 'nothing left to check');
  });

  testWidgets('a receptionist sees only their own counts and can\'t check them', (tester) async {
    await startDesk(tester);
    await signInAtDesk(tester, phone: '0911 00 00 02');
    await tester.tap(find.text('Demo Gym'));
    await tester.pumpAndSettle();
    await openCash(tester);

    expect(find.byKey(const Key('to-check')), findsNothing);
    await tester.scrollUntilVisible(find.byKey(const Key('count-1')), 200, scrollable: find.byType(Scrollable).first);
    expect(find.byKey(const Key('count-2')), findsNothing, reason: "the owner's count");
    await tapVisible(tester, find.byKey(const Key('count-1')));
    expect(find.byType(AlertDialog), findsNothing);
  });
}
