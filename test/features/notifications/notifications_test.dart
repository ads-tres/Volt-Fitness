import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/features/notifications/data/notifications_repository.dart';
import 'package:gym_mobile/features/notifications/domain/app_notification.dart';
import 'package:gym_mobile/features/notifications/presentation/notification_routes.dart';

void main() {
  test('a notification of a type the app does not know still reads, and opens nothing', () {
    final notification = notificationFromJson({
      'id': '01K7ZN0000000000000000000A',
      'type': 'locker_reminder',
      'title': 'Your locker',
      'body': 'Empty it by Friday.',
      'data': {'class_id': '01K7ZC', 'seats': 3},
      'created_at': '2026-10-14T05:00:00Z',
      'read_at': null,
    });
    expect(notification.topic, isNull);
    expect(notification.isRead, isFalse);
    // FCM data values are strings; anything else is dropped.
    expect(notification.data, {'class_id': '01K7ZC'});
    expect(notificationRoute(notification.type, notification.data), isNull);
  });

  test('each topic opens its screen, new types included', () {
    expect(notificationRoute('membership_expiring', {}), '/membership');
    expect(notificationRoute('membership_resumed', {}), '/membership');
    expect(notificationRoute('invoice_due', {'invoice_id': '01K7ZAI'}), '/payments/invoices/01K7ZAI');
    expect(notificationRoute('payment_failed', {}), '/payments');
    // An invoice raised, due or overdue opens the invoice (ADR 0071); a
    // payment on one opens its receipt.
    expect(notificationRoute('invoice_raised', {'invoice_id': '312'}), '/payments/invoices/312');
    expect(notificationRoute('invoice_overdue', {'invoice_id': '309'}), '/payments/invoices/309');
    expect(notificationRoute('payment_succeeded', {'payment_id': '88', 'invoice_id': '309'}), '/payments/receipts/88');
    expect(notificationRoute('visit_denied', {}), '/home/visits');
    // A place given, a class moved or cancelled and a reminder (ADR 0055)
    // open the timetable.
    expect(notificationRoute('class_place_given', {'group_class_id': '702'}), '/membership/classes');
    // A pass running low offers to buy the same one again.
    expect(
      notificationRoute('class_pass_running_low', {'class_pass_id': '51', 'class_pass_type_id': '62'}),
      '/membership/class-pass-types?type=62',
    );
    expect(notificationRoute('class_pass_used_up', {'class_pass_id': '51'}), '/membership/class-pass-types');
    expect(topicOf('class_cancelled'), NotificationTopic.classes);
    // Paying in parts (ADR 0077) is under payments, and opens what is paid.
    for (final type in ['parts_agreed', 'part_due_soon', 'part_due_today', 'part_late']) {
      expect(topicOf(type), NotificationTopic.payments);
      expect(notificationRoute(type, {'agreement_id': '71', 'membership_id': '101'}), '/payments');
      expect(notificationRoute(type, {'agreement_id': '71', 'training_pack_id': '605'}), '/membership/training/605');
      expect(notificationRoute(type, {'agreement_id': '71', 'class_pass_id': '55'}), '/membership');
    }
    // A goal reached (ADR 0074) is under the training preference, but opens
    // the member's progress.
    expect(topicOf('progress_goal_reached'), NotificationTopic.training);
    expect(topicOf('plan_changed'), NotificationTopic.membership);
    expect(topicOf('plan_changed_with_refund'), NotificationTopic.membership);
    expect(notificationRoute('progress_goal_reached', {'goal_id': '41', 'measure': 'weight'}), '/home/progress');
    expect(notificationRoute('announcement', {}), isNull);
  });

  test('topics the API leaves out count as on', () {
    final preferences = preferencesFromJson({'announcements': false, 'visits': 'no'});
    expect(preferences[NotificationTopic.announcements], isFalse);
    expect(preferences[NotificationTopic.visits], isTrue);
    expect(preferences[NotificationTopic.membership], isTrue);
  });
}
