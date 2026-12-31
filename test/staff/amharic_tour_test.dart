import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:gym_mobile/l10n/app_localizations_am.dart';
import 'package:gym_mobile/staff/app/staff_app.dart';
import 'package:gym_mobile/staff/app/staff_router.dart';
import 'package:gym_mobile/staff/fake_front_desk.dart';
import 'package:material_ui/material_ui.dart';

import '../support/desk_driver.dart';
import '../support/rota_driver.dart' show keyLike, seek, seekAndTap;
import '../support/layout_errors.dart';
import '../support/test_doubles.dart';

/// Walks every screen and sheet of the front desk app in Amharic on a
/// 360 × 780 phone, at normal and at large text, and fails on any text that
/// overflows. A new screen joins the tour here.
void main() {
  final am = AppLocalizationsAm();

  GoRouter router(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(StaffApp))).read(staffRouterProvider);

  Future<void> signIn(WidgetTester tester, {String phone = '0911 00 00 01'}) async {
    await tester.enterText(find.byType(TextField).first, phone);
    await tester.enterText(find.byKey(const Key('password')), 'password');
    await tester.tap(find.text(am.deskSignIn));
    await tester.pumpAndSettle();
  }

  Future<void> scrollToEnd(WidgetTester tester, {Finder? within}) async {
    final scrollable = within == null
        ? find.byType(Scrollable)
        : find.descendant(of: within, matching: find.byType(Scrollable));
    if (scrollable.evaluate().isNotEmpty) {
      await tester.drag(scrollable.first, const Offset(0, -3000), warnIfMissed: false);
      await tester.pumpAndSettle();
    }
  }

  Future<void> visit(WidgetTester tester, LayoutErrors errors, String route) async {
    errors.screen = route;
    router(tester).go(route);
    await tester.pumpAndSettle();
    await scrollToEnd(tester);
  }

  /// Closes the sheet or dialog on top, as the phone's back button does.
  Future<void> closeTop(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  /// Opens a sheet or dialog with [button], looks at all of it, and closes it.
  Future<void> peek(WidgetTester tester, LayoutErrors errors, String name, Finder button) async {
    errors.screen = name;
    await tester.ensureVisible(button);
    await tester.pumpAndSettle();
    await tester.tap(button);
    await tester.pumpAndSettle();
    await scrollToEnd(tester, within: find.byType(BottomSheet));
    await closeTop(tester);
  }

  Future<void> search(WidgetTester tester, String text) async {
    router(tester).go(StaffRoutes.desk);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, text);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
  }

  Future<void> scanAndLook(WidgetTester tester, LayoutErrors errors, FakeCamera camera, String name, String code) async {
    errors.screen = name;
    router(tester).go(StaffRoutes.scan);
    await tester.pumpAndSettle();
    camera.show(code);
    await tester.pumpAndSettle();
    final result = find.byKey(const Key('check-in-result'));
    if (result.evaluate().isNotEmpty) {
      await tester.tap(result);
      await tester.pumpAndSettle();
    }
  }

  for (final textScale in [1.0, 1.3]) {
    testWidgets('signing in and choosing a gym and branch fit in Amharic at ${textScale}x text', (tester) async {
      final errors = LayoutErrors()..screen = 'sign in';
      await startDesk(tester, language: 'am', textScale: textScale);
      await tester.enterText(find.byType(TextField).first, '0911 00 00 02');
      await tester.enterText(find.byKey(const Key('password')), 'wrong');
      await tester.tap(find.text(am.deskSignIn));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('password')), 'password');
      errors.screen = 'choose gym';
      await tester.tap(find.text(am.deskSignIn));
      await tester.pumpAndSettle();
      errors.screen = 'choose branch';
      await tester.tap(find.text('Demo Gym'));
      await tester.pumpAndSettle();
      errors.expectNoOverflow();
    });

    testWidgets('scanning, Today, Numbers, the inbox and settings fit in Amharic at ${textScale}x text', (tester) async {
      final errors = LayoutErrors();
      final camera = FakeCamera();
      final fake = FakeFrontDesk(latency: Duration.zero, now: () => testNow);
      await startDesk(tester, camera: camera, backend: fake, language: 'am', textScale: textScale);
      await signIn(tester);
      await tester.tap(find.text('Main Branch'));
      await tester.pumpAndSettle();

      await scanAndLook(tester, errors, camera, 'let in', 'GQ1:01K7Z3M6Q8V2N4R5T9W1X0Y2AB:59275728:4F1A2B3C4D5E6F70');
      await scanAndLook(tester, errors, camera, 'owes', 'GQ1:OWES000000000000000000000:1:00');
      await scanAndLook(tester, errors, camera, 'ended plan', 'GQ1:EXPIRED00000000000000000:1:00');
      fake.noInternet = true;
      await scanAndLook(tester, errors, camera, 'offline', FakeFrontDesk.doorCode(2, testNow));
      fake.noInternet = false;
      for (final route in [StaffRoutes.today, StaffRoutes.numbers, StaffRoutes.inbox, StaffRoutes.notificationSettings]) {
        await visit(tester, errors, route);
      }
      await visit(tester, errors, StaffRoutes.invoices);
      await peek(tester, errors, 'an overdue invoice', find.byKey(const Key('invoice-309')));
      errors.screen = 'invoices: all';
      await tester.tap(find.byKey(const Key('invoices-all')));
      await tester.pumpAndSettle();
      await scrollToEnd(tester);
      await visit(tester, errors, StaffRoutes.cash);
      errors.screen = 'cash: a short count';
      // Away and back, to start from the top again.
      router(tester).go(StaffRoutes.today);
      await tester.pumpAndSettle();
      router(tester).go(StaffRoutes.cash);
      await tester.pumpAndSettle();
      await bringIntoView(tester, find.byKey(const Key('counted-1')));
      await tester.enterText(find.byKey(const Key('counted-1')), '1950');
      await tester.pumpAndSettle();
      await tapInView(tester, find.byKey(const Key('close-cash-1')));
      await scrollToEnd(tester);
      await visit(tester, errors, StaffRoutes.insights);
      for (final tab in [am.insightsTabRenewals, am.insightsTabBusyHours, am.insightsTabMembers]) {
        errors.screen = 'insights: $tab';
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
        await scrollToEnd(tester);
      }
      errors.screen = 'paused banner';
      fake.paused = true;
      await visit(tester, errors, StaffRoutes.today);
      await tester.fling(find.byType(Scrollable).first, const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      fake.paused = false;
      errors.expectNoOverflow();
    });

    testWidgets('group classes and class passes fit in Amharic at ${textScale}x text', (tester) async {
      final errors = LayoutErrors();
      await startDesk(tester, language: 'am', textScale: textScale);
      await signIn(tester);
      await tester.tap(find.text('Main Branch'));
      await tester.pumpAndSettle();

      await visit(tester, errors, StaffRoutes.classes);
      errors.screen = 'classes: a cancelled one';
      router(tester).go(StaffRoutes.classes);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('classes-day-after')));
      await tester.pumpAndSettle();
      await visit(tester, errors, StaffRoutes.groupClass(2151));
      // Yoga has started, with some to mark.
      await visit(tester, errors, StaffRoutes.groupClass(2141));
      await tester.tap(find.text(am.deskClassCame).first);
      await tester.pumpAndSettle();
      // Zumba is full, with a waiting list.
      await visit(tester, errors, StaffRoutes.groupClass(2144));
      // Back to the top, then down the page: what scrolls away is unloaded.
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
      await tester.pumpAndSettle();
      for (final (name, button) in [
        ('book on a full class', find.byKey(const Key('book-member'))),
        ('give up a place', find.byTooltip(am.deskClassGiveUp)),
        ('take off the waiting list', find.byTooltip(am.deskClassTakeOffList)),
        ('cancel a class', find.byKey(const Key('cancel-class'))),
      ]) {
        errors.screen = name;
        if (button.evaluate().isEmpty) {
          await tester.scrollUntilVisible(button, 200, scrollable: find.byType(Scrollable).first);
        }
        await peek(tester, errors, name, button.first);
      }

      errors.screen = 'book a member';
      router(tester).go(StaffRoutes.groupClass(2143));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('book-member')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('book-search')), 'tig');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('book-2')));
      await tester.pumpAndSettle();
      errors.screen = 'sell a class pass';
      await tester.ensureVisible(find.byKey(const Key('sell-pass-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('sell-pass-2')));
      await tester.pumpAndSettle();
      await scrollToEnd(tester, within: find.byType(BottomSheet).last);
      await closeTop(tester);
      await closeTop(tester);

      errors.screen = 'a class pass';
      router(tester).go(StaffRoutes.member(4));
      await tester.pumpAndSettle();
      await bringIntoView(tester, find.byKey(const Key('class-pass-51')));
      await tester.tap(find.byKey(const Key('class-pass-51')));
      await tester.pumpAndSettle();
      await peek(tester, errors, 'cancel a class pass', find.byKey(const Key('cancel-pass')));
      errors.expectNoOverflow();
    });

    testWidgets('personal training and trainers\' hours fit in Amharic at ${textScale}x text', (tester) async {
      final errors = LayoutErrors();
      await startDesk(tester, language: 'am', textScale: textScale);
      await signIn(tester);
      await tester.tap(find.text('Main Branch'));
      await tester.pumpAndSettle();

      Future<void> open(String name, Finder button) async {
        errors.screen = name;
        await bringIntoView(tester, button);
        await tester.tap(button);
        await tester.pumpAndSettle();
      }

      errors.screen = 'training: sessions';
      router(tester).go(StaffRoutes.training);
      await tester.pumpAndSettle();
      // Down the list: what scrolls away is unloaded.
      for (final id in [806, 804, 807, 803]) {
        await bringIntoView(tester, find.byKey(Key('session-$id')));
      }
      for (final (name, button) in [('decline', 'decline-806'), ('mark done', 'done-804'), ('no-show', 'no-show-804')]) {
        router(tester).go(StaffRoutes.today);
        await tester.pumpAndSettle();
        router(tester).go(StaffRoutes.training);
        await tester.pumpAndSettle();
        await open(name, find.byKey(Key(button)));
        await closeTop(tester);
      }
      errors.screen = 'members\' training';
      await tester.tap(find.text(am.deskMembersTraining));
      await tester.pumpAndSettle();

      errors.screen = 'a member\'s training';
      router(tester).go(StaffRoutes.memberTraining(601));
      await tester.pumpAndSettle();
      await open('book a session', find.byKey(const Key('book-session')));
      await scrollToEnd(tester, within: find.byType(BottomSheet));
      await tester.tap(find.byKey(const Key('free-times')), warnIfMissed: false);
      await tester.pumpAndSettle();
      await closeTop(tester);
      for (final id in [806, 805, 804, 803, 802, 801]) {
        await bringIntoView(tester, find.byKey(Key('session-$id')));
      }
      await open('cancel training', find.byKey(const Key('cancel-training')));
      await closeTop(tester);

      errors.screen = 'a member\'s progress on their page';
      router(tester).go(StaffRoutes.member(4));
      await tester.pumpAndSettle();
      await bringIntoView(tester, find.byKey(const Key('member-progress')));
      errors.screen = 'progress';
      router(tester).go(StaffRoutes.memberProgress(4));
      await tester.pumpAndSettle();
      expect(find.text(am.deskProgressWho), findsOneWidget);
      await open('record measurements', find.text(am.progressRecord));
      await tapInView(tester, find.text(am.progressMore));
      await scrollToEnd(tester, within: find.byType(BottomSheet));
      await closeTop(tester);
      await open('set a goal', find.widgetWithText(TextButton, am.progressSetGoal));
      await scrollToEnd(tester, within: find.byType(BottomSheet));
      await closeTop(tester);
      await open('stop a goal', find.text(am.progressStopGoal));
      await closeTop(tester);
      for (final id in [504, 503, 502, 501]) {
        await bringIntoView(tester, find.byKey(Key('measurement-$id')));
      }
      expect(find.text(am.progressRecordedBy('Dawit Tesfaye')), findsWidgets);
      await open('delete a measurement', find.byTooltip(am.progressDelete).last);
      await closeTop(tester);
      errors.screen = 'progress: nothing measured';
      router(tester).go(StaffRoutes.memberProgress(2));
      await tester.pumpAndSettle();
      expect(find.text(am.deskProgressEmpty), findsOneWidget);

      errors.screen = 'sell training';
      router(tester).go(StaffRoutes.member(2));
      await tester.pumpAndSettle();
      await peek(tester, errors, 'sell training', find.byKey(const Key('member-page-sell-training')));

      errors.screen = 'trainer hours';
      router(tester).go(StaffRoutes.trainerHours);
      await tester.pumpAndSettle();
      await open('set hours', find.byKey(const Key('set-hours')));
      await scrollToEnd(tester, within: find.byType(BottomSheet));
      await closeTop(tester);
      await open('remove time off', find.byKey(const Key('remove-time-off-71')));
      await closeTop(tester);
      await open('add time off', find.byKey(const Key('add-time-off')));
      await scrollToEnd(tester, within: find.byType(BottomSheet));
      await closeTop(tester);
      errors.expectNoOverflow();
    });

    testWidgets('cash paid out and handed over fits in Amharic at ${textScale}x text', (tester) async {
      final errors = LayoutErrors();
      await startDesk(tester, language: 'am', textScale: textScale);
      await signIn(tester);
      await tester.tap(find.text('Main Branch'));
      await tester.pumpAndSettle();

      Future<void> openPage(String name, String route) async {
        router(tester).go(StaffRoutes.today);
        await tester.pumpAndSettle();
        errors.screen = name;
        router(tester).go(route);
        await tester.pumpAndSettle();
      }

      await openPage('cash', StaffRoutes.cash);
      expect(find.text(am.cashToConfirm(1)), findsOneWidget);
      await bringIntoView(tester, find.byKey(const Key('pay-1')));
      errors.screen = 'pay from the drawer';
      await tapInView(tester, find.byKey(const Key('pay-1')));
      await tapInView(tester, find.text('Repairs and maintenance'));
      await tester.enterText(find.byKey(const Key('cash-amount')), '9000');
      await tester.pumpAndSettle();
      expect(find.text(am.cashMoreThanHeld), findsOneWidget);
      await scrollToEnd(tester, within: find.byType(BottomSheet));
      await tapInView(tester, find.byKey(const Key('save-expense')));

      await openPage('hand over cash', StaffRoutes.cash);
      await tapInView(tester, find.byKey(const Key('hand-over-1')));
      await scrollToEnd(tester, within: find.byType(BottomSheet));
      await closeTop(tester);
      await tapInView(tester, find.byKey(const Key('hand-over-1')));
      await tapInView(tester, find.text(am.cashToTheBank));
      await tester.enterText(find.byKey(const Key('cash-amount')), '9000');
      await tester.pumpAndSettle();
      await tapInView(tester, find.byKey(const Key('save-handover')));
      await closeTop(tester);

      await openPage('cash spent', StaffRoutes.cashSpent);
      await scrollToEnd(tester);
      errors.screen = 'void an expense';
      await tapInView(tester, find.byKey(const Key('void-502')));
      await closeTop(tester);

      await openPage('handovers', StaffRoutes.cashHandovers);
      for (final id in [702, 701]) {
        await openPage('handover $id', StaffRoutes.cashHandover(id));
        await scrollToEnd(tester);
      }
      await openPage('handover 703', StaffRoutes.cashHandover(703));
      await tapInView(tester, find.byKey(const Key('confirm-handover')));
      await closeTop(tester);
      await tapInView(tester, find.byKey(const Key('cancel-handover')));
      await closeTop(tester);
      errors.expectNoOverflow();
    });

    testWidgets('a receptionist hands cash over in Amharic at ${textScale}x text', (tester) async {
      final errors = LayoutErrors();
      await startDesk(tester, language: 'am', textScale: textScale);
      await signIn(tester, phone: '0911 00 00 02');
      await tester.tap(find.text('Demo Gym'));
      await tester.pumpAndSettle();
      errors.screen = 'cash';
      router(tester).go(StaffRoutes.cash);
      await tester.pumpAndSettle();
      errors.screen = 'hand over cash';
      await tapInView(tester, find.byKey(const Key('hand-over-1')));
      expect(find.text(am.cashRecipientsKnown), findsOneWidget);
      await scrollToEnd(tester, within: find.byType(BottomSheet));
      errors.expectNoOverflow();
    });

    testWidgets('changing plans fits in Amharic at ${textScale}x text', (tester) async {
      final errors = LayoutErrors();
      await startDesk(tester, language: 'am', textScale: textScale);
      await signIn(tester);
      await tester.tap(find.text('Main Branch'));
      await tester.pumpAndSettle();

      Future<void> openChange(int memberId, int membershipId) async {
        router(tester).go(StaffRoutes.today);
        await tester.pumpAndSettle();
        router(tester).go(StaffRoutes.member(memberId));
        await tester.pumpAndSettle();
        await tapInView(tester, find.byKey(const Key('member-page-membership')));
        await tapInView(tester, find.byKey(Key('change-plan-$membershipId')));
      }

      // Still owed on the old plan, and nothing off the new one.
      errors.screen = 'change a plan partly paid';
      await openChange(1, 101);
      await tapInView(tester, find.byKey(const Key('change-to-3')));
      expect(find.text(am.deskChangeStillOwed('Monthly')), findsOneWidget);
      await scrollToEnd(tester, within: find.byType(BottomSheet));
      await closeTop(tester);

      errors.screen = 'change to a cheaper plan';
      await openChange(4, 104);
      await tapInView(tester, find.byKey(const Key('change-to-2')));
      await scrollToEnd(tester, within: find.byType(BottomSheet));
      expect(find.text(am.deskChangePlacesLost), findsOneWidget);
      await tapInView(tester, find.byKey(const Key('save-plan-change')));
      errors.screen = 'give money back';
      await tapInView(tester, find.text(am.paymentMethodTelebirr));
      await tapInView(tester, find.byKey(const Key('save-give-back')));
      await closeTop(tester);
      errors.screen = 'a member who changed plans';
      await bringIntoView(tester, find.byKey(const Key('give-back-104')));
      expect(find.textContaining(am.planChangedTo('Monthly')), findsWidgets);
      await scrollToEnd(tester);
      errors.expectNoOverflow();
    });

    testWidgets('paying in parts fits in Amharic at ${textScale}x text', (tester) async {
      final errors = LayoutErrors();
      await startDesk(tester, language: 'am', textScale: textScale);
      await signIn(tester);
      await tester.tap(find.text('Main Branch'));
      await tester.pumpAndSettle();

      errors.screen = 'checking in with a late part';
      await search(tester, 'Meron');
      await tester.tap(find.text(am.deskCheckIn));
      await tester.pumpAndSettle();
      expect(find.textContaining('5 classes'), findsOneWidget);
      errors.screen = 'payment sheet with parts';
      await tester.tap(find.byKey(const Key('result-take-payment')));
      await tester.pumpAndSettle();
      expect(find.text(am.partLate), findsOneWidget);
      await scrollToEnd(tester, within: find.byType(BottomSheet));

      errors.screen = 'change parts';
      await tapInView(tester, find.byKey(const Key('agree-parts')));
      await tapInView(tester, find.widgetWithText(ChoiceChip, '3'));
      await tester.enterText(find.byKey(const Key('part-amount-1')), '900');
      await tester.pump();
      expect(find.text(am.deskPartsOver('700.00 ብር')), findsOneWidget);
      await tester.enterText(find.byKey(const Key('part-amount-1')), '200');
      await tester.pump();
      await tapInView(tester, find.byKey(const Key('save-parts')));
      expect(find.text(am.deskPartsAgreed(3)), findsOneWidget);

      errors.screen = 'end parts';
      await tapInView(tester, find.byKey(const Key('end-parts')));
      await tester.tap(find.byKey(const Key('confirm-end-parts')));
      await tester.pumpAndSettle();
      errors.expectNoOverflow();
    });

    testWidgets('a receptionist agrees parts in Amharic at ${textScale}x text', (tester) async {
      final errors = LayoutErrors();
      await startDesk(tester, language: 'am', textScale: textScale);
      await signIn(tester, phone: '0911 00 00 02');
      await tester.tap(find.text('Demo Gym'));
      await tester.pumpAndSettle();
      errors.screen = 'a member with a late part';
      router(tester).go(StaffRoutes.member(4));
      await tester.pumpAndSettle();
      await tapInView(tester, find.text(am.deskTakePayment).first);
      await tapInView(tester, find.byKey(const Key('due-classPass-51')));
      expect(find.text(am.deskPartsLateOwners), findsOneWidget);
      await tapInView(tester, find.byKey(const Key('due-training-601')));
      errors.screen = 'agree parts within the limits';
      await tapInView(tester, find.byKey(const Key('agree-parts')));
      expect(find.text(am.deskPartsLimit(3, 30)), findsOneWidget);
      await scrollToEnd(tester, within: find.byType(BottomSheet).last);
      errors.expectNoOverflow();
    });

    testWidgets('the desk shop fits in Amharic at ${textScale}x text', (tester) async {
      final errors = LayoutErrors();
      await startDesk(tester, language: 'am', textScale: textScale);
      await signIn(tester);
      await tester.tap(find.text('Main Branch'));
      await tester.pumpAndSettle();

      Future<void> openPage(String name, String route) async {
        router(tester).go(StaffRoutes.today);
        await tester.pumpAndSettle();
        errors.screen = name;
        router(tester).go(route);
        await tester.pumpAndSettle();
      }

      await openPage('shop sales', StaffRoutes.shop);
      errors.screen = 'sell products';
      await tapInView(tester, find.byKey(const Key('sell-products')));
      for (final id in [1, 2, 2]) {
        await tapInView(tester, find.byKey(Key('product-$id')));
      }
      errors.screen = 'choose who buys';
      await tapInView(tester, find.byKey(const Key('choose-buyer')));
      await tester.enterText(find.byKey(const Key('pick-member-search')), 'hana');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('pick-member-3')));
      await tester.pumpAndSettle();
      errors.screen = 'sell products to a member';
      await tapInView(tester, find.text(am.payTelebirr));
      await tapInView(tester, find.byKey(const Key('save-sale')));
      await tapInView(tester, find.text(am.shopPayLater));
      await tapInView(tester, find.byKey(const Key('save-sale')));
      errors.screen = 'a sale on an invoice';
      await tapInView(tester, find.byKey(const Key('sale-953')));
      await tapInView(tester, find.byKey(const Key('void-sale')));
      await closeTop(tester);
      await openPage('a sale to a walk-in', StaffRoutes.shopSale(951));
      await scrollToEnd(tester);
      await openPage('a voided sale', StaffRoutes.shopSale(952));
      await scrollToEnd(tester);

      await openPage('stock', StaffRoutes.shop);
      await tester.tap(find.text(am.shopStock));
      await tester.pumpAndSettle();
      errors.screen = 'receive a delivery';
      await tapInView(tester, find.byKey(const Key('receive-delivery')));
      await tapInView(tester, find.byKey(const Key('save-delivery')));
      await closeTop(tester);
      errors.screen = 'count stock';
      await tapInView(tester, find.byKey(const Key('count-stock-4')));
      await tester.enterText(find.byKey(const Key('stock-counted')), '9');
      await tester.pumpAndSettle();
      expect(find.text(am.shopCountOver(8)), findsOneWidget);
      await closeTop(tester);
      errors.expectNoOverflow();
    });

    testWidgets('leads and free trials fit in Amharic at ${textScale}x text', (tester) async {
      final errors = LayoutErrors();
      await startDesk(tester, language: 'am', textScale: textScale);
      await signIn(tester);
      await tester.tap(find.text('Main Branch'));
      await tester.pumpAndSettle();

      Future<void> openPage(String name, String route) async {
        errors.screen = name;
        router(tester).go(route);
        await tester.pumpAndSettle();
      }

      await openPage('leads', StaffRoutes.leads);
      for (final filter in ['open', 'trial', 'joined', 'lost', 'due']) {
        errors.screen = 'leads: $filter';
        await tapInView(tester, find.byKey(Key('leads-$filter')));
        await scrollToEnd(tester);
        // Back up to the filters, which are unloaded when they scroll away.
        await tester.drag(find.byType(ListView), const Offset(0, 3000));
        await tester.pumpAndSettle();
      }
      await openPage('leads again', StaffRoutes.today);
      await openPage('leads again', StaffRoutes.leads);
      await peek(tester, errors, 'add a lead', find.byKey(const Key('add-lead')));

      for (final button in ['log-lead', 'start-trial', 'sell-lead-plan', 'follow-up-lead', 'change-lead']) {
        await openPage('a lead', StaffRoutes.today);
        await openPage('a lead', StaffRoutes.lead(902));
        await bringIntoView(tester, find.byKey(Key(button)));
        await peek(tester, errors, button, find.byKey(Key(button)));
      }
      errors.screen = 'mark lost';
      await tapInView(tester, find.byKey(const Key('lose-lead')));
      await closeTop(tester);
      for (final (name, id) in [('on trial', 903), ('joined', 904), ('lost', 905), ('signed up online', 901)]) {
        await openPage('a lead $name', StaffRoutes.today);
        await openPage('a lead $name', StaffRoutes.lead(id));
        await scrollToEnd(tester);
      }

      errors.screen = 'a message about a lead';
      await openPage('inbox', StaffRoutes.inbox);
      await tester.tap(find.text('New online sign-up'));
      await tester.pumpAndSettle();
      expect(find.text(am.leadOpen), findsOneWidget);
      await closeTop(tester);

      errors.screen = 'nobody found in search';
      router(tester).go(StaffRoutes.desk);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'nobody');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text(am.leadAddFromSearch), findsOneWidget);
      errors.expectNoOverflow();
    });

    testWidgets('refer a friend fits in Amharic at ${textScale}x text', (tester) async {
      final errors = LayoutErrors();
      await startDesk(tester, language: 'am', textScale: textScale);
      await signIn(tester);
      await tester.tap(find.text('Main Branch'));
      await tester.pumpAndSettle();

      Future<void> lookForSender(String typed) async {
        await tapInView(tester, find.byKey(const Key('sent-by')));
        expect(find.text(am.deskSentByTitle), findsOneWidget);
        await tester.enterText(find.byKey(const Key('pick-member-search')), typed);
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
      }

      errors.screen = 'add a member with an unknown code';
      await search(tester, 'zzz');
      await tester.tap(find.byKey(const Key('add-member')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('new-member-name')), 'Bethel Alemu');
      await tester.enterText(find.byKey(const Key('new-member-phone')), '0955 000 077');
      await tester.pumpAndSettle();
      await lookForSender('zzzz99');
      await tester.tap(find.byKey(const Key('use-invite-code')));
      await tester.pumpAndSettle();
      expect(find.text(am.deskSentByCode('ZZZZ99')), findsOneWidget);
      await tapInView(tester, find.text(am.newMemberAdd).last);
      await bringIntoView(tester, find.text('No member has this invite code.'));
      await tapInView(tester, find.byKey(const Key('clear-sent-by')));
      await tapInView(tester, find.text(am.newMemberAdd).last);
      errors.screen = 'welcome a member';
      await closeTop(tester);

      errors.screen = 'a new member nobody sent';
      router(tester).go(StaffRoutes.member(15));
      await tester.pumpAndSettle();
      await tapInView(tester, find.byKey(const Key('set-sender')));
      await lookForSender('meron');
      await tester.tap(find.byKey(const Key('pick-member-4')));
      await tester.pumpAndSettle();
      await tapInView(tester, find.byKey(const Key('save-sender')));
      expect(find.text(am.deskSenderSet('Meron Bekele', 'Bethel Alemu')), findsOneWidget);
      await scrollToEnd(tester);

      await visit(tester, errors, StaffRoutes.member(4));
      await bringIntoView(tester, find.byKey(const Key('friends-sent')));
      expect(find.text(am.deskFriendsCounts(2, 0)), findsOneWidget);
      errors.expectNoOverflow();
    });

    testWidgets('fees for cancelling late fit in Amharic at ${textScale}x text', (tester) async {
      final errors = LayoutErrors();
      // 16:30, an hour and a half before Spinning.
      final late = testNow.add(const Duration(hours: 7));
      await startDesk(
        tester,
        language: 'am',
        textScale: textScale,
        backend: FakeFrontDesk(latency: Duration.zero, now: () => late),
      );
      await signIn(tester);
      await tester.tap(find.text('Main Branch'));
      await tester.pumpAndSettle();

      errors.screen = 'what a no-show costs';
      router(tester).go(StaffRoutes.groupClass(2141));
      await tester.pumpAndSettle();
      await bringIntoView(tester, find.byKey(const Key('no-show-fee')));

      errors.screen = 'give up a place late';
      router(tester).go(StaffRoutes.groupClass(2143));
      await tester.pumpAndSettle();
      await tapInView(tester, find.byTooltip(am.deskClassGiveUp));
      expect(find.text(am.deskChargeLateFee('50.00 ብር')), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm-give-up')));
      await tester.pumpAndSettle();
      expect(find.textContaining(am.deskLateFeeCharged('50.00 ብር')), findsOneWidget);

      errors.screen = 'an invoice raised by itself';
      router(tester).go(StaffRoutes.invoices);
      await tester.pumpAndSettle();
      await tapInView(tester, find.byKey(const Key('invoices-all')));
      await tapInView(tester, find.textContaining('Meron Bekele').first);
      expect(find.textContaining(am.deskInvoiceByItself), findsOneWidget);
      await scrollToEnd(tester, within: find.byType(BottomSheet));
      await closeTop(tester);

      errors.screen = 'cancel a session late';
      router(tester).go(StaffRoutes.training);
      await tester.pumpAndSettle();
      await tapInView(tester, find.byKey(const Key('no-show-804')));
      expect(find.textContaining(am.deskSessionNoShowFee), findsOneWidget);
      await closeTop(tester);
      await tapInView(tester, find.byKey(const Key('cancel-session-807')));
      await tester.tap(find.byKey(const Key('charge-fee')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-session-change')));
      await tester.pumpAndSettle();
      expect(find.textContaining(am.deskLateFeeLeftOff('150.00 ብር')), findsOneWidget);
      errors.expectNoOverflow();
    });

    testWidgets('shifts, clocking in and who is in fit in Amharic at ${textScale}x text', (tester) async {
      final errors = LayoutErrors();
      final fake = FakeFrontDesk(latency: Duration.zero, now: () => testNow);
      final camera = FakeCamera();
      await startDesk(tester, camera: camera, language: 'am', textScale: textScale, backend: fake);
      await signIn(tester, phone: '0911 00 00 02');
      await tester.tap(find.text('Demo Gym'));
      await tester.pumpAndSettle();

      errors.screen = 'clock in';
      await tester.tap(find.byKey(const Key('clock')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('clock-code')), '0000');
      await tester.pumpAndSettle();
      await tapInView(tester, find.byKey(const Key('save-clock')));
      await closeTop(tester);

      await visit(tester, errors, StaffRoutes.myShifts);
      await visit(tester, errors, StaffRoutes.today);
      errors.screen = 'my shifts: past';
      router(tester).go(StaffRoutes.myShifts);
      await tester.pumpAndSettle();
      expect(find.text(am.clockIn), findsOneWidget);
      await bringIntoView(tester, find.byKey(const Key('hours-to-check')));
      await tapInView(tester, find.byKey(const Key('shifts-past')));
      await scrollToEnd(tester);
      await visit(tester, errors, StaffRoutes.today);
      errors.screen = 'my shifts from a day';
      router(tester).go(StaffRoutes.myShiftsFrom('2026-10-16'));
      await tester.pumpAndSettle();
      await bringIntoView(tester, find.text(am.shiftChanged));

      errors.screen = 'the clock with scans waiting';
      fake.noInternet = true;
      await scanAndLook(tester, errors, camera, 'the clock with scans waiting', FakeFrontDesk.doorCode(2, testNow));
      expect(find.byKey(const Key('waiting-scans')), findsOneWidget);
      expect(find.byKey(const Key('clock')), findsOneWidget);
      fake.noInternet = false;
      errors.screen = 'clock out';
      await tester.tap(find.byKey(const Key('clock')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('clock-code')), FakeFrontDesk.clockInCode);
      await tester.pumpAndSettle();
      await tapInView(tester, find.byKey(const Key('save-clock')));
      await tester.tap(find.byKey(const Key('clock')));
      await tester.pumpAndSettle();
      expect(find.text(am.clockOut), findsWidgets);
      await closeTop(tester);
      errors.expectNoOverflow();
    });

    testWidgets('an owner choosing where to clock in, and who is late, fit in Amharic at ${textScale}x text', (
      tester,
    ) async {
      final errors = LayoutErrors();
      await startDesk(tester, language: 'am', textScale: textScale);
      await signIn(tester);
      await tester.tap(find.text('Main Branch'));
      await tester.pumpAndSettle();
      await peek(tester, errors, 'clock in at a branch', find.byKey(const Key('clock')));
      await visit(tester, errors, StaffRoutes.staffInNow);
      expect(find.text(am.staffInLate), findsOneWidget);
      errors.expectNoOverflow();
    });

    testWidgets('asking for time off and swapping shifts fit in Amharic at ${textScale}x text', (tester) async {
      final errors = LayoutErrors();
      await startDesk(tester, language: 'am', textScale: textScale);
      await signIn(tester, phone: '0911 00 00 02');
      await tester.tap(find.text('Demo Gym'));
      await tester.pumpAndSettle();

      errors.screen = 'swap a shift';
      router(tester).go(StaffRoutes.myShifts);
      await tester.pumpAndSettle();
      await tapInView(tester, find.byKey(const Key('swap-2002870')));
      await tapInView(tester, find.text(am.swapOffer));
      await tapInView(tester, find.text(am.swapExchange));
      await bringIntoView(tester, find.byKey(const Key('swap-note')));
      await closeTop(tester);
      errors.screen = 'a shift nobody could take';
      await tapInView(tester, find.byKey(const Key('swap-2002890')));
      expect(find.byKey(const Key('swap-nobody')), findsOneWidget);
      await closeTop(tester);
      errors.screen = 'a shift in a swap';
      await bringIntoView(tester, find.byKey(const Key('open-swap-3')));

      errors.screen = 'swaps';
      router(tester).go(StaffRoutes.swaps(99));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('swap-gone')), findsOneWidget);
      for (final name in ['accept-swap-4', 'accept-swap-3', 'decline-swap-3']) {
        errors.screen = name;
        await tapInView(tester, find.byKey(Key(name)));
        await closeTop(tester);
      }

      errors.screen = 'ask for time off';
      await tester.tap(find.byKey(const Key('tab-time-off')));
      await tester.pumpAndSettle();
      await tapInView(tester, find.byKey(const Key('ask-time-off')));
      await tapInView(tester, find.text(am.leaveAnnual));
      await bringIntoView(tester, find.byKey(const Key('ask-time-off-reason')));
      await tapInView(tester, find.byKey(const Key('save-ask-time-off')));
      errors.screen = 'time off asked for';
      expect(find.byKey(const Key('time-off-status')), findsOneWidget);
      await scrollToEnd(tester);
      await tapInView(tester, find.byKey(const Key('withdraw-time-off')));
      await closeTop(tester);
      errors.expectNoOverflow();
    });

    testWidgets('an owner answering requests and setting days of leave fit in Amharic at ${textScale}x text', (
      tester,
    ) async {
      final errors = LayoutErrors();
      await startDesk(tester, language: 'am', textScale: textScale);
      await signIn(tester);
      await tester.tap(find.text('Main Branch'));
      await tester.pumpAndSettle();
      await visit(tester, errors, StaffRoutes.requests);
      await visit(tester, errors, StaffRoutes.swaps());
      errors.screen = 'approve a swap';
      await tapInView(tester, find.byKey(const Key('approve-swap-2')));
      await closeTop(tester);
      await visit(tester, errors, StaffRoutes.timeOffRequest(4));
      expect(find.text(am.timeOffMeans), findsOneWidget);
      for (final name in ['approve-time-off', 'refuse-time-off']) {
        errors.screen = name;
        await tapInView(tester, find.byKey(Key(name)));
        await closeTop(tester);
      }
      await visit(tester, errors, StaffRoutes.leave);
      await peek(tester, errors, 'set days of leave', find.byKey(const Key('set-leave-5')));
      errors.expectNoOverflow();
    });

    testWidgets('the rota and changing it fit in Amharic at ${textScale}x text', (tester) async {
      final errors = LayoutErrors();
      await startDesk(tester, language: 'am', textScale: textScale);
      await signIn(tester);
      await tester.tap(find.text('Main Branch'));
      await tester.pumpAndSettle();
      Finder key(String name) => find.byKey(Key(name));

      errors.screen = StaffRoutes.rota;
      router(tester).go(StaffRoutes.rota);
      await tester.pumpAndSettle();
      expect(find.text(am.rotaWorking), findsOneWidget);
      // The day Liya is off, and another week.
      await tester.tap(key('day-2026-10-17'));
      await tester.pumpAndSettle();
      await scrollToEnd(tester);
      expect(find.text(am.rotaNotWorking), findsOneWidget);

      await visit(tester, errors, StaffRoutes.personWeek(4, '2026-10-14'));
      await visit(tester, errors, StaffRoutes.today);
      await visit(tester, errors, StaffRoutes.personWeek(6, '2026-10-14'));
      await visit(tester, errors, StaffRoutes.today);
      errors.screen = 'a week on the rota';
      router(tester).go(StaffRoutes.personWeek(2, '2026-10-14'));
      await tester.pumpAndSettle();
      errors.screen = 'set a week';
      await seekAndTap(tester, key('set-week'));
      await tapInView(tester, key('add-hours'));
      await bringIntoView(tester, key('week-total'));
      await closeTop(tester);
      errors.screen = 'give time off';
      await seekAndTap(tester, key('add-time-off'));
      await bringIntoView(tester, key('ask-time-off-reason'));
      await closeTop(tester);
      errors.screen = 'change today';
      await seekAndTap(tester, key('change-2026-10-14'));
      await tapInView(tester, key('add-hours'));
      await bringIntoView(tester, key('day-note'));
      await closeTop(tester);
      errors.screen = 'take a shift off the rota';
      await seekAndTap(tester, keyLike('take-off-'));
      await closeTop(tester);
      errors.screen = 'undo a change';
      await seekAndTap(tester, key('undo-2026-10-16'));
      await closeTop(tester);
      await scrollToEnd(tester);

      await visit(tester, errors, StaffRoutes.today);
      errors.screen = 'a missed shift';
      router(tester).go(StaffRoutes.personWeek(2, '2026-10-08'));
      await tester.pumpAndSettle();
      await seekAndTap(tester, keyLike('record-'));
      await bringIntoView(tester, key('time-reason'));
      await closeTop(tester);
      await scrollToEnd(tester);
      errors.expectNoOverflow();
    });

    testWidgets('hours worked and correcting times fit in Amharic at ${textScale}x text', (tester) async {
      final errors = LayoutErrors();
      await startDesk(tester, language: 'am', textScale: textScale);
      await signIn(tester);
      await tester.tap(find.text('Main Branch'));
      await tester.pumpAndSettle();
      Finder key(String name) => find.byKey(Key(name));

      await visit(tester, errors, StaffRoutes.staffHours);
      expect(find.text(am.hoursNone), findsOneWidget);
      errors.screen = 'times to check';
      router(tester).go(StaffRoutes.staffTimes(month: '2026-10-01', status: 'to_check'));
      await tester.pumpAndSettle();
      final times = find.byWidgetPredicate(
        (widget) =>
            widget is ListTile &&
            widget.key is ValueKey<String> &&
            (widget.key! as ValueKey<String>).value.startsWith('time-'),
      );
      await seekAndTap(tester, times);
      expect(find.text(am.timesCheckUnknown), findsOneWidget);
      errors.screen = 'correct a time';
      await tester.tap(key('correct-time'));
      await tester.pumpAndSettle();
      await tapInView(tester, key('time-out'));
      await closeTop(tester);
      await bringIntoView(tester, key('time-reason'));
      await closeTop(tester);
      errors.screen = 'remove a time';
      await seekAndTap(tester, find.text('Demo Receptionist'));
      await tester.tap(key('remove-time'));
      await tester.pumpAndSettle();
      await closeTop(tester);
      for (final filter in ['stillIn', 'byHand', 'removed', 'all']) {
        errors.screen = 'times $filter';
        await seekAndTap(tester, key('times-$filter'));
        expect(times, findsWidgets);
        await seekAndTap(tester, times);
        await scrollToEnd(tester, within: find.byType(BottomSheet));
        await closeTop(tester);
      }
      errors.screen = 'record a time';
      await seekAndTap(tester, key('record-time'));
      await bringIntoView(tester, key('time-reason'));
      await closeTop(tester);
      errors.expectNoOverflow();
    });

    testWidgets('approving and paying staff fit in Amharic at ${textScale}x text', (tester) async {
      final errors = LayoutErrors();
      await startDesk(tester, language: 'am', textScale: textScale);
      await signIn(tester);
      await tester.tap(find.text('Main Branch'));
      await tester.pumpAndSettle();
      Finder key(String name) => find.byKey(Key(name));

      await visit(tester, errors, StaffRoutes.staffPay);
      await seek(tester, find.text(am.staffPayNotSet));
      await visit(tester, errors, StaffRoutes.today);
      await visit(tester, errors, StaffRoutes.staffPayIn('2026-09'));
      for (final staffId in [2, 3, 4, 6]) {
        await visit(tester, errors, StaffRoutes.personPay(staffId, '2026-09'));
      }
      errors.screen = 'mark paid';
      await seekAndTap(tester, key('mark-paid'));
      await tapInView(tester, find.text(am.paymentMethodBankTransfer));
      await bringIntoView(tester, key('paid-reference'));
      await bringIntoView(tester, key('save-paid'));
      await closeTop(tester);
      errors.screen = 'approve over a third off';
      router(tester).go(StaffRoutes.personPay(6, '2026-10'));
      await tester.pumpAndSettle();
      await seekAndTap(tester, key('approve-pay'));
      await tapInView(tester, find.text(am.staffPayAgreed));
      await bringIntoView(tester, key('save-approval'));
      await closeTop(tester);

      await visit(tester, errors, StaffRoutes.payAccounts);
      for (final button in ['confirm-4', 'refuse-4']) {
        errors.screen = button;
        await seekAndTap(tester, key(button));
        await closeTop(tester);
      }
      errors.expectNoOverflow();
    });

    testWidgets('my pay and my bank account fit in Amharic at ${textScale}x text', (tester) async {
      final errors = LayoutErrors();
      await startDesk(tester, language: 'am', textScale: textScale);
      await signIn(tester, phone: '0911 00 00 06');
      if (find.text('Main Branch').evaluate().isNotEmpty) await tester.tap(find.text('Main Branch'));
      await tester.pumpAndSettle();
      Finder key(String name) => find.byKey(Key(name));

      errors.screen = StaffRoutes.myPay;
      router(tester).go(StaffRoutes.myPay);
      await tester.pumpAndSettle();
      expect(find.text(am.payAccountWaiting), findsOneWidget);
      errors.screen = 'remove an account';
      await seekAndTap(tester, key('remove-account'));
      await closeTop(tester);
      errors.screen = 'enter an account';
      await seekAndTap(tester, key('enter-account'));
      for (final field in ['account-number', 'account-number-again']) {
        await bringIntoView(tester, key(field));
        await tester.enterText(key(field), field == 'account-number' ? '100020003000' : '100020003001');
        await tester.pumpAndSettle();
      }
      expect(find.text(am.payAccountNotTheSame), findsOneWidget);
      await bringIntoView(tester, key('save-account'));
      await closeTop(tester);
      errors.screen = 'a payslip';
      await seekAndTap(tester, keyLike('payslip-'));
      await scrollToEnd(tester);
      expect(find.text(am.payslipPrint), findsOneWidget);
      errors.expectNoOverflow();
    });

    testWidgets('a gym with fewer features fits in Amharic at ${textScale}x text', (tester) async {
      final errors = LayoutErrors();
      // With shifts, for a trainer who then asks for time off.
      final fake = FakeFrontDesk(latency: Duration.zero, now: () => testNow)
        ..fewerFeatures = true
        ..features = {'shifts': 'included'};
      await startDesk(tester, language: 'am', textScale: textScale, backend: fake);
      await signIn(tester, phone: '0911 00 00 04');
      if (find.text('Main Branch').evaluate().isNotEmpty) {
        await tester.tap(find.text('Main Branch').first);
        await tester.pumpAndSettle();
      }
      errors.screen = 'the menu';
      await tester.tap(find.byTooltip(am.deskMenu));
      await tester.pumpAndSettle();
      expect(find.text(am.deskFewerFeaturesDemo), findsOneWidget);
      await closeTop(tester);
      await visit(tester, errors, StaffRoutes.trainerHours);
      expect(find.text(am.deskTimeOffAsk), findsOneWidget);
      await visit(tester, errors, StaffRoutes.memberProgress(4));
      await visit(tester, errors, StaffRoutes.numbers);
      errors.expectNoOverflow();
    });

    testWidgets('search, the member page and every member sheet fit in Amharic at ${textScale}x text', (tester) async {
      final errors = LayoutErrors();
      await startDesk(tester, language: 'am', textScale: textScale);
      await signIn(tester);
      await tester.tap(find.text('Main Branch'));
      await tester.pumpAndSettle();

      errors.screen = 'desk search';
      await search(tester, 'a');
      await search(tester, 'zzz');
      await peek(tester, errors, 'add member', find.byKey(const Key('add-member')));
      await search(tester, 'abe');
      await peek(tester, errors, 'take payment', find.byKey(const Key('take-payment-1')));
      await peek(tester, errors, 'sell a plan', find.byKey(const Key('sell-plan-1')));
      await peek(tester, errors, 'membership', find.byKey(const Key('membership-1')));
      await peek(tester, errors, 'photo', find.byKey(const Key('member-photo-1')));

      errors.screen = 'freeze';
      await tester.ensureVisible(find.byKey(const Key('membership-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('membership-1')));
      await tester.pumpAndSettle();
      await peek(tester, errors, 'freeze form', find.byKey(const Key('freeze-101')));
      await closeTop(tester);
      errors.screen = 'cancel dialog';
      await tester.ensureVisible(find.byKey(const Key('membership-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('membership-1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('cancel-101')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-cancel')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(am.deskKeepMembership));
      await tester.pumpAndSettle();
      await closeTop(tester);

      for (final id in [1, 2, 3, 4, 5]) {
        await visit(tester, errors, StaffRoutes.member(id));
      }
      await visit(tester, errors, StaffRoutes.member(1));
      await peek(tester, errors, 'edit', find.byKey(const Key('edit-member')));

      router(tester).go(StaffRoutes.member(4));
      await tester.pumpAndSettle();
      await peek(tester, errors, 'pay for one of five things', find.byKey(const Key('member-page-pay')));
      errors.screen = 'raise an invoice';
      await tester.ensureVisible(find.byKey(const Key('member-page-invoice')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('member-page-invoice')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('charge-1')));
      await tester.tap(find.byKey(const Key('add-line')));
      await tester.pumpAndSettle();
      await scrollToEnd(tester, within: find.byType(BottomSheet));
      await tester.tap(find.text(am.deskRaiseInvoice).last);
      await tester.pumpAndSettle();
      await closeTop(tester);
      errors.screen = 'cancel an invoice';
      await tester.scrollUntilVisible(find.byKey(const Key('invoice-312')), 200, scrollable: find.byType(Scrollable).first);
      await Scrollable.ensureVisible(tester.element(find.byKey(const Key('invoice-312'))), alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('invoice-312')));
      await tester.pumpAndSettle();
      await peek(tester, errors, 'cancel invoice dialog', find.byKey(const Key('cancel-invoice')));
      errors.expectNoOverflow();
    });
  }
}
