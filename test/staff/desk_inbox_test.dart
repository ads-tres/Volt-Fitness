import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/design/widgets/surfaces.dart';
import 'package:material_ui/material_ui.dart';

import '../support/desk_driver.dart';

void main() {
  /// The bell says how many are new to who holds it or has it read out, and
  /// shows a dot.
  RoundButton bell(WidgetTester tester) => tester.widget<RoundButton>(find.byKey(const Key('messages')));

  testWidgets('the bell counts unread messages; opening one shows it and marks it read', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    expect(bell(tester).tooltip, 'Notifications, 13 new');
    expect(bell(tester).dot, isTrue);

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
    expect(bell(tester).tooltip, 'Notifications, 11 new');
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
    await tapInView(tester, find.byKey(const Key('mark-all-read')));
    expect(find.byKey(const Key('mark-all-read')), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(bell(tester).tooltip, 'Messages');
    expect(bell(tester).dot, isFalse);
  });
}
