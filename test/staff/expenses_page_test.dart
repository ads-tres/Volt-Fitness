import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/photos/photo_picker.dart';
import 'package:gym_mobile/staff/features/desk/data/new_member_repository.dart';
import 'package:material_ui/material_ui.dart';

import '../support/desk_driver.dart';
import '../support/fake_photo_picker.dart';

void main() {
  Future<void> openExpenses(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Expenses'));
    await tester.pumpAndSettle();
  }

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).last);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  String spent(WidgetTester tester) => tester.widget<Text>(find.byKey(const Key('expenses-spent'))).data!;

  testWidgets('the owner records rent for the whole gym with a photo of the receipt, and it counts', (tester) async {
    await startDesk(tester, extraOverrides: [photoPickerProvider.overrideWithValue(FakePicker())]);
    await openScanner(tester);
    await openExpenses(tester);
    expect(spent(tester), '1,200.00 ETB');
    expect(find.byKey(const Key('expense-14')), findsNothing, reason: 'voided, so hidden');

    await tester.tap(find.byKey(const Key('record-expense')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('expense-amount')), '30,000');
    await tapVisible(tester, find.byKey(const Key('save-expense')));
    expect(find.text('Choose what it was spent on.'), findsOneWidget);

    await tapVisible(tester, find.byKey(const Key('expense-category-1')));
    await tapVisible(tester, find.text('Bank transfer'));
    await tapVisible(tester, find.byKey(const Key('expense-branch-gym')));
    await tester.enterText(find.byKey(const Key('expense-payee')), 'Bole Properties');
    await tapVisible(tester, find.byKey(const Key('expense-receipt-take')));
    expect(find.text('Receipt: camera.png'), findsOneWidget);
    await tapVisible(tester, find.byKey(const Key('save-expense')));

    expect(find.text('Recorded: 30,000.00 ETB for Rent'), findsOneWidget);
    expect(spent(tester), '31,200.00 ETB');
    expect(find.text('2 expenses'), findsOneWidget);
    final rent = find.byKey(const Key('expense-15'));
    expect(find.descendant(of: rent, matching: find.textContaining('Whole gym')), findsOneWidget);
    expect(find.descendant(of: rent, matching: find.byIcon(Icons.receipt_rounded)), findsOneWidget);
  });

  testWidgets('a void needs a reason, and a voided expense leaves the total', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openExpenses(tester);

    await tester.tap(find.byKey(const Key('expense-13')));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(const Key('expense-void')));
    await tester.tap(find.byKey(const Key('confirm-void')));
    await tester.pumpAndSettle();
    expect(find.text('Say why the expense is voided.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('void-reason')), 'Wrong amount');
    await tester.tap(find.byKey(const Key('confirm-void')));
    await tester.pumpAndSettle();
    expect(find.text('Voided: Wrong amount'), findsOneWidget);
    expect(find.byKey(const Key('expense-void')), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(spent(tester), '0.00 ETB');
    expect(find.text('No expenses in these days.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('expenses-voided')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('expense-13')), findsOneWidget);
    expect(find.byKey(const Key('expense-14')), findsOneWidget);
  });

  testWidgets("last month's rent gets its receipt, and the branch filter leaves the whole gym's out", (tester) async {
    await startDesk(tester, extraOverrides: [photoPickerProvider.overrideWithValue(FakePicker())]);
    await openScanner(tester);
    await openExpenses(tester);

    await tester.tap(find.byKey(const Key('expenses-last-month')));
    await tester.pumpAndSettle();
    expect(spent(tester), '30,000.00 ETB');
    await tester.tap(find.byKey(const Key('expense-11')));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(const Key('expense-add-receipt')));
    expect(find.text('Receipt added'), findsOneWidget);
    expect(find.byKey(const Key('expense-view-receipt')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('expenses-branch-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('expenses-branch-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('expense-11')), findsNothing);
    expect(spent(tester), '0.00 ETB');
  });

  testWidgets('a manager records only for a branch, and a receptionist has no Expenses', (tester) async {
    await startDesk(
      tester,
      extraOverrides: [
        deskRolesProvider.overrideWithValue((
          mayAddMembers: true,
          maySell: true,
          mayFreeze: true,
          mayCancel: true,
          maySeePayments: true,
          maySeeRevenueInsights: true,
          maySeeInsights: true,
          mayCloseCash: true,
          mayCheckCash: true,
          maySeeEveryonesCash: true,
          maySpend: true,
          maySpendForWholeGym: false,
          maySeeProfit: true,
        )),
      ],
    );
    await openScanner(tester);
    await openExpenses(tester);
    await tester.tap(find.byKey(const Key('record-expense')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('expense-branch-1')), findsOneWidget);
    expect(find.byKey(const Key('expense-branch-gym')), findsNothing);
  });

  testWidgets('a repeating expense needs a day from 1 to 28, starts with its next date, and stops', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openExpenses(tester);
    await tester.tap(find.byKey(const Key('expenses-tab-repeating')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('record-expense')), findsNothing);
    expect(find.descendant(of: find.byKey(const Key('repeating-1')), matching: find.textContaining('Every month on day 1')), findsOneWidget);

    await tester.tap(find.byKey(const Key('add-repeating')));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.byKey(const Key('expense-category-3')));
    await tester.enterText(find.byKey(const Key('expense-amount')), '500');
    await tester.enterText(find.byKey(const Key('expense-payee')), 'Water delivery');
    await tester.enterText(find.byKey(const Key('repeating-day')), '31');
    await tapVisible(tester, find.byKey(const Key('save-repeating')));
    expect(find.text('The day of month field must be between 1 and 28.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('repeating-day')), '5');
    await tapVisible(tester, find.byKey(const Key('save-repeating')));
    expect(find.text('Started: 500.00 ETB for Supplies on day 5 each month'), findsOneWidget);
    final water = find.byKey(const Key('repeating-2'));
    expect(find.descendant(of: water, matching: find.textContaining('Next: Nov 5, 2026')), findsOneWidget);

    await tester.tap(find.byKey(const Key('stop-repeating-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirm-stop')));
    await tester.pumpAndSettle();
    expect(find.text('Repeating expense stopped'), findsOneWidget);
    expect(water, findsNothing);
    await tester.tap(find.byKey(const Key('repeating-stopped')));
    await tester.pumpAndSettle();
    expect(find.descendant(of: water, matching: find.textContaining('Stopped')), findsOneWidget);
  });

  testWidgets('the receptionist has no Expenses in the menu', (tester) async {
    await startDesk(tester);
    await signInAtDesk(tester, phone: '0911 00 00 02');
    await tester.tap(find.text('Demo Gym'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    expect(find.text('Cash'), findsOneWidget);
    expect(find.text('Expenses'), findsNothing);
  });
}
