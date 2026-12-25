import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_driver.dart';

void main() {
  Future<void> openMembership(WidgetTester tester, String phone) async {
    await startApp(tester);
    await signInWith(tester, phone: phone);
    await tester.tap(find.byTooltip('Membership'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Your other plans'), 200, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
  }

  testWidgets('the membership tab lists last month\'s plan, ended and paid', (tester) async {
    await openMembership(tester, '0912345678');

    await tester.scrollUntilVisible(find.text('Paid 1,500.00 ETB of 1,500.00 ETB'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Sep 2, 2026 – Oct 1, 2026'), findsOneWidget);
    expect(find.text('Expired'), findsOneWidget);
  });

  testWidgets('a plan coming after the current one shows too, with nothing paid yet', (tester) async {
    await openMembership(tester, '0922222222');

    await tester.scrollUntilVisible(find.text('Paid 0.00 ETB of 1,500.00 ETB'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Oct 18, 2026 – Nov 16, 2026'), findsOneWidget);
  });

  testWidgets('after a change of plan, both plans say so, and the moved money isn\'t a refund', (tester) async {
    await openMembership(tester, '0940404040');
    final list = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(find.text('Changed to Quarterly'), 200, scrollable: list);
    expect(find.text('Expired'), findsNothing);
    await tester.scrollUntilVisible(find.text('Paid 600.00 ETB of 600.00 ETB'), 200, scrollable: list);
    expect(find.text("You didn't use 900.00 ETB of it, so that was taken off."), findsOneWidget);
    expect(find.textContaining('will give you back'), findsNothing);
    await tester.scrollUntilVisible(find.text('Changed from Monthly'), -200, scrollable: list);

    await tester.tap(find.byTooltip('Payments'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Quarterly: moved from your last plan'), 200, scrollable: list);
    await tester.scrollUntilVisible(find.text('Monthly: moved to your new plan'), 200, scrollable: list);
    await tester.ensureVisible(find.text('Monthly: moved to your new plan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Monthly: moved to your new plan'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Moved between plans'), 200, scrollable: find.byType(Scrollable).last);
    expect(find.text('plan_change'), findsNothing);
  });
}
