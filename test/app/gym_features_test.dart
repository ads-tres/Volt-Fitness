import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/files/share_file.dart';
import 'package:gym_mobile/core/network/fake_backend.dart';
import 'package:gym_mobile/core/tenant/organization.dart';
import 'package:gym_mobile/core/tenant/selected_organization.dart';
import 'package:gym_mobile/features/payments/presentation/pay_button.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_driver.dart';
import '../support/fake_file_sharer.dart';
import '../support/test_doubles.dart';

/// The member app at a gym without all of the platform (ADR 0081), as
/// `0970 70 70 70` has it: classes with no pass on sale, and measurements to
/// look at. `0980 80 80 80`'s gym has no sign-up page.
void main() {
  Future<void> bringIntoView(WidgetTester tester, Finder finder) async {
    if (finder.evaluate().isEmpty) {
      await tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).first);
    }
    await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
    await tester.pumpAndSettle();
  }

  /// Scrolls the page from top to bottom, so everything on it is built.
  Future<Set<String>> textsOf(WidgetTester tester) async {
    final seen = <String>{};
    for (var step = 0; step < 12; step++) {
      for (final text in tester.widgetList<Text>(find.byType(Text))) {
        seen.add(text.data ?? '');
      }
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
      await tester.pumpAndSettle();
    }
    return seen;
  }

  testWidgets('the Membership tab leaves out training and buying passes, and keeps classes', (tester) async {
    await startApp(tester);
    await signInWith(tester, phone: '0970707070');
    await tester.tap(find.byTooltip('Membership'));
    await tester.pumpAndSettle();
    final texts = await textsOf(tester);

    expect(texts, contains('Group classes'));
    expect(texts, isNot(contains('Personal training')));
    expect(find.byKey(const Key('buy-class-pass')), findsNothing);
  });

  testWidgets('Payments shows prices to pay at the front desk, with no codes or invoices', (tester) async {
    await startApp(tester);
    await signInWith(tester, phone: '0970707070');
    await tester.tap(find.byTooltip('Payments'));
    await tester.pumpAndSettle();
    expect(find.text('Have a promo code?'), findsNothing);
    expect(find.byKey(const Key('member-invoices')), findsNothing);

    await tester.tap(find.descendant(of: find.byKey(const Key('plans')), matching: find.text('Monthly')).first);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('pay-at-desk')), findsOneWidget);
    expect(find.textContaining('Chapa'), findsNothing);
  });

  testWidgets('progress is there to look at, without recording or setting a goal', (tester) async {
    await startApp(tester);
    await signInWith(tester, phone: '0970707070');
    await bringIntoView(tester, find.byKey(const Key('progress-card')));
    await tester.tap(find.byKey(const Key('progress-card')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('latest')), findsOneWidget);
    expect(find.text('Record measurements'), findsNothing);
    expect(find.text('Set a goal'), findsNothing);
  });

  testWidgets('the message choices leave out what the gym does not have', (tester) async {
    await startApp(
      tester,
      extraOverrides: [gymShowsProvider.overrideWith((ref, feature) => feature != GymFeature.classes)],
    );
    await signInWith(tester, phone: '0912345678');
    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    await bringIntoView(tester, find.text('Notifications'));
    await tester.tap(find.text('Notifications'));
    await tester.pumpAndSettle();
    expect(find.text('Personal training'), findsOneWidget);
    expect(find.text('Group classes'), findsNothing);
  });

  testWidgets('what the gym stops using goes once the API refuses it, with the API\'s words', (tester) async {
    final fake = FakeBackend(latency: Duration.zero, now: () => testNow);
    await startApp(tester, backend: fake);
    await signInWith(tester, phone: '0912345678');
    await tester.tap(find.byTooltip('Payments'));
    await tester.pumpAndSettle();
    expect(find.text('Have a promo code?'), findsOneWidget);
    await tester.tap(find.descendant(of: find.byKey(const Key('plans')), matching: find.text('Monthly')).first);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('pay-at-desk')), findsNothing);

    fake.losesFeatures = true;
    await tester.tap(find.byType(PayButton).last);
    await tester.pumpAndSettle();
    expect(find.text("This gym doesn't offer this in the app. Please ask at the gym."), findsOneWidget);
    expect(find.byKey(const Key('pay-at-desk')), findsOneWidget);
    expect(find.text('Have a promo code?'), findsNothing);
  });

  testWidgets('a gym without a sign-up page: the code alone is shared', (tester) async {
    final sharer = FakeFileSharer();
    await startApp(tester, extraOverrides: [fileSharerProvider.overrideWithValue(sharer)]);
    await signInWith(tester, phone: '0980808080');
    await bringIntoView(tester, find.byKey(const Key('refer-card')));
    await tester.tap(find.byKey(const Key('refer-card')));
    await tester.pumpAndSettle();

    await bringIntoView(tester, find.byKey(const Key('share-link')));
    expect(find.text('Have your friend give this code at the front desk when they join.'), findsOneWidget);
    expect(find.byKey(const Key('copy-link')), findsNothing);
    final code = tester.widget<Text>(find.byKey(const Key('invite-code'))).data!;
    await tester.tap(find.text('Share your code'));
    await tester.pumpAndSettle();
    expect(sharer.texts.single, allOf(contains(code), contains('10%'), isNot(contains('http'))));
  });
}
