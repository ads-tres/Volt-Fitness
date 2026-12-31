import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_mobile/app/app.dart';
import 'package:gym_mobile/app/router.dart';
import 'package:gym_mobile/features/payments/presentation/payments_page.dart';
import 'package:gym_mobile/l10n/app_localizations_am.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_driver.dart';
import '../support/layout_errors.dart';

/// Walks every screen of the member app in Amharic on a 360 × 780 phone,
/// at normal and at large text, and fails on any text that overflows. A new
/// screen joins the tour here.
void main() {
  final am = AppLocalizationsAm();

  GoRouter router(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(VoltApp))).read(routerProvider);

  Future<void> signIn(WidgetTester tester, String phone) async {
    await tester.enterText(find.byType(TextField), phone);
    await tester.tap(find.text(am.continueButton));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '123456');
    await tester.pumpAndSettle();
  }

  /// Opens [route] and looks at every part of it by scrolling to the end.
  Future<void> visit(WidgetTester tester, LayoutErrors errors, String route, {bool ticking = false}) async {
    errors.screen = route;
    router(tester).go(route);
    if (ticking) {
      await pumpFor(tester);
    } else {
      await tester.pumpAndSettle();
    }
    final scrollable = find.byType(Scrollable);
    if (scrollable.evaluate().isNotEmpty) {
      await tester.drag(scrollable.first, const Offset(0, -3000), warnIfMissed: false);
      if (ticking) {
        await pumpFor(tester);
      } else {
        await tester.pumpAndSettle();
      }
    }
  }

  Future<void> openSheet(WidgetTester tester, LayoutErrors errors, String name, Finder button) async {
    errors.screen = name;
    // In the middle, clear of the tab bar.
    await Scrollable.ensureVisible(tester.element(button), alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    if (sheet.evaluate().isNotEmpty) {
      final scrollable = find.descendant(of: sheet, matching: find.byType(Scrollable));
      if (scrollable.evaluate().isNotEmpty) {
        await tester.drag(scrollable.first, const Offset(0, -2000), warnIfMissed: false);
        await tester.pumpAndSettle();
      }
    }
    // Back, as a sheet can fill the screen at large text.
    if (sheet.evaluate().isNotEmpty) {
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(sheet, findsNothing, reason: '$name closes');
    }
  }

  for (final textScale in [1.0, 1.3]) {
    testWidgets('the welcome and sign-in screens fit in Amharic at ${textScale}x text', (tester) async {
      final errors = LayoutErrors();
      await startApp(tester, onboardingDone: false, language: 'am', textScale: textScale);
      errors.screen = 'welcome';
      while (find.text(am.next).evaluate().isNotEmpty) {
        await tester.tap(find.text(am.next));
        await tester.pumpAndSettle();
      }
      errors.screen = 'login';
      await tester.tap(find.text(am.getStarted));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '0912345678');
      await tester.tap(find.text(am.continueButton));
      await tester.pumpAndSettle();
      errors.screen = 'verify';
      await tester.enterText(find.byType(TextField), '000000');
      await tester.pumpAndSettle();
      errors.expectNoOverflow();
    });

    for (final (who, phone) in [
      ('a member', '0912345678'),
      ('a member whose plan ends soon', '0922222222'),
      ('a member whose plan ended', '0933333333'),
      ('a frozen member', '0944444444'),
      ('a member without a plan', '0955555555'),
      ('a member of two gyms', '0911111111'),
      ('a member who owes on invoices', '0910101010'),
      ('a member with personal training', '0920202020'),
      ('a member who books group classes', '0930303030'),
      ('a member who changed plans', '0940404040'),
      ('a member who pays in parts', '0950505050'),
      ('a member who invited friends', '0960606060'),
      ('a member of a gym with few features', '0970707070'),
      ('a member of a gym with no sign-up page', '0980808080'),
      ('a member of a gym with late fees', '0990909090'),
    ]) {
      testWidgets('every screen fits in Amharic for $who at ${textScale}x text', (tester) async {
        final errors = LayoutErrors();
        await startApp(tester, language: 'am', textScale: textScale);
        await signIn(tester, phone);
        if (phone == '0911111111') {
          errors.screen = 'select gym';
          await tester.pumpAndSettle();
          router(tester).go(AppRoutes.selectGym);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Bole Iron Gym'));
          await tester.pumpAndSettle();
        }
        for (final route in [
          AppRoutes.home,
          AppRoutes.visits,
          AppRoutes.notifications,
          AppRoutes.membership,
          AppRoutes.payments,
          AppRoutes.profile,
          AppRoutes.branches,
          AppRoutes.notificationSettings,
          AppRoutes.devices,
        ]) {
          await visit(tester, errors, route);
        }
        await visit(tester, errors, AppRoutes.qr, ticking: true);

        await visit(tester, errors, AppRoutes.membership);
        if (['0912345678', '0922222222', '0944444444'].contains(phone)) {
          await bringIntoView(tester, find.byKey(const Key('freeze-membership')));
          await openSheet(tester, errors, 'freeze sheet', find.byKey(const Key('freeze-membership')));
        }
        await visit(tester, errors, AppRoutes.profile);
        for (final row in [find.byKey(const Key('language')), find.text(am.calendar)]) {
          await bringIntoView(tester, row);
          await openSheet(tester, errors, '$row sheet', row);
        }

        // Personal training: what is on sale, the training, and asking for a
        // session. Everyone sees the shop.
        await visit(tester, errors, AppRoutes.buyTraining);
        final package = find.text('10 sessions');
        if (package.evaluate().isNotEmpty) await openSheet(tester, errors, 'buy training sheet', package.first);
        // The code alone to share, without a link.
        if (phone == '0980808080') {
          await visit(tester, errors, AppRoutes.refer);
          expect(find.text(am.referShareCode), findsOneWidget);
        }
        // Giving up a class and a session late, for the fee, and the fees
        // before asking for a session.
        if (phone == '0990909090') {
          errors.screen = 'classes with fees';
          router(tester).go(AppRoutes.classes);
          await tester.pumpAndSettle();
          await tapInView(tester, find.descendant(of: find.byKey(const Key('class-708')), matching: find.text(am.classGiveUpShort)));
          errors.screen = 'give up a place late';
          expect(find.byKey(const Key('cancel-fee')), findsOneWidget);
          await tester.tap(find.byKey(const Key('confirm-cancel')));
          await tester.pumpAndSettle();
          expect(find.text(am.cancelledForFee('50 ብር')), findsOneWidget);
          await visit(tester, errors, AppRoutes.classes);
          await visit(tester, errors, AppRoutes.training('608'));
          errors.screen = 'cancel a session late';
          await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
          await tester.pumpAndSettle();
          await tapInView(tester, find.text(am.cancel).first);
          expect(find.byKey(const Key('cancel-fee')), findsOneWidget);
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          await openSheet(tester, errors, 'ask for a session with fees', find.text(am.trainingAsk));
        }
        // Prices to pay at the front desk, and progress to look at.
        if (phone == '0970707070') {
          await visit(tester, errors, AppRoutes.progress);
          errors.screen = 'a plan to pay at the desk';
          router(tester).go(AppRoutes.payments);
          await tester.pumpAndSettle();
          await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
          await tester.pumpAndSettle();
          await tester.tap(find.descendant(of: find.byKey(const Key('plans')), matching: find.text('Monthly')).first);
          await tester.pumpAndSettle();
          expect(find.text(am.payAtDesk), findsOneWidget);
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
        }
        if (phone == '0960606060') {
          await visit(tester, errors, AppRoutes.refer);
          expect(find.byKey(const Key('codes-earned')), findsOneWidget);
          errors.screen = 'copied';
          await Scrollable.ensureVisible(tester.element(find.byKey(const Key('copy-link'))), alignment: 0.5);
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('copy-link')));
          await tester.pumpAndSettle();
          expect(find.text(am.referCopied), findsOneWidget);
        }
        if (phone == '0911111111') {
          errors.screen = 'refer a friend, off';
          router(tester).go(AppRoutes.selectGym);
          await tester.pumpAndSettle();
          await tester.tap(find.text('Kazanchis Fit Club'));
          await tester.pumpAndSettle();
          await visit(tester, errors, AppRoutes.refer);
          expect(find.text(am.referOff('Kazanchis Fit Club')), findsOneWidget);
        }
        if (phone == '0920202020') {
          await visit(tester, errors, AppRoutes.training('601'));
          await openSheet(tester, errors, 'ask for a session sheet', find.text(am.trainingAsk));
          await visit(tester, errors, AppRoutes.progress);
          await openSheet(tester, errors, 'record measurements sheet', find.text(am.progressRecord));
          await visit(tester, errors, AppRoutes.progress);
          await openSheet(tester, errors, 'set a goal sheet', find.text(am.progressSetGoal));
        }

        if (phone == '0930303030') {
          await visit(tester, errors, AppRoutes.classes);
          for (final day in ['2026-10-16', '2026-10-17', '2026-10-18']) {
            errors.screen = 'classes of $day';
            await tapInView(tester, find.byKey(Key('day-$day')));
            await tester.drag(find.byType(ListView).first, const Offset(0, -2000));
            await tester.pumpAndSettle();
          }
          await visit(tester, errors, AppRoutes.buyClassPass);
          await openSheet(tester, errors, 'buy class pass sheet', find.text('10 classes'));
        }

        // Paying in parts: the class pass and the training they pay so.
        if (phone == '0950505050') {
          errors.screen = 'home with a late part';
          router(tester).go(AppRoutes.home);
          await tester.pumpAndSettle();
          await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
          await tester.pumpAndSettle();
          expect(find.textContaining(am.partLateFor('Quarterly')), findsOneWidget);
          await visit(tester, errors, AppRoutes.training('605'));
          errors.screen = 'a class pass paid in parts';
          router(tester).go(AppRoutes.membership);
          await tester.pumpAndSettle();
          await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
          await tester.pumpAndSettle();
          await tester.scrollUntilVisible(
            find.byKey(const Key('class-pass-55')),
            200,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
        }

        // The invoices the gym raised: owed, overdue and part paid, and paid.
        if (phone == '0910101010') {
          for (final id in ['312', '309', '304']) {
            await visit(tester, errors, AppRoutes.invoice(id));
          }
        }

        await visit(tester, errors, AppRoutes.payments);
        // Everyone but a member without a plan has paid for something.
        if (phone != '0955555555') {
          errors.screen = 'receipt';
          await tapInView(
            tester,
            find.descendant(of: find.byKey(const Key('payment-history')), matching: find.byType(PaidRow)).first,
          );
          expect(find.text(am.receiptTitle), findsWidgets);
          await tester.drag(find.byType(Scrollable).first, const Offset(0, -2000));
          await tester.pumpAndSettle();
        }
        errors.expectNoOverflow();
      });
    }

    for (final (who, phone) in [('a paused gym', '0988888888'), ('a gym that left', '0999999999')]) {
      testWidgets('$who fits in Amharic at ${textScale}x text', (tester) async {
      final errors = LayoutErrors();
      await startApp(tester, language: 'am', textScale: textScale);
      await signIn(tester, phone);
      for (final route in [AppRoutes.home, AppRoutes.membership, AppRoutes.payments, AppRoutes.profile]) {
        await visit(tester, errors, route);
      }
      errors.expectNoOverflow();
      });
    }
  }
}
