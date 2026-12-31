import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/design/widgets/surfaces.dart';
import 'package:material_ui/material_ui.dart';

import '../support/desk_driver.dart';

/// The desk shop against the fake front desk, on Wednesday 14 October. Main
/// Branch has 22 waters, 9 protein bars, 12 sports drinks and one gym towel.
void main() {
  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
  }

  Future<void> openShop(WidgetTester tester) async {
    await openMenu(tester);
    await tester.tap(find.text('Shop'));
    await tester.pumpAndSettle();
  }

  Future<void> openDeskAs(WidgetTester tester, String phone) async {
    await signInAtDesk(tester, phone: phone);
    for (final choice in ['Demo Gym', 'Main Branch']) {
      if (find.text(choice).evaluate().isNotEmpty) {
        await tester.tap(find.text(choice).first);
        await tester.pumpAndSettle();
      }
    }
  }

  Future<void> openStock(WidgetTester tester) async {
    await tester.tap(find.text('Stock'));
    await tester.pumpAndSettle();
  }

  Future<void> add(WidgetTester tester, int productId) => tapInView(tester, find.byKey(Key('line-more-$productId')));

  Future<void> save(WidgetTester tester, String name) => tapInView(tester, find.byKey(Key('save-$name')));

  /// Types in a field, and lets it scroll into view.
  Future<void> type(WidgetTester tester, String key, String text) async {
    await tester.enterText(find.byKey(Key(key)), text);
    await tester.pumpAndSettle();
  }

  String totalOf(WidgetTester tester) => textOf(tester, 'sale-total');

  Finder inStock(int id, String text) => find.descendant(of: find.byKey(Key('stock-$id')), matching: find.text(text));

  testWidgets('a walk-in pays cash for products, and the stock goes down', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openShop(tester);
    await tester.tap(find.byKey(const Key('sell-products')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: find.byKey(const Key('product-1')), matching: find.text('25 ETB · 22 left')),
      findsOneWidget,
    );
    expect(inSheet(find.text('Walk-in')), findsOneWidget);
    expect(find.text('On an invoice, to pay later'), findsNothing, reason: 'only a member pays later');
    expect(totalOf(tester), '0 ETB');

    await add(tester, 1);
    await add(tester, 1);
    await add(tester, 2);
    expect(totalOf(tester), '170 ETB');
    await tapInView(tester, find.byKey(const Key('line-fewer-2')));
    expect(totalOf(tester), '50 ETB');
    await add(tester, 4);
    expect(tester.widget<RoundButton>(find.byKey(const Key('line-more-4'))).onPressed, isNull, reason: 'the last one');
    await tapInView(tester, find.byKey(const Key('line-fewer-4')));
    await save(tester, 'sale');

    expect(find.text('Sale SALE-3 of 50 ETB recorded.'), findsOneWidget);
    expect(find.text('2 × Water 500 ml'), findsNWidgets(2), reason: "with yesterday's");
    for (final text in ['Walk-in', 'Oct 14, 2026', 'SALE-3 · Main Branch · Cash']) {
      expect(find.descendant(of: find.byKey(const Key('sale-953')), matching: find.text(text)), findsOneWidget);
    }
    await openStock(tester);
    expect(inStock(1, 'Main Branch: 20 left'), findsOneWidget);
    expect(inStock(1, 'Bole Branch: 10 left'), findsOneWidget);
  });

  testWidgets('a member takes something to pay later, on an invoice', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openShop(tester);
    await tester.tap(find.byKey(const Key('sell-products')));
    await tester.pumpAndSettle();
    await add(tester, 2);
    await tapInView(tester, find.text('Choose a member'));
    await tester.enterText(find.byKey(const Key('pick-member-search')), 'hana');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pick-member-3')));
    await tester.pumpAndSettle();
    expect(find.text('Hana Girma'), findsOneWidget);

    await tapInView(tester, find.text('On an invoice, to pay later'));
    await tapInView(tester, find.byKey(const Key('sale-due')));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Wed, Oct 21'), findsOneWidget, reason: 'a week from now unless another is picked');
    // Back to a walk-in, they pay now.
    await tapInView(tester, find.text('Walk-in').last);
    expect(find.text('On an invoice, to pay later'), findsNothing);
    expect(find.byKey(const Key('sale-due')), findsNothing);

    await tapInView(tester, find.text('Choose a member'));
    await tester.enterText(find.byKey(const Key('pick-member-search')), 'hana');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pick-member-3')));
    await tester.pumpAndSettle();
    await tapInView(tester, find.text('On an invoice, to pay later'));
    await save(tester, 'sale');
    expect(
      find.text('Sale SALE-3 of 120 ETB recorded. It is on an invoice for Hana Girma to pay later.'),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('sale-953')));
    await tester.pumpAndSettle();
    expect(find.text('On invoice INV-13'), findsOneWidget);
    await tapInView(tester, find.byKey(const Key('sale-member')));
    expect(find.text('Owes 120 ETB'), findsOneWidget);
  });

  testWidgets('from a member\'s page, a sale by Telebirr needs its number and lists in their payments', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await tester.tap(find.text('Desk'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'hana');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hana Girma').first);
    await tester.pumpAndSettle();
    await tapInView(tester, find.byKey(const Key('member-page-sell-products')));
    expect(find.textContaining('Products from the shop for Hana Girma.'), findsOneWidget);
    expect(find.text('Choose a member'), findsNothing);
    await add(tester, 3);
    await tapInView(tester, find.text('telebirr'));
    await save(tester, 'sale');
    expect(find.text('Enter the transaction number from the payment confirmation.'), findsOneWidget);
    await type(tester, 'sale-reference', 'TB99');
    await save(tester, 'sale');
    expect(find.text('Sale SALE-3 of 60 ETB recorded.'), findsOneWidget);
    await bringIntoView(tester, find.textContaining('Shop sale SALE-3'));
  });

  testWidgets('an owner voids a sale with why, and the products come back', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openShop(tester);
    await tester.tap(find.byKey(const Key('sale-951')));
    await tester.pumpAndSettle();
    expect(find.text('Sale SALE-1'), findsOneWidget);
    expect(find.text('Receipt 98'), findsOneWidget);
    expect(find.text('Cash · 50 ETB'), findsOneWidget);
    await tapInView(tester, find.byKey(const Key('void-sale')));
    expect(find.text('Its payment is voided and the products go back into stock.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('void-sale-reason')), 'Brought back');
    await tester.tap(find.byKey(const Key('confirm-void-sale')));
    await tester.pumpAndSettle();
    expect(find.text('Sale voided. The products are back in stock.'), findsOneWidget);
    expect(find.text('Voided: Brought back'), findsOneWidget);
    expect(find.byKey(const Key('void-sale')), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tapInView(tester, find.byKey(const Key('sales-voided')));
    expect(find.byKey(const Key('sale-951')), findsOneWidget);
    await openStock(tester);
    expect(inStock(1, 'Main Branch: 24 left'), findsOneWidget);
  });

  testWidgets('a delivery and a count set the stock right', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openShop(tester);
    await openStock(tester);
    await tester.tap(find.byKey(const Key('stock-low')));
    await tester.pumpAndSettle();
    expect(inStock(4, 'Running low'), findsOneWidget);
    expect(find.byKey(const Key('stock-1')), findsNothing);

    await tester.tap(find.byKey(const Key('receive-delivery')));
    await tester.pumpAndSettle();
    await save(tester, 'delivery');
    expect(find.text('Add at least one product and how many came.'), findsOneWidget);
    await type(tester, 'came-4', '5');
    await type(tester, 'came-1', '24');
    await save(tester, 'delivery');
    expect(find.text('Delivery of 2 products received.'), findsOneWidget);
    expect(find.text('No product is running low.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('stock-low')));
    await tester.pumpAndSettle();
    expect(inStock(4, 'Main Branch: 6 left'), findsOneWidget);

    await tapInView(tester, find.byKey(const Key('count-stock-1')));
    expect(find.textContaining('The difference from the 46 expected is recorded'), findsOneWidget);
    await save(tester, 'count');
    expect(find.text('Enter how many there are, such as 12.'), findsOneWidget);
    await type(tester, 'stock-counted', '44');
    expect(textOf(tester, 'stock-difference'), '2 missing');
    await save(tester, 'count');
    expect(find.text('Counted 44 · 2 missing'), findsOneWidget);
    expect(inStock(1, 'Main Branch: 44 left'), findsOneWidget);
  });

  testWidgets('a receptionist sells and receives, but doesn\'t count or void', (tester) async {
    await startDesk(tester);
    await openDeskAs(tester, '0911 00 00 02');
    await openShop(tester);
    expect(find.byKey(const Key('sell-products')), findsOneWidget);
    await tester.tap(find.byKey(const Key('sale-951')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('void-sale')), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await openStock(tester);
    expect(find.byKey(const Key('receive-delivery')), findsOneWidget);
    expect(find.byKey(const Key('count-stock-1')), findsNothing);
  });

  testWidgets('an accountant only looks', (tester) async {
    await startDesk(tester);
    await openDeskAs(tester, '0911 00 00 03');
    await openShop(tester);
    expect(find.byKey(const Key('sale-951')), findsOneWidget);
    expect(find.byKey(const Key('sell-products')), findsNothing);
    await openStock(tester);
    expect(find.byKey(const Key('stock-1')), findsOneWidget);
    expect(find.byKey(const Key('receive-delivery')), findsNothing);
  });

  testWidgets('a trainer has no shop in the menu', (tester) async {
    await startDesk(tester);
    await openDeskAs(tester, '0911 00 00 04');
    await openMenu(tester);
    expect(find.text('Personal training'), findsOneWidget);
    expect(find.text('Shop'), findsNothing);
  });

  testWidgets('Numbers says what the shop took and what runs low, and opens it', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openMenu(tester);
    await tester.tap(find.text('Numbers'));
    await tester.pumpAndSettle();
    await bringIntoView(tester, find.text('Products running low'));
    expect(find.textContaining('Of that, taken at the shop'), findsOneWidget);
    await tapInView(tester, find.byKey(const Key('see-shop')));
    expect(find.byKey(const Key('sell-products')), findsOneWidget);
  });
}
