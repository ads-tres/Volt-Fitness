import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/time/clock.dart';
import 'package:gym_mobile/staff/fake_front_desk.dart';
import 'package:material_ui/material_ui.dart';

import '../support/desk_driver.dart';
import '../support/test_doubles.dart';

/// Group classes at the desk against its fake, on 14 October at 09:30: Yoga
/// began at 07:00 with Abebe and Hana, Spinning is at 18:00 with Meron, and
/// Zumba at 19:30 is full, with Meron waiting.
void main() {
  Future<void> openClasses(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Group classes'));
    await tester.pumpAndSettle();
  }

  Future<void> openClass(WidgetTester tester, String name) async {
    await openClasses(tester);
    await tapInView(tester, find.text(name));
  }

  Future<void> findToBook(WidgetTester tester, String name) async {
    await tester.tap(find.byKey(const Key('book-member')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('book-search')), name);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
  }

  String places(WidgetTester tester) => tester.widget<Text>(find.byKey(const Key('class-places'))).data!;

  /// The tile of the member called [name], and [what] is on it.
  Finder onTileOf(String name, Finder what) => find.descendant(
    of: find.ancestor(of: find.textContaining(name), matching: find.byType(ListTile)),
    matching: what,
  );

  bool isChosen(WidgetTester tester, String name, String mark) =>
      tester.widget<ChoiceChip>(onTileOf(name, find.widgetWithText(ChoiceChip, mark))).selected;

  testWidgets('the menu opens today\'s classes at the branch, and any other day\'s', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openClasses(tester);
    expect(find.text('Today · Wed, Oct 14'), findsOneWidget);
    expect(find.text('Yoga'), findsOneWidget, reason: 'the one at Bole Branch is left out');
    expect(find.text('2 of 12 booked'), findsOneWidget);
    expect(find.text('Dawit Tesfaye · Bike room'), findsOneWidget);
    expect(find.text('2 of 2 booked · Full · 1 waiting'), findsOneWidget);
    expect(find.text('Cancelled'), findsNothing);

    await tester.tap(find.byKey(const Key('classes-day-after')));
    await tester.pumpAndSettle();
    expect(find.text('Thu, Oct 15'), findsOneWidget);
    expect(find.text('Cancelled'), findsOneWidget);
    await tester.tap(find.text('Yoga'));
    await tester.pumpAndSettle();
    expect(find.text('Cancelled: Sara is ill.'), findsOneWidget);
    expect(find.byKey(const Key('book-member')), findsNothing);
    expect(find.byKey(const Key('cancel-class')), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('classes-day')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('31'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('No classes at this branch this day.'), findsOneWidget);
  });

  testWidgets('once a class has started the desk marks who came, and the rest no-show', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openClass(tester, 'Yoga');
    expect(places(tester), '0 of 2 came');
    expect(find.byKey(const Key('book-member')), findsNothing);
    expect(find.byTooltip('Give up the place'), findsNothing);
    expect(isChosen(tester, 'Abebe Kebede', 'Came'), isFalse);

    await tester.tap(onTileOf('Abebe Kebede', find.text('Came')));
    await tester.pumpAndSettle();
    expect(isChosen(tester, 'Abebe Kebede', 'Came'), isTrue);
    expect(places(tester), '1 of 2 came');

    await tapInView(tester, find.byKey(const Key('mark-rest')));
    expect(isChosen(tester, 'Hana Girma', 'No-show'), isTrue);
    expect(isChosen(tester, 'Abebe Kebede', 'Came'), isTrue, reason: 'already marked');
    expect(find.byKey(const Key('mark-rest')), findsNothing);

    // Hana walks in late.
    await tester.tap(onTileOf('Hana Girma', find.text('Came')));
    await tester.pumpAndSettle();
    expect(places(tester), '2 of 2 came');
  });

  testWidgets('the marks show by themselves when the class starts', (tester) async {
    var now = DateTime(2026, 10, 14, 17, 59);
    await startDesk(
      tester,
      backend: FakeFrontDesk(latency: Duration.zero, now: () => now),
      extraOverrides: [serverClockProvider.overrideWithValue(ServerClock(InMemoryPreferencesStore(), () => now))],
    );
    await openScanner(tester);
    await openClass(tester, 'Spinning');
    expect(find.byKey(const Key('book-member')), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing);

    now = DateTime(2026, 10, 14, 18, 0, 1);
    await tester.pump(const Duration(seconds: 61));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('book-member')), findsNothing);
    expect(find.byType(ChoiceChip), findsNWidgets(2));
  });

  testWidgets('a member whose plan leaves the class out is sold a pass, pays, and is booked', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openClass(tester, 'Spinning');
    expect(places(tester), '1 of 10 booked');
    await findToBook(tester, 'tig');
    await tester.tap(find.byKey(const Key('book-2')));
    await tester.pumpAndSettle();
    expect(find.text('No valid membership or class pass that day includes this class at this branch.'), findsOneWidget);

    await tester.tap(find.byKey(const Key('sell-pass-2')));
    await tester.pumpAndSettle();
    expect(find.text('A class pass for Tigist Haile'), findsOneWidget);
    expect(find.text('1 class · use within 7 days\nEvery class'), findsOneWidget);
    expect(find.text('10 classes · use within 60 days\nOnly Spinning'), findsOneWidget);
    await tapInView(tester, find.byKey(const Key('confirm-sell-pass')));
    expect(find.textContaining('Drop-in sold to Tigist Haile'), findsOneWidget);
    expect(find.text('Up to 250.00 ETB is due'), findsOneWidget);
    await tapInView(tester, find.text('Record payment'));

    // Straight back to the class, with Tigist on it.
    expect(find.text('Tigist Haile is booked.'), findsOneWidget);
    expect(places(tester), '2 of 10 booked');
    await tester.tap(find.text('Tigist Haile'));
    await tester.pumpAndSettle();
    final pass = find.byKey(const Key('class-pass-52'));
    await bringIntoView(tester, pass);
    expect(find.descendant(of: pass, matching: find.text('Drop-in · Active')), findsOneWidget);
    expect(find.descendant(of: pass, matching: find.textContaining('0 of 1 classes left to book')), findsOneWidget);
  });

  testWidgets('a place given up goes to the first waiting, and a full class adds to the waiting list', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openClass(tester, 'Zumba');
    expect(places(tester), '2 of 2 booked · Full · 1 waiting');
    expect(find.text('1. Meron Bekele'), findsOneWidget);

    await tester.tap(onTileOf('Abebe Kebede', find.byTooltip('Give up the place')));
    await tester.pumpAndSettle();
    expect(find.text("Give up Abebe Kebede's place?"), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm-give-up')));
    await tester.pumpAndSettle();
    expect(find.text("Abebe Kebede's place goes to Meron Bekele."), findsOneWidget);
    expect(find.text('Waiting list'), findsNothing);

    await findToBook(tester, 'e');
    await tester.enterText(find.byKey(const Key('book-search')), 'me');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.textContaining('Already in this class'), findsOneWidget);
    expect(find.byKey(const Key('book-4')), findsNothing);
    await tester.enterText(find.byKey(const Key('book-search')), 'abe');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.textContaining('They join the waiting list'), findsOneWidget);
    await tester.tap(find.byKey(const Key('book-1')));
    await tester.pumpAndSettle();
    expect(find.text('Abebe Kebede is on the waiting list.'), findsOneWidget);

    await tapInView(tester, onTileOf('1. Abebe Kebede', find.byTooltip('Take off the list')));
    await tester.tap(find.byKey(const Key('confirm-give-up')));
    await tester.pumpAndSettle();
    expect(find.text('Abebe Kebede is off the waiting list.'), findsOneWidget);

    // The day's list follows.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('2 of 2 booked · Full'), findsOneWidget);
  });

  testWidgets('owners cancel a class still to come, saying why', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openClass(tester, 'Spinning');
    await tapInView(tester, find.byKey(const Key('cancel-class')));
    await tester.tap(find.byKey(const Key('confirm-cancel-class')));
    await tester.pumpAndSettle();
    expect(find.text('The reason field is required.'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('cancel-class-reason')), 'The bikes are being repaired.');
    await tester.tap(find.byKey(const Key('confirm-cancel-class')));
    await tester.pumpAndSettle();
    expect(find.text('Cancelled: The bikes are being repaired.'), findsOneWidget);
    expect(find.text('The class is cancelled.'), findsOneWidget);
    expect(find.byKey(const Key('book-member')), findsNothing);
  });

  testWidgets('a trainer runs their own class, but sells and cancels nothing', (tester) async {
    await startDesk(tester);
    await signInAtDesk(tester, phone: '0911 00 00 04');
    await openClasses(tester);
    expect(find.text('Yoga'), findsNothing);
    await tester.tap(find.text('Spinning'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('cancel-class')), findsNothing);
    await findToBook(tester, 'tig');
    await tester.tap(find.byKey(const Key('book-2')));
    await tester.pumpAndSettle();
    expect(find.textContaining('No valid membership or class pass'), findsOneWidget);
    expect(find.byKey(const Key('sell-pass-2')), findsNothing);
  });

  testWidgets('an accountant sees who came and changes nothing', (tester) async {
    await startDesk(tester);
    await signInAtDesk(tester, phone: '0911 00 00 03');
    await openClass(tester, 'Yoga');
    expect(find.byType(ChoiceChip), findsNothing);
    expect(find.text('Not marked'), findsNWidgets(2));
    expect(find.byKey(const Key('mark-rest')), findsNothing);
  });

  group('class passes on the member page:', () {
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

    testWidgets('one shows its classes left, takes what is owed, and owners cancel it', (tester) async {
      await startDesk(tester);
      await openScanner(tester);
      await openMember(tester, 'Meron Bekele');
      expect(owes(tester), 'Owes 3,050.00 ETB');
      final pass = find.byKey(const Key('class-pass-51'));
      await bringIntoView(tester, pass);
      expect(find.descendant(of: pass, matching: find.textContaining('3 of 5 classes left to book')), findsOneWidget);
      expect(find.descendant(of: pass, matching: find.text('Owes 600.00 ETB')), findsOneWidget);

      await tapInView(tester, pass);
      expect(find.text('2 used · 0 booked'), findsOneWidget);
      await tapInView(tester, find.text('Take payment').last);
      expect(find.text('Up to 600.00 ETB is due'), findsOneWidget);
      await tester.enterText(find.widgetWithText(TextField, 'Amount'), '100');
      await tapInView(tester, find.text('Record payment'));
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
      await tester.pumpAndSettle();
      expect(owes(tester), 'Owes 2,950.00 ETB');

      await tapInView(tester, pass);
      await tapInView(tester, find.byKey(const Key('cancel-pass')));
      await tester.enterText(find.byKey(const Key('cancel-pass-reason')), 'Moved away');
      await tester.tap(find.byKey(const Key('confirm-cancel-pass')));
      await tester.pumpAndSettle();
      expect(find.text('The class pass is cancelled.'), findsOneWidget);
      await bringIntoView(tester, pass);
      expect(find.descendant(of: pass, matching: find.text('5 classes · Cancelled')), findsOneWidget);
      await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
      await tester.pumpAndSettle();
      expect(owes(tester), 'Owes 2,450.00 ETB', reason: 'it owes nothing now');
    });

    testWidgets('one is sold with a promo code or, by owners, a discount; receptionists can\'t', (tester) async {
      await startDesk(tester);
      await openScanner(tester);
      await openMember(tester, 'Hana Girma');
      expect(find.text('Class passes'), findsNothing, reason: 'Hana never bought one');
      await tapInView(tester, find.byKey(const Key('member-page-sell-pass')));
      await tester.tap(find.byKey(const Key('pass-type-2')));
      await tester.pumpAndSettle();
      await bringIntoView(tester, find.byKey(const Key('sell-promo-code')));
      await tester.enterText(find.byKey(const Key('sell-promo-code')), 'NOPE');
      await tapInView(tester, find.byKey(const Key('confirm-sell-pass')));
      expect(find.text("This promo code doesn't exist. Check how it is spelled."), findsOneWidget);
      await bringIntoView(tester, find.byKey(const Key('sell-promo-code')));
      await tester.enterText(find.byKey(const Key('sell-promo-code')), '');
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('sell-discount')), '20%');
      await tester.pumpAndSettle();
      await bringIntoView(tester, find.byKey(const Key('sell-discount-reason')));
      await tester.enterText(find.byKey(const Key('sell-discount-reason')), 'Her birthday');
      await tapInView(tester, find.byKey(const Key('confirm-sell-pass')));
      expect(find.textContaining('5 classes sold to Hana Girma'), findsOneWidget);
      expect(find.text('Up to 800.00 ETB is due'), findsOneWidget);
    });

    testWidgets('a receptionist sells one at its price, with no discount to type', (tester) async {
      await startDesk(tester);
      await signInAtDesk(tester, phone: '0911 00 00 02');
      await tester.tap(find.text('Demo Gym'));
      await tester.pumpAndSettle();
      await openMember(tester, 'Hana Girma');
      await tapInView(tester, find.byKey(const Key('member-page-sell-pass')));
      expect(find.byKey(const Key('sell-promo-code')), findsOneWidget);
      expect(find.byKey(const Key('sell-discount')), findsNothing);
    });
  });
}
