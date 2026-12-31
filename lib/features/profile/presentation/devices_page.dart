import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens.dart';
import '../../../core/design/volt_icons.dart';
import '../../../core/design/widgets/controls.dart';
import '../../../core/design/widgets/feedback.dart';
import '../../../core/design/widgets/surfaces.dart';
import '../../../core/errors/failure.dart';
import '../../../core/errors/failure_messages.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/time/date_text.dart';
import '../../../core/time/local_date.dart';
import '../data/devices.dart';

/// The phones signed in to the member's account. Another phone can be
/// signed out from here, for example a lost one.
class DevicesPage extends ConsumerWidget {
  const DevicesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final devices = ref.watch(devicesProvider);

    return AppPage(
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(devicesProvider.future),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
            children: [
              ScreenHeader(onBack: () => context.pop(), title: l10n.devices),
              const SizedBox(height: 12),
              switch (devices) {
                AsyncData(:final value) => Column(children: [for (final device in value) _DeviceCard(device: device)]),
                AsyncError(:final error) => LoadFailedCard(
                  failure: error is Failure ? error : const UnexpectedFailure(),
                  onRetry: () => ref.invalidate(devicesProvider),
                ),
                _ => const LoadingNote(),
              },
            ],
          ),
        ),
      ),
    );
  }
}

class _DeviceCard extends ConsumerWidget {
  const _DeviceCard({required this.device});

  final SignedInDevice device;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final lastSeen = device.lastSeenAt;

    return LineRow(
      child: Row(
        children: [
          IconCircle(icon: device.isStaffApp ? VoltIcons.badge : VoltIcons.phone),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(device.name, style: textTheme.titleSmall),
                const SizedBox(height: 2),
                Text(
                  [
                    if (device.isCurrent) l10n.thisPhone,
                    if (device.isStaffApp) l10n.deviceStaffApp,
                    if (!device.isCurrent && lastSeen != null)
                      l10n.lastActive(dates.date(LocalDate.of(lastSeen.toLocal()))),
                  ].join(' · '),
                  style: textTheme.bodySmall?.copyWith(color: device.isCurrent ? AppColors.success : null),
                ),
              ],
            ),
          ),
          if (!device.isCurrent)
            PrimaryButton(
              label: l10n.signOut,
              tone: ButtonTone.quiet,
              compact: true,
              onPressed: () => _confirmSignOut(context, ref),
            ),
        ],
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.signOutDeviceTitle(device.name)),
        content: Text(l10n.signOutDeviceBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.cancel)),
          PrimaryButton(
            label: l10n.signOut,
            tone: ButtonTone.second,
            compact: true,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await removeDevice(ref, device.id);
    } on Failure catch (failure) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(failureMessage(l10n, failure))));
      }
    }
  }
}
