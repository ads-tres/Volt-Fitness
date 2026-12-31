import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_driver.dart';

/// Invoices the gym raised (the API's ADR 0071), against the fake backend:
/// `0910 10 10 10` owes on a locker and on towels, and paid for a lost key.
void main() {
  Future<void> openPayments(WidgetTester tester) async {
    await startApp(tester);
    await signInWith(tester, phone: '0910101010');
    await tester.tap(find.byTooltip('Payments'));
    await tester.pumpAndSettle();
  }

  Future<void> openInvoice(WidgetTester tester, String title) async {
    await tapInView(tester, find.text(title));
  }

  testWidgets('the gym\'s invoices list what is owed first, overdue marked', (tester) async {
    await openPayments(tester);

    // Owed on, so above the plans.
    final owed = find.byKey(const Key('invoices-owed'));
    expect(find.descendant(of: owed, matching: find.text('Locker for a month, due Oct 19')), findsOneWidget);
    expect(find.descendant(of: owed, matching: find.text('Towel +1, overdue')), findsOneWidget);
    expect(find.descendant(of: owed, matching: find.text('150 ETB')), findsOneWidget);
    expect(tester.getTopLeft(owed).dy, lessThan(tester.getTopLeft(find.text('Renew or change your plan')).dy));

    final settled = find.byKey(const Key('invoices-settled'));
    await bringIntoView(tester, settled);
    expect(find.descendant(of: settled, matching: find.text('Lost key')), findsOneWidget);
    expect(find.descendant(of: settled, matching: find.text('Paid')), findsOneWidget);
  });

  testWidgets('an overdue invoice shows its lines, and paying it settles it', (tester) async {
    await openPayments(tester);
    await openInvoice(tester, 'Towel +1, overdue');

    expect(find.text('INV-9'), findsOneWidget);
    expect(find.text('Overdue'), findsOneWidget);
    expect(find.text('2 × 50 ETB'), findsOneWidget);
    expect(find.text('Padlock'), findsOneWidget);
    expect(find.text('Paid so far'), findsOneWidget);
    expect(find.text('Still owed'), findsOneWidget);
    expect(find.text('Two towels not given back on Tuesday.'), findsOneWidget);

    await bringIntoView(tester, find.text('Pay 150 ETB'));
    await tester.tap(find.text('Pay 150 ETB'));
    await tester.pumpAndSettle();
    expect(find.text('Pay with Chapa'), findsOneWidget);
    await tester.tap(find.text('Pay with telebirr'));
    await pumpFor(tester, const Duration(seconds: 7));
    await tester.pumpAndSettle();

    expect(find.text('Payment received'), findsOneWidget);
    expect(find.text('150 ETB'), findsOneWidget);
    // Paying an invoice says nothing of the plan's dates.
    expect(find.text('Thank you. Your receipt is ready.'), findsOneWidget);

    await tester.tap(find.text('View receipt'));
    await tester.pumpAndSettle();
    expect(find.text('Receipt'), findsWidgets);
    expect(find.text('Invoice INV-9'), findsWidgets);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await openInvoice(tester, 'Towel +1');
    expect(find.text('Paid'), findsOneWidget);
    expect(find.textContaining('Pay '), findsNothing);
  });

  testWidgets('a repeating invoice says so, and a paid one has no Pay', (tester) async {
    await openPayments(tester);
    await openInvoice(tester, 'Locker for a month, due Oct 19');
    expect(find.text('INV-12'), findsOneWidget);
    expect(find.textContaining('A repeating invoice'), findsOneWidget);
    expect(find.text('Pay 300 ETB'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await openInvoice(tester, 'Lost key');
    expect(find.text('INV-4'), findsOneWidget);
    expect(find.textContaining('Pay '), findsNothing);
  });

  testWidgets('an invoice notification opens the invoice', (tester) async {
    await startApp(tester);
    await signInWith(tester, phone: '0910101010');
    await tester.tap(find.byTooltip(RegExp('^Notifications')));
    await tester.pumpAndSettle();

    await tapInView(tester, find.text('Invoice INV-9 is overdue'));
    expect(find.text('INV-9'), findsOneWidget);
    expect(find.text('Pay 150 ETB'), findsOneWidget);
  });

  testWidgets('members without invoices see no invoices section', (tester) async {
    await startApp(tester);
    await signInWith(tester, phone: '0912345678');
    await tester.tap(find.byTooltip('Payments'));
    await tester.pumpAndSettle();
    await bringIntoView(tester, find.text('History'));
    expect(find.byKey(const Key('invoices-owed')), findsNothing);
    expect(find.byKey(const Key('invoices-settled')), findsNothing);
  });
}
