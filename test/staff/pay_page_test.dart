import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/staff/fake_front_desk.dart';
import 'package:gym_mobile/staff/features/pay/presentation/pay_widgets.dart';
import 'package:material_ui/material_ui.dart';

import '../support/desk_driver.dart';
import '../support/rota_driver.dart';
import '../support/test_doubles.dart';

/// The fake front desk, where someone's pay changed just before it is
/// approved, or the answer to approving it is lost.
final class Meanwhile implements HttpClientAdapter {
  Meanwhile({this.changedTo, this.losesAnswer = false});

  /// What the pay came to since, in the API's words.
  final String? changedTo;
  final bool losesAnswer;
  final fake = FakeFrontDesk(latency: Duration.zero, now: () => testNow);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final changes = options.method == 'POST' && options.path.contains('/staff-pay/');
    if (changes && changedTo != null) {
      return jsonResponse(422, {
        'message': changedTo,
        'errors': {
          'net': [changedTo],
        },
      });
    }
    final answer = await fake.fetch(options, requestStream, cancelFuture);
    if (changes && losesAnswer) {
      throw DioException.connectionError(requestOptions: options, reason: 'Lost on the way');
    }
    return answer;
  }

  @override
  void close({bool force = false}) => fake.close(force: force);
}

/// Staff pay and bank accounts at the desk (the gym platform's ADR 0080 and
/// 0086). It is Wednesday 14 October at the fake, where September waits for
/// the owner.
void main() {
  const accountant = '0911 00 00 03';
  const receptionist = '0911 00 00 02';
  const trainer = '0911 00 00 04';

  Future<void> openSeptember(WidgetTester tester) async {
    await choose(tester, 'Staff pay');
    await tap(tester, key('month-before'));
  }

  Future<void> openPayOf(WidgetTester tester, int staffId) async {
    await openSeptember(tester);
    await seekAndTap(tester, key('pay-$staffId'));
  }

  /// Opens a message in the inbox, and what it is about.
  Future<void> openMessage(WidgetTester tester, String title, String button) async {
    await tap(tester, key('messages'));
    await tester.scrollUntilVisible(find.text(title), 200, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text(title));
    await tester.pumpAndSettle();
    await tap(tester, find.text(title));
    await tap(tester, find.text(button));
  }

  /// The amount beside [label] in [name].
  String amountOf(WidgetTester tester, String name, String label) => tester
      .widgetList<PayRow>(find.descendant(of: key(name), matching: find.byType(PayRow), skipOffstage: false))
      .firstWhere((row) => row.label == label)
      .amount;

  /// What a line of the pay says: its name, its amount and what is under it.
  List<String> line(WidgetTester tester, String kind) {
    final row = tester.widget<PayRow>(find.byKey(Key(kind), skipOffstage: false));
    return [row.label, row.amount, ...row.under];
  }

  testWidgets('My pay lists the months paid, and a payslip line by line', (tester) async {
    await openDeskAt(tester, phone: accountant);
    await choose(tester, 'My pay');
    expect(find.text('None yet'), findsOneWidget);
    expect(key('advance-left'), findsNothing);
    expect(keyLike('payslip-'), findsNWidgets(2));
    expect(find.text('Paid on Oct 1, 2026 · Bank transfer · FT26274ASD'), findsOneWidget);
    await tap(tester, keyLike('payslip-').first);
    expect(find.text('September 2026'), findsOneWidget);
    expect(line(tester, 'line-salary'), ['Salary', '9,000.00 ETB']);
    expect(line(tester, 'line-income_tax'), ['Income tax', '-1,400.00 ETB', 'On 9,000.00 ETB']);
    expect(line(tester, 'line-pension'), ['Pension', '-630.00 ETB', '7% of 9,000.00 ETB']);
    expect(line(tester, 'net'), ['Paid', '6,970.00 ETB']);
    expect(find.text('The gym adds 990.00 ETB to your pension.'), findsOneWidget);
    expect(find.textContaining('a month'), findsOneWidget);
  });

  testWidgets('My pay says what is left of an advance, and names an allowance', (tester) async {
    await openDeskAt(tester, phone: receptionist);
    await choose(tester, 'My pay');
    expect(find.text('You have 2,000.00 ETB of an advance left to give back.'), findsOneWidget);
    expect(keyLike('payslip-'), findsOneWidget, reason: 'September waits, and shows once it is paid');
    await seekAndTap(tester, keyLike('payslip-'));
    expect(line(tester, 'line-allowance'), ['Transport', '600.00 ETB', '600.00 ETB untaxed']);
    expect(line(tester, 'line-repeating_deduction'), ['Uniform', '-200.00 ETB']);
  });

  testWidgets('a bank account is entered with its number typed twice, and waits', (tester) async {
    await openDeskAt(tester, phone: trainer);
    await choose(tester, 'My pay');
    expect(inside('account-refused', find.text("Refused: The name isn't theirs")), findsOneWidget);
    expect(key('remove-account'), findsNothing, reason: 'there is none to remove');
    expect(find.text('Enter account'), findsOneWidget);

    await tap(tester, key('enter-account'));
    expect(isReady(tester, 'account'), isFalse);
    await pick(tester, key('account-bank'), 'Dashen Bank');
    await write(tester, 'account-number', '5012 3456-7890');
    await write(tester, 'account-number-again', '5012 3456 789');
    expect(find.text("The two numbers aren't the same."), findsNothing, reason: 'still typing');
    expect(isReady(tester, 'account'), isFalse);
    await write(tester, 'account-number-again', '501234567899');
    expect(find.text("The two numbers aren't the same."), findsOneWidget);
    await write(tester, 'account-number-again', '501234567890');
    expect(isReady(tester, 'account'), isTrue);
    await tapInView(tester, key('save-account'));

    expect(find.text('Saved. It waits for an owner to confirm it.'), findsOneWidget);
    expect(inside('account-waiting', find.text('501234567890')), findsOneWidget);
    expect(inside('account-waiting', find.text('Dashen Bank · Dawit Tesfaye')), findsOneWidget);
    expect(inside('account-in-use', find.text('None yet')), findsOneWidget);
    expect(key('account-refused'), findsNothing);
  });

  testWidgets('a bank that isn\'t listed is typed, and a refusal stays in the sheet', (tester) async {
    await openDeskAt(tester, phone: trainer);
    await choose(tester, 'My pay');
    await tap(tester, key('enter-account'));
    await pick(tester, key('account-bank'), 'Another bank');
    await write(tester, 'account-number', '12345');
    await write(tester, 'account-number-again', '12345');
    expect(isReady(tester, 'account'), isFalse, reason: 'the bank has no name yet');
    await write(tester, 'account-other-bank', 'Village Savings');
    await tapInView(tester, key('save-account'));
    expect(find.text('An account number has 6 to 24 digits and nothing else.'), findsOneWidget);
    await write(tester, 'account-number', '123456');
    await write(tester, 'account-number-again', '123456');
    await tapInView(tester, key('save-account'));
    expect(inside('account-waiting', find.text('Village Savings · Dawit Tesfaye')), findsOneWidget);
  });

  testWidgets('an account is removed after asking', (tester) async {
    await openDeskAt(tester, phone: receptionist);
    await choose(tester, 'My pay');
    expect(find.text('Change account'), findsOneWidget);
    await tap(tester, key('remove-account'));
    expect(
      find.text('1000123456789 at Commercial Bank of Ethiopia, in the name of Demo Receptionist.'),
      findsOneWidget,
    );
    await tap(tester, key('confirm-remove-account'));
    expect(find.text('Removed.'), findsOneWidget);
    expect(inside('account-in-use', find.text('None yet')), findsOneWidget);
    expect(key('remove-account'), findsNothing);
  });

  testWidgets('an owner\'s own account is used from then on', (tester) async {
    await openDeskAt(tester);
    await choose(tester, 'My pay');
    expect(find.text('Nothing paid yet. A month shows here once it is paid.'), findsOneWidget);
    await tap(tester, key('enter-account'));
    expect(find.text('It is used from now on, instead of the one before.'), findsOneWidget);
    await pick(tester, key('account-bank'), 'Zemen Bank');
    await write(tester, 'account-number', '700800900');
    await write(tester, 'account-number-again', '700800900');
    await tapInView(tester, key('save-account'));
    expect(inside('account-in-use', find.text('700800900')), findsOneWidget);
    expect(key('account-waiting'), findsNothing);
  });

  testWidgets('an owner confirms an account after seeing the one it replaces', (tester) async {
    await openDeskAt(tester);
    await choose(tester, 'Staff pay');
    expect(inside('open-accounts', find.text('1 bank account to confirm')), findsOneWidget);
    await tap(tester, key('open-accounts'));
    expect(inside('account-4', find.text('5012345678011')), findsOneWidget);
    expect(inside('account-4', find.text('01320567890100')), findsOneWidget);
    await tap(tester, key('confirm-4'));
    expect(find.text('Pay Liya Mekonnen to this account?'), findsOneWidget);
    expect(find.text('Now it goes to: 01320567890100 at Awash Bank, in the name of Liya Mekonnen.'), findsOneWidget);
    await tap(tester, key('confirm-account'));
    expect(find.text("Confirmed. Liya Mekonnen's pay goes to it from now on."), findsOneWidget);
    expect(find.text('No bank account waits for you to confirm it.'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(key('open-accounts'), findsNothing);
  });

  testWidgets('refusing an account needs a reason', (tester) async {
    await openDeskAt(tester);
    await choose(tester, 'Staff pay');
    await tap(tester, key('open-accounts'));
    await tap(tester, key('refuse-4'));
    await tester.enterText(key('refusal-note'), "It is someone else's");
    await tester.pumpAndSettle();
    await tap(tester, key('confirm-refusal'));
    expect(find.text('Refused.'), findsOneWidget);
    expect(key('account-4'), findsNothing);
  });

  testWidgets('a month shows how far everyone\'s pay is, and what to look at', (tester) async {
    await openDeskAt(tester);
    await choose(tester, 'Staff pay');
    expect(find.text('October 2026'), findsOneWidget);
    expect(tester.widget<IconButton>(key('month-after')).onPressed, isNull, reason: 'November hasn\'t started');
    await seek(tester, key('pay-6'));
    expect(inside('pay-6', find.text('Over a third off')), findsOneWidget);

    await seekAndTap(tester, key('month-before'));
    expect(amountOf(tester, 'totals', 'People'), '4');
    expect(amountOf(tester, 'totals', 'Approved'), '2 of 4');
    expect(amountOf(tester, 'totals', 'Paid'), '1 of 4');
    expect(amountOf(tester, 'totals', 'Income tax'), '1,400.00 ETB');
    expect(amountOf(tester, 'totals', 'To pay'), '28,070.00 ETB');
    await seek(tester, key('pay-4'));
    expect(inside('pay-4', find.text('Waiting for approval')), findsOneWidget);
    expect(inside('pay-4', find.text('1 to decide')), findsOneWidget);
    expect(inside('pay-4', find.text('6,600.00 ETB')), findsOneWidget);
    await seek(tester, key('not-set'));
    expect(find.text('Demo Owner, Sara Alemu'), findsOneWidget);

    await seekAndTap(tester, key('status-paid'));
    await seek(tester, key('pay-3'));
    expect(keyLike('pay-'), findsOneWidget);
    expect(key('not-set'), findsNothing);
    await seekAndTap(tester, key('status-preparing'));
    expect(find.text("Nobody's pay stands so this month."), findsOneWidget);
    await seekAndTap(tester, key('status-all'));
    await seekAndTap(tester, key('branch-2'));
    expect(find.text("Nobody's pay to show for this month."), findsOneWidget);
  });

  testWidgets('someone\'s month shows what counts and what is only suggested, and is approved', (tester) async {
    await openDeskAt(tester);
    await openPayOf(tester, 4);
    expect(find.text('Trainer · 5,000.00 ETB a month'), findsOneWidget);
    expect(find.textContaining('Sent by Demo Accountant'), findsOneWidget);
    expect(find.text("1 suggestion isn't decided yet, so it doesn't count."), findsOneWidget);
    expect(line(tester, 'line-sessions'), ['Training sessions', '1,600.00 ETB', '8 sessions']);
    await seek(tester, key('suggested-late'));
    expect(line(tester, 'suggested-missed'), ['Missed shifts', '-250.00 ETB', '1 shift, 8 h']);
    expect(line(tester, 'suggested-late'), ['Late or gone early', '-50.00 ETB', '1 time, 20 min', 'Left out']);
    expect(key('mark-paid'), findsNothing);

    await seekAndTap(tester, key('approve-pay'));
    expect(find.text('Approve the pay of Dawit Tesfaye for September 2026'), findsOneWidget);
    expect(find.textContaining('This fixes the amounts, and they can be paid.'), findsOneWidget);
    await tapInView(tester, key('save-approval'));
    expect(find.text('Approved: 6,600.00 ETB for Dawit Tesfaye.'), findsOneWidget);
    expect(find.textContaining('Approved by Demo Owner'), findsOneWidget);
    expect(key('approve-pay'), findsNothing);
    expect(keyLike('suggested-'), findsNothing);
    await seek(tester, key('mark-paid'));
  });

  testWidgets('more than a third off is approved once they agreed in writing', (tester) async {
    await openDeskAt(tester);
    await choose(tester, 'Staff pay');
    await seekAndTap(tester, key('pay-6'));
    expect(line(tester, 'line-deduction'), ['Broken mirror', '-2,500.00 ETB']);
    await seekAndTap(tester, key('approve-pay'));
    expect(find.textContaining("This month isn't over."), findsOneWidget);
    expect(isReady(tester, 'approval'), isFalse);
    await tapInView(tester, key('agreed'));
    expect(isReady(tester, 'approval'), isTrue);
    await tapInView(tester, key('save-approval'));
    expect(find.text('They agreed to it in writing'), findsOneWidget);
  });

  testWidgets('pay that changed meanwhile isn\'t approved, and the page says why', (tester) async {
    const changed = 'The pay changed while you looked at it: it is now 6,350.00 ETB. Check it again.';
    await openDeskAt(tester, backend: Meanwhile(changedTo: changed));
    await openPayOf(tester, 4);
    await seekAndTap(tester, key('approve-pay'));
    await tapInView(tester, key('save-approval'));
    expect(key('save-approval'), findsNothing);
    expect(find.text(changed), findsOneWidget);
    await seek(tester, find.text('Waiting for approval'));
    expect(find.text('Waiting for approval'), findsOneWidget);
  });

  testWidgets('approved although the answer was lost shows as approved', (tester) async {
    await openDeskAt(tester, backend: Meanwhile(losesAnswer: true));
    await openPayOf(tester, 4);
    await seekAndTap(tester, key('approve-pay'));
    await tapInView(tester, key('save-approval'));
    expect(key('save-approval'), findsOneWidget, reason: 'it says there was no answer');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.textContaining('Approved by Demo Owner'), findsOneWidget);
    expect(key('approve-pay'), findsNothing);
  });

  testWidgets('an accountant marks approved pay paid, but approves nothing', (tester) async {
    await openDeskAt(tester, phone: accountant);
    await openPayOf(tester, 4);
    expect(find.text('Waiting for approval'), findsOneWidget);
    expect(key('approve-pay'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(key('open-accounts'), findsNothing, reason: 'owners confirm those');

    await seekAndTap(tester, key('pay-6'));
    expect(line(tester, 'line-carried'), [
      'Changes to the month before',
      '200.00 ETB',
      'August 2026: missed shifts −8 h',
    ]);
    await seekAndTap(tester, key('mark-paid'));
    expect(find.text('Pay Liya Mekonnen for September 2026'), findsOneWidget);
    expect(isReady(tester, 'paid'), isFalse, reason: 'how it was paid is chosen, never guessed');
    await tapInView(tester, find.text('Cash'));
    expect(key('paid-reference'), findsNothing);
    await tapInView(tester, find.text('Bank transfer'));
    await write(tester, 'paid-reference', 'FT26287LIY');
    await tapInView(tester, key('paid-day'));
    await tap(tester, find.text('12'));
    await tap(tester, find.text('OK'));
    await tapInView(tester, key('save-paid'));
    expect(find.text('Marked paid: 7,200.00 ETB to Liya Mekonnen.'), findsOneWidget);
    expect(find.text('Paid on Oct 12, 2026 · Bank transfer · FT26287LIY'), findsOneWidget);
    expect(key('mark-paid'), findsNothing);
  });

  testWidgets('paid in cash it is among what was spent, where it can\'t be voided', (tester) async {
    await openDeskAt(tester);
    await openPayOf(tester, 6);
    await seekAndTap(tester, key('mark-paid'));
    await tapInView(tester, find.text('Cash'));
    await tapInView(tester, key('save-paid'));
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await choose(tester, 'Cash');
    await tapInView(tester, key('cash-spent'));
    expect(inside('expense-503', find.textContaining('Salaries')), findsOneWidget);
    expect(find.textContaining('Liya'), findsNothing, reason: 'an expense names nobody');
    expect(key('void-502'), findsOneWidget);
    expect(key('void-503'), findsNothing, reason: 'it is undone where the pay is');
  });

  testWidgets('messages open the month to approve and the accounts to confirm', (tester) async {
    await openDeskAt(tester);
    await openMessage(tester, 'Staff pay to approve', 'Open staff pay');
    expect(find.text('September 2026'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await openMessage(tester, 'Bank account to confirm', 'Open the bank accounts');
    expect(key('account-4'), findsOneWidget);
  });

  testWidgets('being paid opens the payslip', (tester) async {
    await openDeskAt(tester, phone: receptionist);
    await openMessage(tester, 'Your pay for August 2026', 'Open the payslip');
    expect(line(tester, 'net'), ['Paid', '8,400.00 ETB']);
  });

  testWidgets('a refused account opens My pay', (tester) async {
    await openDeskAt(tester, phone: trainer);
    await openMessage(tester, 'Bank account refused', 'Open my pay');
    expect(key('account-refused'), findsOneWidget);
  });

  testWidgets('a receptionist sees only their own', (tester) async {
    await openDeskAt(tester, phone: receptionist);
    await tap(tester, find.byTooltip('Menu'));
    expect(find.text('My pay', skipOffstage: false), findsOneWidget);
    expect(find.text('Staff pay', skipOffstage: false), findsNothing);
  });

  testWidgets('a gym without staff pay has neither page', (tester) async {
    await openDeskAt(
      tester,
      backend: FakeFrontDesk(latency: Duration.zero, now: () => testNow)..features = {'staff_pay': 'not_included'},
    );
    await tap(tester, find.byTooltip('Menu'));
    expect(find.text('My pay', skipOffstage: false), findsNothing);
    expect(find.text('Staff pay', skipOffstage: false), findsNothing);
  });

  testWidgets('a gym finishing with staff pay approves and pays, but takes no account', (tester) async {
    await openDeskAt(
      tester,
      backend: FakeFrontDesk(latency: Duration.zero, now: () => testNow)..features = {'staff_pay': 'finishing'},
    );
    await choose(tester, 'My pay');
    expect(key('account-in-use'), findsOneWidget);
    expect(key('enter-account'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await openPayOf(tester, 2);
    await seek(tester, key('approve-pay'));
    expect(key('approve-pay'), findsOneWidget);
  });
}
