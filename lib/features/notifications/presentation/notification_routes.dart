import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../domain/app_notification.dart';

/// Where a notification takes the member; the screen there loads fresh
/// data. Null when there is nothing to open, as for gym news: the inbox
/// shows it in full.
String? notificationRoute(String type, Map<String, String> data) => switch (topicOf(type)) {
  // A branch closing, keeping other hours or reopening: its hours.
  _ when type.startsWith('branch_') => AppRoutes.branches,
  NotificationTopic.membership => AppRoutes.membership,
  NotificationTopic.training when type.startsWith('progress_') => AppRoutes.progress,
  NotificationTopic.training => switch (data['training_pack_id']) {
    final trainingId? => AppRoutes.training(trainingId),
    null => AppRoutes.membership,
  },
  // A class pass running low, used up or ending (ADR 0059) offers to buy
  // the same pass again; places and classes open the timetable.
  NotificationTopic.classes when type.startsWith('class_pass_') => switch (data['class_pass_type_id']) {
    final typeId? => AppRoutes.buyClassPassAgain(typeId),
    null => AppRoutes.buyClassPass,
  },
  NotificationTopic.classes => AppRoutes.classes,
  // What is paid in parts (ADR 0077): training on its page, class passes on
  // the Membership tab, a membership with the other payments.
  NotificationTopic.payments when type.startsWith('part') => switch ((data['training_pack_id'], data['class_pass_id'])) {
    (final trainingId?, _) => AppRoutes.training(trainingId),
    (_, _?) => AppRoutes.membership,
    _ => AppRoutes.payments,
  },
  // A receipt when it names a payment, otherwise the invoice it is about
  // (`invoice_raised`, `invoice_overdue` and the like, ADR 0071).
  NotificationTopic.payments => switch ((data['payment_id'], data['invoice_id'])) {
    (final receiptId?, _) => AppRoutes.receipt(receiptId),
    (null, final invoiceId?) => AppRoutes.invoice(invoiceId),
    (null, null) => AppRoutes.payments,
  },
  NotificationTopic.visits => AppRoutes.visits,
  // The member's codes are offered where they pay.
  _ when isAboutTheirCodes(type) => AppRoutes.payments,
  NotificationTopic.announcements || null => null,
};

IconData topicIcon(NotificationTopic? topic) => switch (topic) {
  NotificationTopic.membership => Icons.bolt_rounded,
  NotificationTopic.training => Icons.fitness_center_rounded,
  NotificationTopic.classes => Icons.groups_rounded,
  NotificationTopic.payments => Icons.receipt_long_rounded,
  NotificationTopic.visits => Icons.qr_code_scanner_rounded,
  NotificationTopic.announcements => Icons.campaign_rounded,
  null => Icons.notifications_rounded,
};
