import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/staff/fake_front_desk.dart';
import 'package:gym_mobile/staff/features/desk/presentation/pick_member_sheet.dart';
import 'package:material_ui/material_ui.dart';

import '../support/desk_driver.dart';
import '../support/test_doubles.dart';

/// Refer a friend at the desk against its fake (the gym platform's ADR
/// 0076): Meron, whose invite code is MRN7K2, sent Rahel, who had a free
/// trial yesterday.
void main() {
  Future<void> search(WidgetTester tester, String text) async {
    await tester.tap(find.text('Desk'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), text);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
  }

  Future<void> openMember(WidgetTester tester, String name, int id) async {
    await search(tester, name);
    await tester.tap(find.byKey(Key('open-member-$id')));
    await tester.pumpAndSettle();
  }

  /// Opens the field's search and types in it.
  Future<void> lookForSender(WidgetTester tester, String text) async {
    await tapInView(tester, find.byKey(const Key('sent-by')));
    expect(find.text('Who sent them?'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('pick-member-search')), text);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
  }

  Future<void> openNewMember(WidgetTester tester) async {
    await search(tester, 'zzz');
    await tester.tap(find.byKey(const Key('add-member')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('new-member-name')), 'Bethel Alemu');
    await tester.enterText(find.byKey(const Key('new-member-phone')), '0955 000 077');
    await tester.pumpAndSettle();
  }

  Future<void> addMember(WidgetTester tester) async {
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tapInView(tester, inSheet(find.text('Add member')));
  }

  Finder within(String key, String text) => find.descendant(of: find.byKey(Key(key)), matching: find.text(text));

  testWidgets('a lead is added with the member who sent them, found by name', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await tester.tap(find.byTooltip('Menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Leads'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add-lead')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('lead-name')), 'Bethel Alemu');
    await tester.enterText(find.byKey(const Key('lead-phone')), '0955 000 077');
    await tester.pumpAndSettle();

    await bringIntoView(tester, find.byKey(const Key('sent-by')));
    expect(within('sent-by', 'Nobody'), findsOneWidget);
    await lookForSender(tester, 'meron');
    await tester.tap(find.byKey(const Key('pick-member-4')));
    await tester.pumpAndSettle();
    expect(within('sent-by', 'Meron Bekele'), findsOneWidget);
    final referral = find.widgetWithText(ChoiceChip, 'Referred by someone');
    expect(tester.widget<ChoiceChip>(referral).selected, isTrue, reason: 'where they came from follows');

    await tapInView(tester, find.byKey(const Key('save-lead')));
    expect(find.text('Lead added.'), findsOneWidget);
    await bringIntoView(tester, find.text('Sent by'));
    expect(find.text('Meron Bekele'), findsOneWidget);

    // Registering them says who sent them; the lead passes it on.
    await tapInView(tester, find.byKey(const Key('sell-lead-plan')));
    await bringIntoView(tester, find.byKey(const Key('lead-sent-by')));
    expect(within('lead-sent-by', 'Meron Bekele'), findsOneWidget);
    expect(find.byKey(const Key('sent-by')), findsNothing);
  });

  testWidgets('a new member is added with an invite code, once it is a real one', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openNewMember(tester);
    await lookForSender(tester, 'zzzz 99');
    // The page underneath says so about its own search.
    final picker = find.byType(PickMemberSheet);
    expect(find.descendant(of: picker, matching: find.text('No member of this gym matches.')), findsNothing);
    await tester.tap(find.byKey(const Key('use-invite-code')));
    await tester.pumpAndSettle();
    expect(within('sent-by', 'The member with the code ZZZZ99'), findsOneWidget);
    await addMember(tester);
    await bringIntoView(tester, find.text('No member has this invite code.'));

    await tapInView(tester, find.byKey(const Key('clear-sent-by')));
    expect(within('sent-by', 'Nobody'), findsOneWidget);
    expect(find.text('No member has this invite code.'), findsNothing);
    await lookForSender(tester, 'mrn7k2');
    expect(find.text('Use the invite code MRN7K2'), findsOneWidget);
    await tester.tap(find.byKey(const Key('use-invite-code')));
    await tester.pumpAndSettle();
    await addMember(tester);
    expect(find.text('Bethel Alemu is a member now.'), findsOneWidget);
    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();

    await openMember(tester, 'bethel', 15);
    await bringIntoView(tester, find.byKey(const Key('member-sent-by')));
    expect(within('member-sent-by', 'Meron Bekele'), findsOneWidget);
    expect(within('member-sent-by', 'Sent by · Oct 14, 2026'), findsOneWidget);
    expect(find.byKey(const Key('set-sender')), findsNothing, reason: 'the first one stays');

    // On to Meron's page, who has now sent two.
    await tapInView(tester, find.byKey(const Key('member-sent-by')));
    expect(find.widgetWithText(AppBar, 'Meron Bekele'), findsOneWidget);
    await bringIntoView(tester, find.byKey(const Key('friends-sent')));
    expect(within('friends-sent', '2 sent, 0 joined'), findsOneWidget);
    expect(within('codes-earned', '0'), findsOneWidget);
  });

  testWidgets('a member\'s page sets who sent them until their first plan', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String?;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await startDesk(tester);
    await openScanner(tester);
    await openNewMember(tester);
    await addMember(tester);
    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    await openMember(tester, 'bethel', 15);

    await tapInView(tester, find.byKey(const Key('copy-invite-code')));
    expect(copied, matches(RegExp(r'^[A-HJ-NP-Z2-9]{6}$')));
    expect(within('member-sent-by', 'Nobody'), findsOneWidget);
    await tapInView(tester, find.byKey(const Key('set-sender')));
    expect(
      find.text(
        "The member who told Bethel Alemu about the gym. Set it before their first plan; it can't be changed afterwards.",
      ),
      findsOneWidget,
    );
    final save = find.byKey(const Key('save-sender'));
    expect(
      tester.widget<FilledButton>(find.descendant(of: save, matching: find.byType(FilledButton))).onPressed,
      isNull,
    );

    await lookForSender(tester, 'bethel');
    await tester.tap(find.byKey(const Key('pick-member-15')));
    await tester.pumpAndSettle();
    await tapInView(tester, save);
    expect(find.text("Someone can't be sent by themselves."), findsOneWidget);

    await lookForSender(tester, 'ABK4T9');
    await tester.tap(find.byKey(const Key('use-invite-code')));
    await tester.pumpAndSettle();
    await tapInView(tester, save);
    expect(find.text('Abebe Kebede sent Bethel Alemu.'), findsOneWidget);
    await bringIntoView(tester, find.byKey(const Key('member-sent-by')));
    expect(within('member-sent-by', 'Abebe Kebede'), findsOneWidget);
    expect(within('member-sent-by', 'Sent by · Oct 14, 2026'), findsOneWidget);
    expect(find.byKey(const Key('set-sender')), findsNothing);
  });

  testWidgets('a member who had a plan can\'t be set as sent', (tester) async {
    await startDesk(tester);
    await openScanner(tester);
    await openMember(tester, 'tigist', 2);
    await bringIntoView(tester, find.byKey(const Key('codes-earned')));
    expect(within('invite-code', 'TGH8W3'), findsOneWidget);
    expect(find.byKey(const Key('set-sender')), findsNothing);
  });

  testWidgets('with refer a friend off, only a member it concerns has the section', (tester) async {
    await startDesk(
      tester,
      backend: FakeFrontDesk(latency: Duration.zero, now: () => testNow)
        ..reward = null
        ..welcome = null,
    );
    await openScanner(tester);
    await openMember(tester, 'abe', 1);
    await bringIntoView(tester, find.text('abebe@example.com'));
    expect(find.byKey(const Key('invite-code'), skipOffstage: false), findsNothing);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await openMember(tester, 'rahel', 5);
    await bringIntoView(tester, find.byKey(const Key('member-sent-by')));
    expect(within('member-sent-by', 'Meron Bekele'), findsOneWidget);
    expect(within('member-sent-by', 'Sent by · Oct 13, 2026'), findsOneWidget);
  });
}
