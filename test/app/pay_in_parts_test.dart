import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_driver.dart';

/// Paying in parts against the fake backend (the gym platform's ADR 0077):
/// `0950 50 50 50` owes 2,600 ETB of Quarterly, 1,300 of it 3 days late;
/// 2,000 ETB of training, half in 4 days; and the last 600 of a class pass.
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

  Future<void> signIn(WidgetTester tester) async {
    await startApp(tester);
    await signInWith(tester, phone: '0950505050');
  }

  Future<void> payInFakeCheckout(WidgetTester tester, String amount) async {
    await tester.pumpAndSettle();
    expect(find.text('Pay with Chapa'), findsOneWidget);
    expect(find.text(amount), findsWidgets);
    await tester.tap(find.text('Pay with telebirr'));
    await pumpFor(tester, const Duration(seconds: 7));
    await tester.pumpAndSettle();
    expect(find.text('Payment received'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
  }

  testWidgets('home shows the late part, and paying it brings the next one', (tester) async {
    await signIn(tester);
    expect(find.text('Late part for Quarterly'), findsOneWidget);
    expect(find.text('1,300.00 ETB'), findsOneWidget);
    expect(find.text('Was due Oct 11'), findsOneWidget);
    expect(find.text('Payment due'), findsNothing, reason: 'its parts say when the rest is due');

    await tester.tap(find.text('Pay'));
    await payInFakeCheckout(tester, '1,300.00 ETB');
    await tester.tap(find.byTooltip('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Next part for 10 sessions'), findsOneWidget);
    expect(find.text('1,000.00 ETB'), findsOneWidget);
    expect(find.text('Due Oct 18'), findsOneWidget);
  });

  testWidgets('Payments shows the parts of a membership, and pays what is due now or all of it', (tester) async {
    await signIn(tester);
    await tester.tap(find.byTooltip('Payments'));
    await tester.pumpAndSettle();
    expect(find.text('Due now'), findsOneWidget);
    expect(find.text('Quarterly · 2,600.00 ETB in all'), findsOneWidget);
    final parts = find.byKey(const Key('agreed-parts'));
    Finder inParts(String text) => find.descendant(of: parts, matching: find.text(text));
    expect(inParts('Sep 11, 2026'), findsOneWidget);
    expect(inParts('Paid'), findsOneWidget);
    expect(inParts('Oct 11, 2026'), findsOneWidget);
    expect(inParts('Late'), findsOneWidget);
    expect(inParts('Nov 10, 2026'), findsOneWidget);
    expect(inParts('Not due yet'), findsOneWidget);
    expect(find.text('Pay 1,300.00 ETB now'), findsOneWidget);

    // Leaving the checkout keeps nothing: the other amount replaces it.
    await tapInView(tester, find.text('Pay 1,300.00 ETB now'));
    expect(find.text('Pay with Chapa'), findsOneWidget);
    await tester.tap(find.byTooltip('Leave'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leave').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back to payments'));
    await tester.pumpAndSettle();
    await tapInView(tester, find.text('Pay all of it: 2,600.00 ETB'));
    await payInFakeCheckout(tester, '2,600.00 ETB');
    await tester.tap(find.byTooltip('Payments'));
    await tester.pumpAndSettle();
    expect(find.text('Due now'), findsNothing);
    expect(parts, findsNothing);
  });

  testWidgets('training pays a part, and then what is left as one', (tester) async {
    await signIn(tester);
    await tester.tap(find.byTooltip('Membership'));
    await tester.pumpAndSettle();
    final training = find.descendant(of: find.byKey(const Key('training')), matching: find.text('10 sessions'));
    await tapInView(tester, training);
    expect(find.text('2,000.00 ETB in all'), findsOneWidget);
    await tapInView(tester, find.text('Pay 1,000.00 ETB now'));
    await payInFakeCheckout(tester, '1,000.00 ETB');

    await tester.tap(find.byTooltip('Membership'));
    await tester.pumpAndSettle();
    if (find.text('Pay now').evaluate().isEmpty) await tapInView(tester, training);
    // On the last part, what is due now is all of it.
    expect(find.textContaining('in all'), findsNothing);
    expect(find.textContaining('Pay all of it'), findsNothing);
    expect(find.text('Pay now'), findsOneWidget);
  });

  testWidgets('a class pass with one part left has one button', (tester) async {
    await signIn(tester);
    await tester.tap(find.byTooltip('Membership'));
    await tester.pumpAndSettle();
    final pass = find.byKey(const Key('class-pass-55'));
    await bringIntoView(tester, pass);
    Finder inPass(Finder finder) => find.descendant(of: pass, matching: finder);
    expect(inPass(find.text('Oct 25, 2026')), findsOneWidget);
    expect(inPass(find.text('600.00 ETB still owed')), findsNothing, reason: 'said once');
    await tapInView(tester, inPass(find.text('Pay now')));
    await payInFakeCheckout(tester, '600.00 ETB');
    await tester.tap(find.byTooltip('Membership'));
    await tester.pumpAndSettle();
    await bringIntoView(tester, pass);
    expect(inPass(find.text('Pay now')), findsNothing);
  });

  testWidgets('a message about a late part opens Payments', (tester) async {
    await signIn(tester);
    await tester.tap(find.byTooltip('Notifications').first);
    await tester.pumpAndSettle();
    await tapInView(tester, find.text('Payment for Quarterly is late'));
    expect(find.text('Quarterly · 2,600.00 ETB in all'), findsOneWidget);
  });
}
