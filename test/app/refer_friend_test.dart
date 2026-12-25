import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/files/share_file.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_driver.dart';
import '../support/fake_file_sharer.dart';

/// Refer a friend against the fake backend (the gym platform's ADR 0076):
/// Bole Iron Gym gives 300 ETB off for a friend and 10% off to the friend.
/// `0960 60 60 60` invited 3 friends, of whom 2 joined and one earned them
/// GIFT-7K2QXM. Kazanchis Fit Club gives nothing.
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

  Finder within(String key, String text) => find.descendant(of: find.byKey(Key(key)), matching: find.text(text));

  /// What was last copied.
  String? Function() watchClipboard(WidgetTester tester) {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String?;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    return () => copied;
  }

  testWidgets('the home card opens the page, which shares the link and copies the code', (tester) async {
    final copied = watchClipboard(tester);
    final sharer = FakeFileSharer();
    await startApp(tester, extraOverrides: [fileSharerProvider.overrideWithValue(sharer)]);
    await signInWith(tester, phone: '0960606060');

    await bringIntoView(tester, find.byKey(const Key('refer-card')));
    expect(within('refer-card', 'You get 300.00 ETB off, and your friend 10%.'), findsOneWidget);
    await tapInView(tester, find.byKey(const Key('refer-card')));

    expect(within('you-get', '300.00 ETB off'), findsOneWidget);
    expect(find.textContaining("once your friend's first plan is paid in full"), findsOneWidget);
    expect(find.textContaining('lasts 90 days'), findsOneWidget);
    expect(within('friend-gets', '10% off'), findsOneWidget);
    expect(find.textContaining('lasts 30 days'), findsOneWidget);

    await bringIntoView(tester, find.byKey(const Key('invite-code')));
    final code = tester.widget<Text>(find.byKey(const Key('invite-code'))).data!;
    expect(code, matches(RegExp(r'^[A-HJ-NP-Z2-9]{6}$')));
    await tapInView(tester, find.byKey(const Key('copy-code')));
    expect(copied(), code);
    expect(find.text('Copied'), findsOneWidget);

    final link = 'https://gym.example.com/join/bole-iron-gym?ref=$code';
    await tapInView(tester, find.byKey(const Key('share-link')));
    expect(sharer.texts, [
      'I train at Bole Iron Gym. Join with my link and get 10% off a membership: $link\n'
          'Or give my code at the front desk: $code',
    ]);
    await tapInView(tester, find.byKey(const Key('copy-link')));
    expect(copied(), link);
  });

  testWidgets('the page counts the friends, and the code earned is ready to use on Payments', (tester) async {
    await startApp(tester);
    await signInWith(tester, phone: '0960606060');
    await tapInView(tester, find.byKey(const Key('refer-card')));

    await bringIntoView(tester, find.byKey(const Key('codes-earned')));
    expect(within('friends-invited', '3'), findsOneWidget);
    expect(within('friends-joined', '2'), findsOneWidget);
    expect(within('codes-earned', '1'), findsOneWidget);

    await tapInView(tester, find.byKey(const Key('see-codes')));
    await bringIntoView(tester, find.byKey(const Key('my-code-GIFT-7K2QXM')));
    expect(find.text('GIFT-7K2QXM · 300.00 ETB off · until Jan 10'), findsOneWidget);
    await tapInView(tester, find.byKey(const Key('my-code-GIFT-7K2QXM')));
    expect(find.text('GIFT-7K2QXM applied'), findsOneWidget);
    expect(find.text('1,200.00 ETB'), findsOneWidget, reason: 'Monthly, 1,500 less 300');
  });

  testWidgets('the notification about a friend who joined opens the codes', (tester) async {
    await startApp(tester);
    await signInWith(tester, phone: '0960606060');
    await tester.tap(find.byTooltip('Notifications'));
    await tester.pumpAndSettle();
    await tapInView(tester, find.text('Your friend joined: 300.00 ETB off'));
    await bringIntoView(tester, find.byKey(const Key('my-code-GIFT-7K2QXM')));
  });

  testWidgets('a member who invited nobody has no codes to see', (tester) async {
    await startApp(tester);
    await signInWith(tester, phone: '0912345678');
    await tapInView(tester, find.byKey(const Key('refer-card')));
    await bringIntoView(tester, find.byKey(const Key('codes-earned')));
    expect(within('friends-invited', '0'), findsOneWidget);
    expect(within('codes-earned', '0'), findsOneWidget);
    expect(find.byKey(const Key('see-codes')), findsNothing);
  });

  testWidgets('a gym that gives nothing for a friend has no card', (tester) async {
    await startApp(tester);
    await signInWith(tester, phone: '0911111111');
    await tester.tap(find.text('Kazanchis Fit Club'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Your gym'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.byKey(const Key('progress-card'), skipOffstage: false), findsOneWidget);
    expect(find.byKey(const Key('refer-card'), skipOffstage: false), findsNothing);
  });
}
