import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/desk_driver.dart';

/// Invoices at the desk against its fake (the gym platform's ADR 0071):
/// Meron Bekele owes 3,050 ETB, on training, a class pass and two invoices,
/// INV-9 overdue and part paid and INV-12 due next week.
void main() {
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

  Future<void> openMember(WidgetTester tester, String name) async {
    await tester.tap(find.text('Desk'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), name.split(' ').first);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.tap(find.text(name));
    await tester.pumpAndSettle();
  }

  String owes(WidgetTester tester) => tester.widget<Text>(find.byKey(const Key('member-owes'))).data!;

  testWidgets('the desk takes money for each thing a member owes on', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openMember(tester, 'Meron Bekele');
    expect(owes(tester), 'Owes 3,050.00 ETB');

    await tester.tap(find.byKey(const Key('member-page-pay')));
    await tester.pumpAndSettle();
    expect(find.text('What they are paying for'), findsOneWidget);
    // The overdue invoice comes first and is chosen.
    expect(find.text('Up to 300.00 ETB is due'), findsOneWidget);
    for (final (key, name) in [
      ('due-invoice-309', 'Invoice INV-9'),
      ('due-training-601', '10 sessions'),
      ('due-classPass-51', '5 classes'),
      ('due-invoice-312', 'Invoice INV-12'),
    ]) {
      expect(find.descendant(of: find.byKey(Key(key)), matching: find.text(name)), findsOneWidget);
    }

    await tester.tap(find.byKey(const Key('due-training-601')));
    await tester.pumpAndSettle();
    expect(find.text('Up to 2,000.00 ETB is due'), findsOneWidget);
    await tapInView(tester, find.text('Record payment'));
    expect(find.text('Receipt R-000001 · 2,000.00 ETB'), findsOneWidget);
    expect(owes(tester), 'Owes 1,050.00 ETB');

    final receipt = find.byKey(const Key('receipt-R-000001'));
    await bringIntoView(tester, receipt);
    expect(find.descendant(of: receipt, matching: find.textContaining('10 sessions')), findsOneWidget);
  });

  testWidgets('a pay link for an invoice is texted, then texted again', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openMember(tester, 'Meron Bekele');
    await tester.tap(find.byKey(const Key('member-page-pay')));
    await tester.pumpAndSettle();
    await tapInView(tester, find.text('Text a pay link instead'));
    expect(find.textContaining('Pay link texted to'), findsOneWidget);

    await tester.tap(find.byKey(const Key('member-page-pay')));
    await tester.pumpAndSettle();
    expect(find.text('A pay link for this is already open.'), findsOneWidget);
    expect(find.text('Text the pay link again'), findsOneWidget);
  });

  testWidgets('an invoice from the price list and one typed line is raised, then paid', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openMember(tester, 'Hana Girma');
    await tapInView(tester, find.byKey(const Key('member-page-invoice')));
    expect(find.text('Invoice to Hana Girma'), findsOneWidget);

    await tester.tap(find.byKey(const Key('charge-2')));
    await tester.tap(find.byKey(const Key('charge-2')));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(const Key('line-quantity-0'))).data, '2');
    await tapInView(tester, find.byKey(const Key('add-line')));
    // A line without its price is caught before it is sent.
    await tester.enterText(find.byKey(const Key('line-description-1')), 'A lost key');
    await tapInView(tester, find.widgetWithText(FilledButton, 'Raise invoice'));
    expect(find.text('Say what each line is for, and its price.'), findsOneWidget);

    await bringIntoView(tester, find.byKey(const Key('line-price-1')));
    await tester.enterText(find.byKey(const Key('line-price-1')), '150');
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.byKey(const Key('invoice-total'))).data, '250.00 ETB');
    await tapInView(tester, find.widgetWithText(FilledButton, 'Raise invoice'));

    // Straight on to taking the money, for that invoice.
    expect(find.text('Invoice INV-13 raised for 250.00 ETB.'), findsOneWidget);
    expect(find.text('Up to 250.00 ETB is due'), findsOneWidget);
    await tapInView(tester, find.text('Record payment'));
    expect(find.byKey(const Key('member-owes')), findsNothing);
    final invoice = find.byKey(const Key('invoice-313'));
    await bringIntoView(tester, invoice);
    expect(find.descendant(of: invoice, matching: find.text('INV-13 · Paid')), findsOneWidget);
  });

  testWidgets('a line taken off no longer counts, and nothing on it means nothing to raise', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openMember(tester, 'Hana Girma');
    await tapInView(tester, find.byKey(const Key('member-page-invoice')));
    await tester.tap(find.byKey(const Key('add-line')));
    await tester.tap(find.byKey(const Key('charge-1')));
    await tester.pumpAndSettle();
    await tapInView(tester, find.byKey(const Key('line-fewer-0')));
    expect(find.byKey(const Key('line-description-0')), findsNothing);
    expect(tester.widget<Text>(find.byKey(const Key('invoice-total'))).data, '300.00 ETB');
    await tapInView(tester, find.byKey(const Key('line-fewer-0')));
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Raise invoice')).onPressed, isNull);
  });

  testWidgets('owners cancel an invoice nothing is paid on, saying why', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openMember(tester, 'Meron Bekele');
    await tapInView(tester, find.byKey(const Key('invoice-309')));
    expect(find.byKey(const Key('cancel-invoice')), findsNothing, reason: 'part of it is paid');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tapInView(tester, find.byKey(const Key('invoice-312')));
    await tapInView(tester, find.byKey(const Key('cancel-invoice')));
    await tester.tap(find.byKey(const Key('confirm-cancel-invoice')));
    await tester.pumpAndSettle();
    expect(find.text('The reason field is required.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('cancel-invoice-reason')), 'Found the key');
    await tester.tap(find.byKey(const Key('confirm-cancel-invoice')));
    await tester.pumpAndSettle();
    expect(find.text('The invoice is cancelled.'), findsOneWidget);
    final invoice = find.byKey(const Key('invoice-312'));
    await bringIntoView(tester, invoice);
    expect(find.descendant(of: invoice, matching: find.text('INV-12 · Cancelled')), findsOneWidget);
  });

  testWidgets('Numbers leads to the overdue invoices, and paying one clears it', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Numbers'));
    await tester.pumpAndSettle();
    await bringIntoView(tester, find.text('1 overdue invoice'));
    expect(find.text('by 2 members'), findsOneWidget);
    await tapInView(tester, find.byKey(const Key('see-invoices')));

    expect(find.byKey(const Key('invoice-309')), findsOneWidget);
    expect(find.byKey(const Key('invoice-312')), findsNothing, reason: 'not due yet');
    await tester.tap(find.byKey(const Key('invoice-309')));
    await tester.pumpAndSettle();
    await tapInView(tester, find.text('Take payment'));
    await tapInView(tester, find.text('Record payment'));
    expect(find.text('No invoices here.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('invoices-paid')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('invoice-309')), findsOneWidget);
  });

  testWidgets('an accountant sees invoices and takes payments, but raises and cancels none', (tester) async {
    await startDesk(tester);
    await signInAtDesk(tester, phone: '0911 00 00 03');
    await openMember(tester, 'Meron Bekele');
    expect(find.byKey(const Key('member-page-invoice')), findsNothing);
    await tapInView(tester, find.byKey(const Key('invoice-312')));
    expect(find.byKey(const Key('cancel-invoice')), findsNothing);
    expect(find.text('Take payment'), findsWidgets);
  });
}
