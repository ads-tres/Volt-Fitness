import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/desk_driver.dart';

void main() {
  Finder badge(String count) => find.descendant(of: find.byKey(const Key('messages')), matching: find.text(count));

  testWidgets('the bell counts unread messages; opening one shows it and marks it read', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    expect(badge('13'), findsOneWidget);

    await tester.tap(find.byKey(const Key('messages')));
    await tester.pumpAndSettle();
    expect(find.text('Messages'), findsOneWidget);
    expect(find.text('Online payment'), findsOneWidget);
    expect(find.text('Members to call today'), findsOneWidget);

    await tester.tap(find.text('Online payment'));
    await tester.pumpAndSettle();
    expect(find.text('Abebe Kebede paid 1,500.00 ETB for Monthly with Chapa.'), findsNWidgets(2));
    expect(find.text('Open in the staff panel'), findsNothing);
    await tester.tapAt(const Offset(180, 80));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Members to call today'));
    await tester.pumpAndSettle();
    expect(find.text('Open in the staff panel'), findsOneWidget);
    await tester.tapAt(const Offset(180, 80));
    await tester.pumpAndSettle();

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(badge('11'), findsOneWidget);
  });

  testWidgets('a message about a class left without a trainer opens that class', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await tester.tap(find.byKey(const Key('messages')));
    await tester.pumpAndSettle();
    await tapInView(tester, find.text('A class needs a trainer'));
    await tester.tap(find.byKey(const Key('message-open')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, 'Zumba'), findsOneWidget);
    expect(find.textContaining('No trainer yet'), findsOneWidget);
  });

  testWidgets('mark all read clears the bell', (tester) async {
    await startDesk(tester);
    await openScanner(tester);

    await tester.tap(find.byKey(const Key('messages')));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Mark all read'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Mark all read'), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(badge('13'), findsNothing);
    expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);
  });
}
