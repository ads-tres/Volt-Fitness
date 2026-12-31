import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/design/volt_icons.dart';
import '../../../core/design/widgets/surfaces.dart';
import '../../../core/localization/l10n.dart';
import '../data/inbox_controller.dart';

/// The home header's way into the inbox, with a dot while something is unread.
class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unread = ref.watch(inboxProvider.select((state) => state.unreadCount));
    return RoundButton(
      icon: VoltIcons.bell,
      iconSize: 21,
      tooltip: unread > 0 ? context.l10n.notificationsNew(unread) : context.l10n.notificationsTitle,
      onPressed: () => context.go(AppRoutes.notifications),
      dot: unread > 0,
    );
  }
}
