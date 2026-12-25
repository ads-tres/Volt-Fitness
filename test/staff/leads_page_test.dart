import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/design/tokens.dart';
import 'package:gym_mobile/staff/fake_front_desk.dart';
import 'package:material_ui/material_ui.dart';

import '../support/desk_driver.dart';
import '../support/test_doubles.dart';

/// Leads at the desk against its fake, on Wednesday 14 October at 09:30.
/// Selamawit signed up online and Rahel's free trial was yesterday, both to
/// follow up today. Yared is to be called tomorrow, and Kaleb is lost.
void main() {
  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
  }

  Future<void> openLeads(WidgetTester tester) async {
    await openMenu(tester);
    await tester.tap(find.text('Leads'));
    await tester.pumpAndSettle();
  }

  /// Signs in as someone at Demo Gym's Main Branch who isn't its owner.
  Future<void> openDeskAs(WidgetTester tester, String phone) async {
    await signInAtDesk(tester, phone: phone);
    for (final choice in ['Demo Gym', 'Main Branch']) {
      if (find.text(choice).evaluate().isNotEmpty) {
        await tester.tap(find.text(choice).first);
        await tester.pumpAndSettle();
      }
    }
  }

  Future<void> search(WidgetTester tester, String text) async {
    await tester.enterText(find.byKey(const Key('search-leads')), text);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
  }

  Future<void> openLead(WidgetTester tester, String name) async {
    await search(tester, name);
    await tester.tap(find.text(name).last);
    await tester.pumpAndSettle();
  }

  Finder lead(int id) => find.byKey(Key('lead-$id'));

  /// Types in a field, and lets it scroll into view.
  Future<void> type(WidgetTester tester, String key, String text) async {
    await tester.enterText(find.byKey(Key(key)), text);
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) => tapInView(tester, find.byKey(const Key('save-lead')));

  /// Back to the top of the page.
  Future<void> scrollUp(WidgetTester tester) async {
    await tester.drag(find.byType(ListView).last, const Offset(0, 4000));
    await tester.pumpAndSettle();
  }

  String statusOf(WidgetTester tester) => tester.widget<Text>(find.byKey(const Key('lead-status'))).data!;

  testWidgets('it opens on those to follow up today; the others and a search are one tap away', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openLeads(tester);
    expect(lead(901), findsOneWidget);
    expect(lead(903), findsOneWidget);
    expect(lead(902), findsNothing, reason: 'to call tomorrow');
    expect(find.text('New · Online sign-up · Main Branch'), findsOneWidget);
    expect(find.text('Group classes in the evening'), findsOneWidget);
    final due = tester.widget<Text>(find.text('Follow up on Wed, Oct 14').first);
    expect(due.style?.color, AppColors.danger);

    await tapInView(tester, find.byKey(const Key('leads-open')));
    final tomorrow = tester.widget<Text>(find.text('Follow up on Thu, Oct 15'));
    expect(tomorrow.style?.color, isNot(AppColors.danger));
    expect(find.text('Assigned to Demo Receptionist'), findsOneWidget);

    await tapInView(tester, find.byKey(const Key('leads-lost')));
    expect(lead(905), findsOneWidget);
    expect(lead(901), findsNothing);

    await search(tester, 'yared');
    expect(lead(902), findsOneWidget, reason: 'a search looks through every lead');
    expect(tester.widget<ChoiceChip>(find.byKey(const Key('leads-lost'))).selected, isFalse);
    await search(tester, 'nobody');
    expect(find.text('No leads here.'), findsOneWidget);

    await tapInView(tester, find.byKey(const Key('leads-due')));
    expect(lead(901), findsOneWidget);
    expect(find.text('nobody'), findsNothing, reason: 'the search is cleared');
  });

  testWidgets('a call is logged with the next day, and the lead leaves today\'s list', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openLeads(tester);
    await tester.tap(find.text('Selamawit Girma'));
    await tester.pumpAndSettle();
    expect(statusOf(tester), 'New');
    expect(find.text('Oct 14, 2026'), findsOneWidget, reason: 'nobody added them: they signed up online');

    await tapInView(tester, find.byKey(const Key('log-lead')));
    expect(find.text('Leave it empty to keep Wed, Oct 14.'), findsOneWidget);
    await save(tester);
    expect(find.text('The body field is required.'), findsOneWidget);
    await type(tester, 'lead-note', 'Will come on Friday');
    await tapInView(tester, find.byKey(const Key('lead-follow-up')));
    await tester.tap(find.text('16'));
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    await save(tester);

    expect(find.text('Logged.'), findsOneWidget);
    await scrollUp(tester);
    expect(statusOf(tester), 'Contacted');
    expect(find.text('Fri, Oct 16'), findsOneWidget);
    await bringIntoView(tester, find.text('Will come on Friday'));
    expect(find.textContaining('Call · Oct 14, 2026'), findsOneWidget);
    expect(find.textContaining('Signed up online · Oct 14, 2026'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(lead(901), findsNothing);
    expect(lead(903), findsOneWidget);
  });

  testWidgets('adding a lead opens their page; the same phone again is added to it', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openLeads(tester);

    Future<void> add(String name, String interest) async {
      await tester.tap(find.byKey(const Key('add-lead')));
      await tester.pumpAndSettle();
      await type(tester, 'lead-name', name);
      await type(tester, 'lead-phone', '0922 33 44 55');
      await type(tester, 'lead-interest', interest);
      await tapInView(tester, find.text('Phone call'));
      await save(tester);
    }

    await add('Biruk Tadesse', 'Swimming');
    expect(find.text('Lead added.'), findsOneWidget);
    expect(statusOf(tester), 'New');
    expect(find.text('Oct 14, 2026 by Demo Owner'), findsOneWidget);
    expect(find.text('Main Branch'), findsOneWidget, reason: "the desk's branch unless another is chosen");
    await tester.pageBack();
    await tester.pumpAndSettle();

    await add('Biruk', 'Swimming, with a friend');
    expect(
      find.text('Biruk Tadesse already had a lead with this phone. It was added to their history.'),
      findsOneWidget,
    );
    await bringIntoView(tester, find.text('Asked again: Phone call. Swimming, with a friend'));
  });

  testWidgets('what the API refuses shows on its field', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openLeads(tester);
    await tester.tap(find.byKey(const Key('add-lead')));
    await tester.pumpAndSettle();
    await type(tester, 'lead-phone', '0944 56 78 90');
    await save(tester);
    expect(find.text('The full name field is required.'), findsOneWidget);
    await type(tester, 'lead-name', 'Meron');
    await save(tester);
    expect(find.text('Meron Bekele is already a member with a membership now.'), findsOneWidget);
  });

  testWidgets('someone not found in search is added as a lead with what was typed', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await tester.tap(find.text('Desk'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, '0922334455');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    await tapInView(tester, find.text('Only asking about joining? Add a lead.'));
    expect(tester.widget<TextField>(find.byKey(const Key('lead-phone'))).controller!.text, '0922334455');
    await type(tester, 'lead-name', 'Biruk Tadesse');
    await tapInView(tester, find.text('Not sure yet'));
    await save(tester);
    expect(statusOf(tester), 'New');
    expect(find.text('Not sure yet'), findsOneWidget);
  });

  testWidgets('a free trial makes them a member, once', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openLeads(tester);
    await openLead(tester, 'Yared Mekonnen');
    await tapInView(tester, find.byKey(const Key('start-trial')));
    expect(find.text('A free trial for Yared Mekonnen'), findsOneWidget);
    expect(find.text('Trial day'), findsOneWidget);
    expect(find.text('1 day'), findsOneWidget);
    await save(tester);
    expect(find.text('Yared Mekonnen is on trial from today at Main Branch.'), findsOneWidget);
    await scrollUp(tester);
    expect(statusOf(tester), 'On trial');
    expect(find.byKey(const Key('start-trial')), findsNothing);
    expect(find.byKey(const Key('sell-lead-plan')), findsNothing);

    await tapInView(tester, find.byKey(const Key('lead-member')));
    expect(find.textContaining('Trial day'), findsWidgets);
  });

  testWidgets('a lead is registered with what is known, buys a plan and has joined', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openLeads(tester);
    await openLead(tester, 'Yared Mekonnen');
    await tapInView(tester, find.byKey(const Key('sell-lead-plan')));
    expect(tester.widget<TextField>(find.byKey(const Key('new-member-name'))).controller!.text, 'Yared Mekonnen');
    expect(tester.widget<TextField>(find.byKey(const Key('new-member-phone'))).controller!.text, '0955000002');
    await tapInView(tester, find.widgetWithText(FilledButton, 'Add member'));
    await tester.tap(find.text('Sell a plan'));
    await tester.pumpAndSettle();
    expect(find.text('Trial day'), findsNothing, reason: 'trials are never sold');
    await tapInView(tester, find.widgetWithText(FilledButton, 'Sell plan'));
    // The payment can wait.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(statusOf(tester), 'Joined');
    expect(find.byKey(const Key('log-lead')), findsNothing);
    expect(find.byKey(const Key('lose-lead')), findsNothing);
    await bringIntoView(tester, find.text('Bought Monthly.'));
  });

  testWidgets('on a slow network, a lead who is a member already opens their page instead of a new form', (
    tester,
  ) async {
    const latency = Duration(seconds: 2);
    await startDesk(
      tester,
      backend: FakeFrontDesk(latency: latency, now: () => testNow),
    );
    Future<void> wait() async {
      for (var second = 0; second < 5; second++) {
        await tester.pump(const Duration(seconds: 1));
      }
      await tester.pumpAndSettle();
    }

    await tester.enterText(find.byType(TextField).first, '0911 00 00 01');
    await tester.enterText(find.byKey(const Key('password')), 'password');
    await tester.tap(find.text('Sign in'));
    await wait();
    await tester.tap(find.text('Main Branch'));
    await wait();
    await openMenu(tester);
    await tester.tap(find.text('Leads'));
    await wait();
    // Tigist's plan has ended, and they ask again.
    await tester.tap(find.byKey(const Key('add-lead')));
    await tester.pump(const Duration(seconds: 1));
    await type(tester, 'lead-name', 'Tigist');
    await type(tester, 'lead-phone', '0922 34 56 78');
    await tapInView(tester, find.byKey(const Key('save-lead')));
    await wait();
    expect(statusOf(tester), 'New');
    await wait();
    await tapInView(tester, find.byKey(const Key('sell-lead-plan')));
    await wait();
    expect(find.byKey(const Key('new-member-name')), findsNothing);
    expect(find.text('Tigist Haile'), findsWidgets);
    expect(find.text('Sell a plan'), findsOneWidget);
  });

  testWidgets('someone back after their trial buys on their member page', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openLeads(tester);
    await tester.tap(find.text('Rahel Assefa'));
    await tester.pumpAndSettle();
    expect(find.text('Meron Bekele'), findsOneWidget, reason: 'who sent them');
    expect(find.byKey(const Key('start-trial')), findsNothing, reason: 'they had one');
    await tapInView(tester, find.byKey(const Key('lead-member')));
    await tapInView(tester, find.text('Sell a plan'));
    await tapInView(tester, find.widgetWithText(FilledButton, 'Sell plan'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await scrollUp(tester);
    expect(statusOf(tester), 'Joined');
  });

  testWidgets('a lead is marked lost with why, and reopened', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openLeads(tester);
    await openLead(tester, 'Yared Mekonnen');
    await tapInView(tester, find.byKey(const Key('lose-lead')));
    expect(find.text('Mark Yared Mekonnen lost?'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('lose-lead-reason')), 'Joined another gym');
    await tester.tap(find.byKey(const Key('confirm-lose-lead')));
    await tester.pumpAndSettle();
    await scrollUp(tester);
    expect(statusOf(tester), 'Lost');
    expect(find.text('Joined another gym'), findsWidgets);
    expect(find.byKey(const Key('log-lead')), findsNothing);

    await tapInView(tester, find.byKey(const Key('reopen-lead')));
    await scrollUp(tester);
    expect(statusOf(tester), 'Contacted');
  });

  testWidgets('an owner gives a lead to someone, and changes the details', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openLeads(tester);
    await openLead(tester, 'Selamawit Girma');
    await tapInView(tester, find.byKey(const Key('follow-up-lead')));
    await tapInView(tester, find.widgetWithText(ChoiceChip, 'Demo Receptionist'));
    await tapInView(tester, find.byTooltip('No day set'));
    await save(tester);
    expect(find.text('Follow-up saved.'), findsOneWidget);
    await scrollUp(tester);
    expect(find.text('Demo Receptionist'), findsOneWidget);
    expect(find.text('No day set'), findsOneWidget);

    await tapInView(tester, find.byKey(const Key('change-lead')));
    expect(find.byKey(const Key('lead-phone')), findsNothing);
    expect(
      find.widgetWithText(ChoiceChip, 'Online sign-up'),
      findsOneWidget,
      reason: 'theirs, which staff can\'t pick',
    );
    await type(tester, 'lead-interest', 'Evening Zumba');
    await tapInView(tester, find.widgetWithText(ChoiceChip, 'Bole Branch'));
    await save(tester);
    await scrollUp(tester);
    expect(find.text('Evening Zumba'), findsOneWidget);
    expect(find.text('Bole Branch'), findsOneWidget);
  });

  testWidgets('a receptionist sets the day, not who follows up', (tester) async {
    await startDesk(tester);
    await openDeskAs(tester, '0911 00 00 02');
    await openLeads(tester);
    await openLead(tester, 'Yared Mekonnen');
    await tapInView(tester, find.byKey(const Key('follow-up-lead')));
    expect(find.byKey(const Key('lead-follow-up')), findsOneWidget);
    expect(find.byType(ChoiceChip), findsNothing);
    await save(tester);
    expect(find.text('Follow-up saved.'), findsOneWidget);
    await scrollUp(tester);
    expect(find.text('Demo Receptionist'), findsOneWidget, reason: 'who follows them up stays');
  });

  for (final (role, phone) in [('trainer', '0911 00 00 04'), ('accountant', '0911 00 00 03')]) {
    testWidgets('a $role has no leads in the menu or in search', (tester) async {
      await startDesk(tester);
      await openDeskAs(tester, phone);
      await openMenu(tester);
      expect(find.text('Personal training'), findsOneWidget);
      expect(find.text('Leads'), findsNothing);
      await tester.tapAt(const Offset(10, 700));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Desk'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).first, 'nobody');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('No member of this gym matches.'), findsOneWidget);
      expect(find.byKey(const Key('add-lead-from-search')), findsNothing);
    });
  }

  testWidgets('a message about an online sign-up opens the lead, and Numbers opens the leads', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await tester.tap(find.byKey(const Key('messages')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New online sign-up'));
    await tester.pumpAndSettle();
    expect(find.text('Open the lead'), findsOneWidget);
    await tester.tap(find.byKey(const Key('message-open')));
    await tester.pumpAndSettle();
    expect(find.text('Selamawit Girma'), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    await openMenu(tester);
    await tester.tap(find.text('Numbers'));
    await tester.pumpAndSettle();
    await bringIntoView(tester, find.byKey(const Key('numbers-leads')));
    expect(find.descendant(of: find.byKey(const Key('numbers-leads')), matching: find.text('0%')), findsOneWidget);
    await tapInView(tester, find.byKey(const Key('see-leads')));
    expect(lead(901), findsOneWidget);
  });
}
