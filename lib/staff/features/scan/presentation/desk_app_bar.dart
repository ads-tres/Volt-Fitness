import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/localization/l10n.dart';
import '../../../app/staff_routes.dart';
import '../../../core/desk_session.dart';
import '../../messages/data/staff_inbox.dart';
import '../../shifts/presentation/clock_sheet.dart';
import '../data/scan_outbox.dart';

/// The top of the desk's four tabs: the app, where this desk is, how many
/// scans wait for the internet (tap for Today), the clock where staff clock
/// in, and the messages bell.
class DeskAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const DeskAppBar({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final waiting = ref.watch(scanOutboxProvider.select((outbox) => outbox.pending.length));
    final unread = ref.watch(staffInboxProvider.select((inbox) => inbox.unreadCount));
    return AppBar(
      automaticallyImplyLeading: false,
      toolbarHeight: 64,
      titleSpacing: 20,
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.deskTitle, style: textTheme.titleLarge?.copyWith(fontSize: 19, height: 24 / 19)),
          Text(deskPlace(ref.watch(deskSessionProvider)), overflow: TextOverflow.ellipsis, style: textTheme.bodySmall),
        ],
      ),
      actions: [
        if (waiting > 0) ...[
          Center(
            child: Tooltip(
              message: l10n.deskWaitingBadge(waiting),
              child: PrimaryButton(
                key: const Key('waiting-scans'),
                label: '$waiting',
                icon: VoltIcons.offline,
                tone: ButtonTone.quiet,
                compact: true,
                onPressed: () => context.go(StaffRoutes.today),
              ),
            ),
          ),
          const SizedBox(width: 10),
        ],
        const ClockButton(),
        const SizedBox(width: 10),
        RoundButton(
          key: const Key('messages'),
          icon: VoltIcons.bell,
          iconSize: 21,
          tooltip: unread > 0 ? l10n.notificationsNew(unread) : l10n.deskInboxTitle,
          dot: unread > 0,
          onPressed: () => context.push(StaffRoutes.inbox),
        ),
        const SizedBox(width: 20),
      ],
    );
  }
}

/// "Bole Branch · Demo Gym", for the top bar.
String deskPlace(DeskSession session) => switch (session) {
  DeskSignedIn(gym: final gym?, branch: final branch?) => '${branch.name} · ${gym.name}',
  _ => '',
};
