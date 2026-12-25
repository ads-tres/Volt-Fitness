import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/photos/photo_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../support/desk_driver.dart';
import '../support/fake_photo_picker.dart';

/// Cash paid out of a drawer or handed over, against the fake front desk. At
/// Main Branch the owner holds 2,500 ETB, and the receptionist 1,000 after
/// handing the owner 1,000 this morning.
void main() {
  Future<void> openCash(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cash'));
    await tester.pumpAndSettle();
  }

  Future<void> openCashAsReceptionist(WidgetTester tester) async {
    await signInAtDesk(tester, phone: '0911 00 00 02');
    await tester.tap(find.text('Demo Gym'));
    await tester.pumpAndSettle();
    await openCash(tester);
  }

  Finder inDrawer(String text) => find.descendant(of: find.byKey(const Key('close-1')), matching: find.text(text));

  /// Types in a field, and lets it scroll into view.
  Future<void> type(WidgetTester tester, String key, String text) async {
    await tester.enterText(find.byKey(Key(key)), text);
    await tester.pumpAndSettle();
  }

  Future<void> scrollUp(WidgetTester tester) async {
    await tester.drag(find.byType(ListView).last, const Offset(0, 4000));
    await tester.pumpAndSettle();
  }

  String statusOf(WidgetTester tester) => tester.widget<Text>(find.byKey(const Key('handover-status'))).data!;

  testWidgets('a receptionist pays from the drawer with a receipt, and it comes off what they should have', (
    tester,
  ) async {
    await startDesk(tester, extraOverrides: [photoPickerProvider.overrideWithValue(FakePicker())]);
    await openCashAsReceptionist(tester);
    expect(inDrawer('You should have 1,000.00 ETB'), findsOneWidget);
    for (final part in ['Opening float', '500.00 ETB', '+ 1,500.00 ETB', 'Handed over', '− 1,000.00 ETB']) {
      expect(inDrawer(part), findsOneWidget);
    }
    expect(inDrawer('Paid out'), findsNothing, reason: 'nothing was');

    await tapInView(tester, find.byKey(const Key('pay-1')));
    expect(find.textContaining('from your own drawer at Main Branch'), findsOneWidget);
    await tapInView(tester, find.text('Cleaning and supplies'));
    await tapInView(tester, find.byKey(const Key('save-expense')));
    expect(find.text('Enter an amount like 500 or 500.50.'), findsOneWidget);
    await type(tester, 'cash-amount', '1200');
    expect(find.byKey(const Key('more-than-held')), findsOneWidget);
    await type(tester, 'cash-amount', '120');
    expect(find.byKey(const Key('more-than-held')), findsNothing);
    await type(tester, 'expense-payee', 'Selam');
    await tapInView(tester, find.byKey(const Key('take-photo')));
    expect(find.text('Photo added'), findsOneWidget);
    await tapInView(tester, find.byKey(const Key('save-expense')));

    expect(find.text('Expense recorded: 120.00 ETB.'), findsOneWidget);
    expect(inDrawer('You should have 880.00 ETB'), findsOneWidget);
    expect(inDrawer('− 120.00 ETB'), findsOneWidget);

    await tapInView(tester, find.byKey(const Key('cash-spent')));
    final paid = find.byKey(const Key('expense-503'));
    expect(find.descendant(of: paid, matching: find.textContaining('Paid to Selam')), findsOneWidget);
    expect(find.descendant(of: paid, matching: find.text('View receipt')), findsOneWidget);
    expect(find.byKey(const Key('expense-501')), findsNothing, reason: 'the owner paid it from their pocket');
  });

  testWidgets('an expense is voided with why, but not once it is counted', (tester) async {
    await startDesk(tester);
    await openCashAsReceptionist(tester);
    await tapInView(tester, find.byKey(const Key('cash-spent')));
    await tester.tap(find.byKey(const Key('void-502')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('void-expense-reason')), 'Recorded twice');
    await tester.tap(find.byKey(const Key('confirm-void-expense')));
    await tester.pumpAndSettle();
    expect(find.text('This expense is in a closed cash count. Ask an owner or manager to void it.'), findsOneWidget);
  });

  testWidgets('an owner voids any of them', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openCash(tester);
    await tapInView(tester, find.byKey(const Key('cash-spent')));
    await tester.tap(find.byKey(const Key('void-502')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('void-expense-reason')), 'Recorded twice');
    await tester.tap(find.byKey(const Key('confirm-void-expense')));
    await tester.pumpAndSettle();
    expect(find.text('Expense voided.'), findsOneWidget);
    expect(find.textContaining('Voided: Recorded twice'), findsOneWidget);
    expect(find.byKey(const Key('void-502')), findsNothing);
  });

  testWidgets('a receptionist hands cash to someone they did before, and can cancel it', (tester) async {
    await startDesk(tester);
    await openCashAsReceptionist(tester);
    await tapInView(tester, find.byKey(const Key('hand-over-1')));
    expect(find.textContaining('For someone new, make the first handover in the staff panel.'), findsOneWidget);
    await tapInView(tester, find.widgetWithText(ChoiceChip, 'Demo Owner'));
    await type(tester, 'cash-amount', '400');
    await tapInView(tester, find.byKey(const Key('save-handover')));
    expect(find.text('Handed over: 400.00 ETB. Demo Owner is asked to confirm.'), findsOneWidget);
    expect(inDrawer('You should have 600.00 ETB'), findsOneWidget);

    await tapInView(tester, find.byKey(const Key('cash-handovers')));
    await tester.tap(find.byKey(const Key('handover-704')));
    await tester.pumpAndSettle();
    expect(statusOf(tester), 'Not confirmed yet');
    expect(find.byKey(const Key('confirm-handover')), findsNothing, reason: 'the owner confirms it');
    await tapInView(tester, find.byKey(const Key('cancel-handover')));
    await tester.enterText(find.byKey(const Key('cancel-handover-reason')), 'Wrong amount');
    await tester.tap(find.byKey(const Key('confirm-cancel-handover')));
    await tester.pumpAndSettle();
    expect(statusOf(tester), 'Cancelled');
    expect(find.text('Wrong amount'), findsOneWidget);
    expect(find.byKey(const Key('cancel-handover')), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await scrollUp(tester);
    expect(inDrawer('You should have 1,000.00 ETB'), findsOneWidget);
  });

  testWidgets('an owner banks cash with its reference and slip', (tester) async {
    await startDesk(tester, extraOverrides: [photoPickerProvider.overrideWithValue(FakePicker())]);
    await openScanner(tester);
    await openCash(tester);
    await tapInView(tester, find.byKey(const Key('hand-over-1')));
    expect(find.widgetWithText(ChoiceChip, 'Demo Accountant'), findsOneWidget);
    expect(find.widgetWithText(ChoiceChip, 'Demo Owner'), findsNothing, reason: 'not to yourself');
    await tapInView(tester, find.widgetWithText(ChoiceChip, 'The bank'));
    await type(tester, 'cash-amount', '2000');
    await tapInView(tester, find.byKey(const Key('save-handover')));
    expect(find.text('The bank reference field is required when kind is banked.'), findsOneWidget);
    await type(tester, 'bank-reference', 'FT26287ABC');
    await tapInView(tester, find.byKey(const Key('choose-photo')));
    await tapInView(tester, find.byKey(const Key('save-handover')));
    expect(find.text('Banked: 2,000.00 ETB.'), findsOneWidget);
    await scrollUp(tester);
    expect(inDrawer('You should have 500.00 ETB'), findsOneWidget);

    await tapInView(tester, find.byKey(const Key('cash-handovers')));
    await tester.tap(find.byKey(const Key('handovers-banked')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('handover-703')), findsNothing);
    await tester.tap(find.byKey(const Key('handover-704')));
    await tester.pumpAndSettle();
    expect(statusOf(tester), 'Banked');
    expect(find.text('FT26287ABC'), findsOneWidget);
    expect(find.byKey(const Key('view-slip')), findsOneWidget);
  });

  testWidgets('the owner is told of cash to confirm, on the cash page and in the inbox, and confirms it', (
    tester,
  ) async {
    await startDesk(tester);
    await openScanner(tester);
    await openCash(tester);
    expect(find.text('1 handover waits for you to confirm'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('messages')));
    await tester.pumpAndSettle();
    await tapInView(tester, find.text('Cash handed to you: 1,000.00 ETB'));
    expect(find.text('Open the handover'), findsOneWidget);
    await tester.tap(find.byKey(const Key('message-open')));
    await tester.pumpAndSettle();
    expect(find.text('From the morning'), findsOneWidget);
    await tapInView(tester, find.byKey(const Key('confirm-handover')));
    expect(find.text('Got 1,000.00 ETB from Demo Receptionist?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm-got-it')));
    await tester.pumpAndSettle();
    expect(find.text('Confirmed.'), findsOneWidget);
    expect(statusOf(tester), 'Confirmed');
    expect(find.byKey(const Key('confirm-handover')), findsNothing);
    expect(find.byKey(const Key('cancel-handover')), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await openCash(tester);
    expect(find.byKey(const Key('handovers-to-confirm')), findsNothing);
  });

  testWidgets('counts say what they took in besides the cash taken', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openCash(tester);
    await bringIntoView(tester, find.byKey(const Key('count-1')));
    expect(find.textContaining('Float 500.00 ETB, paid out 120.00 ETB, handed over 2,000.00 ETB'), findsOneWidget);
  });
}
