import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/files/share_file.dart';
import 'package:gym_mobile/features/notifications/domain/app_notification.dart';
import 'package:gym_mobile/features/payments/data/billing_json.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app_driver.dart';
import '../support/fake_file_sharer.dart';

void main() {
  testWidgets('a member downloads their data as a ZIP to share, three times an hour', (tester) async {
    final sharer = FakeFileSharer();
    await startApp(tester, extraOverrides: [fileSharerProvider.overrideWithValue(sharer)]);
    await signInWith(tester, phone: '0912345678');
    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('my-data')), 200, scrollable: find.byType(Scrollable).first);

    for (var time = 0; time < 3; time++) {
      await tester.tap(find.byKey(const Key('my-data')));
      await tester.pumpAndSettle();
      expect(find.text('Your data is ready to save or share.'), findsOneWidget);
    }
    expect(sharer.shared, hasLength(3));
    expect(sharer.shared.first.name, 'my-data-bole-iron-gym.zip');
    expect(sharer.shared.first.mimeType, 'application/zip');

    await tester.tap(find.byKey(const Key('my-data')));
    await tester.pumpAndSettle();
    expect(find.text('You can download your data 3 times an hour. Try again later.'), findsOneWidget);
    expect(sharer.shared, hasLength(3));
  });

  testWidgets('a member of a gym that left the platform is told so', (tester) async {
    await startApp(tester);
    await signInWith(tester, phone: '0999999999');

    expect(find.byKey(const Key('gym-closed')), findsOneWidget);
    expect(find.text('This gym has left the app. Your history there is kept by the gym.'), findsOneWidget);
    expect(find.byKey(const Key('gym-paused')), findsNothing);
  });

  test('a receipt for training is named by its package', () {
    final invoice = invoiceFromJson({
      'id': 9,
      'receipt_number': 'R-2026-0300',
      'type': 'payment',
      'amount': {'amount_minor': 300000, 'currency': 'ETB', 'formatted': '3,000.00 ETB'},
      'method': 'telebirr',
      'paid_on': '2026-11-20',
      'membership': null,
      'training_pack': {
        'id': 4,
        'package': {'id': 2, 'name': '8 sessions'},
      },
      'voided': false,
    });
    expect(invoice.description, '8 sessions');
  });

  test('the new pushes about a membership open it, and erasure stays in the inbox', () {
    expect(topicOf('membership_extended_for_pause'), NotificationTopic.membership);
    expect(topicOf('member_erasure_scheduled'), isNull);
  });
}
