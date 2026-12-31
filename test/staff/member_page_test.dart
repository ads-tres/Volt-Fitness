import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/desk_driver.dart';

void main() {
  Future<void> openAbebe(WidgetTester tester) async {
    await openScanner(tester);
    await tester.tap(find.text('Desk'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'abe');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-member-1')));
    await tester.pumpAndSettle();
  }

  Future<void> scrollTo(WidgetTester tester, Finder finder) async {
    await bringIntoView(tester, finder);
    await tester.pumpAndSettle();
  }

  testWidgets('a member\'s page shows who they are, their plan, payments, visits and details', (tester) async {
    await startDesk(tester);
    await openAbebe(tester);

    expect(find.widgetWithText(AppBar, 'Abebe Kebede'), findsOneWidget);
    expect(textOf(tester, 'member-status'), 'Active');
    expect(find.textContaining('Monthly · until'), findsOneWidget);
    expect(find.text('Student'), findsOneWidget);
    expect(textOf(tester, 'member-owes'), 'Owes 1,000 ETB');

    await scrollTo(tester, find.byKey(const Key('receipt-90')));
    expect(find.textContaining('Cash'), findsWidgets);
    await scrollTo(tester, find.text('Visits'));
    await scrollTo(tester, find.text('Almaz Kebede · 0911\u00a099\u00a088\u00a077'));
    expect(find.text('abebe@example.com'), findsOneWidget);
  });

  testWidgets('a payment and a check-in made from the page show on it at once', (tester) async {
    await startDesk(tester);
    await openAbebe(tester);

    await tester.tap(find.byKey(const Key('member-page-pay')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('pay-amount')), '250');
    await bringIntoView(tester, find.text('Record payment'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Record payment'));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'member-owes'), 'Owes 750 ETB');
    await scrollTo(tester, find.byKey(const Key('receipt-100')));

    await tester.drag(find.byType(Scrollable).first, const Offset(0, 2000));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('member-page-check-in')));
    await tester.pumpAndSettle();
    expect(find.text('Let in'), findsOneWidget);
    await tester.tap(find.byKey(const Key('check-in-result')));
    await tester.pumpAndSettle();

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.textContaining('Owes 750 ETB'), findsOneWidget, reason: 'search shows the new balance');
  });

  testWidgets('a scan result opens the member\'s page', (tester) async {
    final camera = FakeCamera();
    await startDesk(tester, camera: camera);
    await openScanner(tester);
    camera.show('GQ1:OWES000000000000000000000:1:00');
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('result-open-member')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('check-in-result')), findsNothing);
    expect(find.widgetWithText(AppBar, 'Abebe Kebede'), findsOneWidget);
  });
}
