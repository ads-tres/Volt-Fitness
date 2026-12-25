import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:gym_mobile/staff/fake_front_desk.dart';

import '../support/desk_driver.dart';
import '../support/test_doubles.dart';

/// Paying in parts at the desk (the gym platform's ADR 0077): Meron pays the
/// 600 ETB left of a class pass in two parts, the first 3 days late, and
/// owes 2,000 of training with no parts; Abebe owes 1,000 of Monthly.
void main() {
  FakeFrontDesk backend({int mostParts = 3}) =>
      FakeFrontDesk(latency: Duration.zero, now: () => testNow)..mostParts = mostParts;

  Future<void> openMember(WidgetTester tester, String name) async {
    await tester.tap(find.text('Desk'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), name.split(' ').first);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.tap(find.text(name));
    await tester.pumpAndSettle();
  }

  Future<void> openPayment(WidgetTester tester, String name) async {
    await openMember(tester, name);
    await tapInView(tester, find.text('Take payment').first);
  }

  String text(WidgetTester tester, String key) {
    final widget = tester.widget(find.byKey(Key(key)));
    return widget is TextField ? widget.controller!.text : (widget as Text).data!;
  }

  testWidgets('parts are agreed in the payment sheet, which then asks for the first', (tester) async {
    await startDesk(tester, backend: backend());
    await openScanner(tester);
    await openPayment(tester, 'Abebe Kebede');
    expect(find.byKey(const Key('end-parts')), findsNothing);
    expect(text(tester, 'pay-amount'), '1000.00');

    await tapInView(tester, find.byKey(const Key('agree-parts')));
    expect(find.text('Abebe Kebede pays in parts'), findsOneWidget);
    expect(find.textContaining('Still owed for Monthly: 1,000.00 ETB.'), findsOneWidget);
    expect(find.textContaining('at most'), findsNothing, reason: 'owners may go past the limits');
    // 500 is paid already, so one part would do.
    expect(find.byKey(const Key('part-day-2')), findsNothing);
    await tapInView(tester, find.widgetWithText(ChoiceChip, '3'));
    expect([for (var i = 1; i <= 3; i++) text(tester, 'part-amount-$i')], ['334.00', '333.00', '333.00']);
    expect(find.text('Wed, Oct 14'), findsOneWidget);
    expect(find.text('Thu, Oct 29'), findsOneWidget);
    expect(find.text('Fri, Nov 13'), findsOneWidget);
    expect(text(tester, 'parts-sum'), 'The parts add up to what is owed.');

    await tester.enterText(find.byKey(const Key('part-amount-1')), '400');
    await tester.pump();
    expect(text(tester, 'parts-sum'), '66.00 ETB more than is owed.');
    await tester.enterText(find.byKey(const Key('part-amount-2')), '');
    await tester.pump();
    expect(text(tester, 'parts-sum'), 'Fill in every amount.');
    await tester.enterText(find.byKey(const Key('part-amount-2')), '200');
    await tester.pump();
    expect(text(tester, 'parts-sum'), '67.00 ETB still to share out.');
    await tapInView(tester, find.byKey(const Key('save-parts')));
    expect(find.text('Abebe Kebede pays in parts'), findsOneWidget, reason: 'nothing is agreed until it adds up');
    await tester.enterText(find.byKey(const Key('part-amount-2')), '267');
    await tester.enterText(find.byKey(const Key('parts-note')), 'After payday');
    await tester.pump();

    // A later day for the last part.
    await tapInView(tester, find.byKey(const Key('part-day-3')));
    await tester.tap(find.text('20'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Fri, Nov 20'), findsOneWidget);
    await tapInView(tester, find.byKey(const Key('save-parts')));

    expect(find.text('Agreed: 3 parts. The member is told.'), findsOneWidget);
    expect(find.text('Due today'), findsOneWidget);
    expect(find.text('Not due yet'), findsNWidgets(2));
    expect(find.text('Agreed by Demo Owner, Oct 14, 2026\nAfter payday'), findsOneWidget);
    expect(find.text('Change parts'), findsOneWidget);
    expect(text(tester, 'pay-amount'), '400.00');
    expect(find.text('Up to 1,000.00 ETB is due'), findsOneWidget);

    await tapInView(tester, find.text('Record payment'));
    final row = find.byKey(const Key('membership-row-101'));
    await bringIntoView(tester, row);
    expect(
      find.descendant(of: row, matching: find.textContaining('Next part 267.00 ETB, due Oct 29, 2026')),
      findsOneWidget,
    );
  });

  testWidgets('a late part shows on the class pass, and owners change or end the agreement', (tester) async {
    await startDesk(tester, backend: backend());
    await openScanner(tester);
    await openMember(tester, 'Meron Bekele');
    final pass = find.byKey(const Key('class-pass-51'));
    await bringIntoView(tester, pass);
    const late = 'Late with 300.00 ETB for 5 classes, due Oct 11, 2026';
    expect(find.descendant(of: pass, matching: find.textContaining(late)), findsOneWidget);

    await tapInView(tester, pass);
    expect(find.byKey(const Key('agreed-parts')), findsOneWidget);
    expect(find.text('Late'), findsOneWidget);
    await tapInView(tester, find.text('Take payment').last);
    expect(text(tester, 'pay-amount'), '300.00');
    expect(find.textContaining('Pays after payday.'), findsOneWidget);

    await tapInView(tester, find.byKey(const Key('agree-parts')));
    expect(find.text('These parts replace the ones agreed before.'), findsOneWidget);
    expect(text(tester, 'parts-note'), 'Pays after payday.');
    await tapInView(tester, find.byKey(const Key('save-parts')));
    expect(find.text('Agreed: 1 part. The member is told.'), findsOneWidget);
    expect(find.text('Late'), findsNothing);
    expect(text(tester, 'pay-amount'), '600.00');

    await tapInView(tester, find.byKey(const Key('end-parts')));
    expect(find.text('End paying in parts?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm-end-parts')));
    await tester.pumpAndSettle();
    expect(find.text('The reason field is required.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('end-parts-reason')), 'Pays it all today');
    await tester.tap(find.byKey(const Key('confirm-end-parts')));
    await tester.pumpAndSettle();
    expect(find.text('Agreement ended.'), findsOneWidget);
    expect(find.byKey(const Key('agreed-parts')), findsNothing);
    expect(find.text('Agree parts'), findsOneWidget);
    expect(find.byKey(const Key('end-parts')), findsNothing);
  });

  testWidgets('a receptionist sees the limits, and leaves a late part to owners', (tester) async {
    await startDesk(tester, backend: backend());
    await signInAtDesk(tester, phone: '0911 00 00 02');
    await tester.tap(find.text('Demo Gym'));
    await tester.pumpAndSettle();
    await openPayment(tester, 'Meron Bekele');
    await tapInView(tester, find.byKey(const Key('due-classPass-51')));
    expect(find.byKey(const Key('agree-parts')), findsNothing);
    expect(find.byKey(const Key('end-parts')), findsNothing);
    expect(find.text('A part is late, so only an owner or manager can agree new dates.'), findsOneWidget);

    await tapInView(tester, find.byKey(const Key('due-training-601')));
    await tapInView(tester, find.byKey(const Key('agree-parts')));
    expect(find.text('You can agree 3 parts at most, the last within 30 days.'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, '3'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, '4'), findsNothing);
    await tapInView(tester, find.widgetWithText(ChoiceChip, '2'));
    // Past the 30 days the API says no.
    await tapInView(tester, find.byKey(const Key('part-day-2')));
    await tester.tap(find.text('20'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await tapInView(tester, find.byKey(const Key('save-parts')));
    expect(find.textContaining('The last part can be due on 13 Nov 2026 at the latest.'), findsOneWidget);
  });

  testWidgets('a gym can leave agreeing parts to owners and managers', (tester) async {
    await startDesk(tester, backend: backend(mostParts: 0));
    await signInAtDesk(tester, phone: '0911 00 00 02');
    await tester.tap(find.text('Demo Gym'));
    await tester.pumpAndSettle();
    await openPayment(tester, 'Abebe Kebede');
    await tapInView(tester, find.byKey(const Key('agree-parts')));
    expect(find.text('Only owners and managers agree parts here.'), findsOneWidget);
    expect(find.byKey(const Key('part-day-1')), findsNothing);
  });

  testWidgets('invoices have a due date instead of parts', (tester) async {
    await startDesk(tester, backend: backend());
    await openScanner(tester);
    await openPayment(tester, 'Meron Bekele');
    await tapInView(tester, find.byKey(const Key('due-invoice-309')));
    expect(find.byKey(const Key('agree-parts')), findsNothing);
    await tapInView(tester, find.byKey(const Key('due-training-601')));
    expect(find.byKey(const Key('agree-parts')), findsOneWidget);
  });

  testWidgets('an accountant sees the parts, and agrees none', (tester) async {
    await startDesk(tester, backend: backend());
    await signInAtDesk(tester, phone: '0911 00 00 03');
    await openPayment(tester, 'Meron Bekele');
    await tapInView(tester, find.byKey(const Key('due-classPass-51')));
    expect(find.byKey(const Key('agreed-parts')), findsOneWidget);
    expect(find.byKey(const Key('agree-parts')), findsNothing);
    expect(find.byKey(const Key('end-parts')), findsNothing);
  });

  testWidgets('a check-in says what is late, and takes it there', (tester) async {
    await startDesk(tester, backend: backend());
    await openScanner(tester);
    await tester.tap(find.text('Desk'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Meron');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check in'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('check-in-result')), findsOneWidget);
    expect(find.text('Late with 300.00 ETB for 5 classes, due Oct 11, 2026'), findsOneWidget);
    await tester.tap(find.byKey(const Key('result-take-payment')));
    await tester.pumpAndSettle();
    expect(text(tester, 'pay-amount'), '300.00', reason: 'the late class pass is chosen');
  });

  testWidgets('Numbers counts the sales with a late part', (tester) async {
    await startDesk(tester, backend: backend());
    await openScanner(tester);
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Numbers'));
    await tester.pumpAndSettle();
    await bringIntoView(tester, find.text('1 sale with a late part'));
    expect(find.text('300.00 ETB'), findsWidgets);
  });
}
