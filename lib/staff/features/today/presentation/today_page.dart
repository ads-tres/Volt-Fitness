import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/member_photo.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/localization/l10n.dart';
import '../../scan/data/scan_outbox.dart';
import '../../scan/domain/desk_check_in.dart';
import '../../scan/presentation/check_in_result.dart';
import '../../scan/presentation/desk_app_bar.dart';
import '../data/today_check_ins.dart';

/// Today's check-ins at the desk's branch, newest first: who came in at
/// what time, and who was turned away and why. Scans still waiting for the
/// internet come first, and those sent late are marked.
class TodayPage extends ConsumerWidget {
  const TodayPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final state = ref.watch(todayProvider);
    final controller = ref.read(todayProvider.notifier);
    final outbox = ref.watch(scanOutboxProvider);
    return Scaffold(
      appBar: const DeskAppBar(),
      body: RefreshIndicator(
        onRefresh: controller.refresh,
        child: NotificationListener<ScrollEndNotification>(
          onNotification: (notification) {
            if (notification.metrics.extentAfter < 200) controller.loadMore();
            return false;
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              if (outbox.refused > 0 || outbox.toReview > 0) ...[
                NoticeBlock(
                  icon: VoltIcons.alert,
                  title: [
                    if (outbox.refused > 0) l10n.deskOfflineRefused(outbox.refused),
                    if (outbox.toReview > 0) l10n.deskOfflineToReview(outbox.toReview),
                  ].join(' '),
                  action: IconButton(
                    tooltip: l10n.deskDismiss,
                    icon: const Icon(VoltIcons.close),
                    onPressed: ref.read(scanOutboxProvider.notifier).dismissCounts,
                  ),
                ),
                const SizedBox(height: 12),
              ],
              if (outbox.pending.isNotEmpty) ...[
                NoticeBlock(
                  icon: VoltIcons.upload,
                  title: l10n.deskWaitingBadge(outbox.pending.length),
                  body: l10n.deskWaitingBody,
                  action: PrimaryButton(
                    label: l10n.deskSendNow,
                    tone: ButtonTone.second,
                    compact: true,
                    isLoading: outbox.isSending,
                    onPressed: ref.read(scanOutboxProvider.notifier).flush,
                  ),
                ),
                for (final scan in outbox.pending)
                  LineRow(
                    child: Text(
                      l10n.deskWaitingRow(DateFormat.Hm().format(scan.scannedAt.toLocal())),
                      style: textTheme.titleSmall,
                    ),
                  ),
              ],
              SizedBox(height: outbox.pending.isEmpty ? 8 : AppSpace.section),
              SectionHeader(l10n.deskTodayTitle, space: 4),
              if (state.checkIns.isEmpty && !state.isLoading && state.failure == null) EmptyNote(l10n.deskTodayEmpty),
              for (final checkIn in state.checkIns) _CheckInRow(checkIn: checkIn),
              if (state.failure case final failure?) LoadFailedCard(failure: failure, onRetry: controller.refresh),
              if (state.isLoading) const LoadingNote(),
            ],
          ),
        ),
      ),
    );
  }
}

/// Who came when, with the door's answer in the corner of their photo.
class _CheckInRow extends StatelessWidget {
  const _CheckInRow({required this.checkIn});

  final DeskCheckIn checkIn;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final name = checkIn.memberName ?? l10n.deskUnknownMember;
    final about = [
      if (!checkIn.letIn) deskReason(l10n, checkIn.reasonCode),
      if (checkIn.offline) l10n.deskOfflineChip,
      if (checkIn.serverDisagrees)
        l10n.deskServerDisagrees(
          checkIn.serverReasonCode == null ? l10n.deskLetIn : deskReason(l10n, checkIn.serverReasonCode),
        ),
    ];
    return LineRow(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              MemberPhoto(
                url: checkIn.memberPhotoUrl,
                size: 44,
                fallback: Initials(name: checkIn.memberName ?? '?'),
              ),
              PositionedDirectional(
                end: -3,
                bottom: -3,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: checkIn.letIn ? AppColors.success : AppColors.attention,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.page, width: 2),
                  ),
                  child: Icon(checkIn.letIn ? VoltIcons.check : VoltIcons.close, size: 11, color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: textTheme.titleSmall),
                Text(
                  about.isEmpty ? l10n.deskLetIn : about.join(' · '),
                  style: textTheme.bodySmall?.copyWith(
                    color: checkIn.letIn && !checkIn.serverDisagrees ? null : AppColors.attention,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            DateFormat.Hm().format(checkIn.checkedInAt.toLocal()),
            style: textTheme.labelLarge?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ],
      ),
    );
  }
}
