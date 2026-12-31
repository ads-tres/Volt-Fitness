import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/agreed_parts_list.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/utils/ethiopian_phone.dart';
import '../../../app/staff_routes.dart';
import '../../../core/cancel_with_reason.dart';
import '../../../core/desk_settings.dart';
import '../../../core/paged_list.dart';
import '../../desk/data/new_member_repository.dart';
import '../../payments/data/desk_payments_repository.dart';
import '../../payments/presentation/take_payment_sheet.dart';
import '../data/desk_training_repository.dart';
import '../domain/desk_training.dart';
import 'book_session_sheet.dart';
import 'member_training_tile.dart';
import 'session_card.dart';

/// One member's training: its sessions left and, but not for trainers, what
/// it cost. The desk and its trainer book sessions; what is owed can be paid
/// here, and owners and managers can cancel it.
class MemberTrainingPage extends ConsumerWidget {
  const MemberTrainingPage({super.key, required this.trainingId});

  final int trainingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final provider = deskTrainingProvider(trainingId);
    final loaded = ref.watch(provider);
    return Scaffold(
      appBar: AppBar(title: Text(loaded.value?.training.name ?? l10n.trainingTitle)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(provider.future).then((_) {}, onError: (_) {}),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: switch (loaded) {
            AsyncData(:final value) => _content(context, ref, value),
            AsyncError(:final error) => [
              LoadFailedCard(
                failure: error is Failure ? error : const UnexpectedFailure(),
                onRetry: () => ref.invalidate(provider),
              ),
            ],
            _ => const [listLoading],
          },
        ),
      ),
    );
  }

  void _say(BuildContext context, String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _book(BuildContext context, WidgetRef ref, DeskTraining training) async {
    final session = await showBookSessionSheet(context, training);
    if (session == null || !context.mounted) return;
    reloadTraining(ref.invalidate);
    final dates = ref.read(dateTextProvider);
    _say(
      context,
      context.l10n.deskSessionBookedFor(
        dates.weekdayDate(session.startsAt.date),
        dates.time(session.startsAt.wallClock),
      ),
    );
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref, DeskTraining training) async {
    final l10n = context.l10n;
    final cancelled = await askToCancel(
      context,
      name: 'cancel-training',
      title: l10n.deskCancelTitle(training.name),
      body: l10n.deskCancelTrainingBody,
      confirmLabel: l10n.deskCancelTraining,
      cancel: (reason) => ref.read(deskTrainingRepositoryProvider).cancel(training.id, reason: reason),
    );
    if (!cancelled || !context.mounted) return;
    reloadTraining(ref.invalidate);
    _say(context, l10n.deskTrainingCancelled);
  }

  List<Widget> _content(BuildContext context, WidgetRef ref, TrainingWithSessions loaded) {
    final (:training, :sessions) = loaded;
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final languageCode = ref.watch(languageCodeProvider);
    final roles = ref.watch(deskRolesProvider);

    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label, style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(value, textAlign: TextAlign.end, style: textTheme.bodyMedium),
          ),
        ],
      ),
    );

    return [
      ListTile(
        key: const Key('training-member'),
        contentPadding: EdgeInsets.zero,
        onTap: () => unawaited(context.push(StaffRoutes.member(training.memberId))),
        title: Text(training.memberName, style: textTheme.titleLarge),
        subtitle: Text(EthiopianPhone.format(training.memberPhone)),
        trailing: IconButton(
          tooltip: l10n.numbersCall(EthiopianPhone.format(training.memberPhone)),
          onPressed: () => unawaited(launchUrl(Uri(scheme: 'tel', path: training.memberPhone))),
          icon: const Icon(Icons.phone_rounded),
        ),
      ),
      Text(
        '${l10n.trainingWith(training.trainerName)} · ${deskTrainingStatus(l10n, training.status)}',
        style: textTheme.titleSmall,
      ),
      const Divider(height: 28, color: AppColors.line),
      row(l10n.deskSessionsLeft, '${training.sessionsLeftToBook} / ${training.sessionsCount}'),
      row(l10n.deskClassPassUse, l10n.trainingUsedBooked(training.sessionsUsed, training.sessionsBooked)),
      row(l10n.deskClassPassRuns, '${dates.date(training.startsOn)} – ${dates.date(training.endsOn)}'),
      if (training.branchName case final branch?) row(l10n.invoiceBranch, branch),
      if (training.money case final money?) ...[
        const Divider(height: 28, color: AppColors.line),
        row(l10n.sellPrice, money.price.format(languageCode)),
        if (money.discountReason case final reason?) row(l10n.sellDiscount, reason),
        row(l10n.invoicePaidSoFar, money.paid.format(languageCode)),
        if (training.owes) row(l10n.invoiceBalanceDue, money.due.format(languageCode)),
        if (training.parts case final parts? when training.owes) ...[
          const SizedBox(height: 8),
          AgreedPartsList(agreed: parts),
        ],
      ],
      if (training.cancelReason case final reason?) row(l10n.deskCancelReason, reason),
      const SizedBox(height: 16),
      if (roles.mayRunClasses && training.canBook)
        FilledButton.icon(
          key: const Key('book-session'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () => _book(context, ref, training),
          icon: const Icon(Icons.event_available_rounded, size: 18),
          label: Text(l10n.deskBookSession),
        ),
      // A trainer sees the progress of members whose training isn't cancelled.
      if (roles.mayTrackProgress &&
          ref.watch(deskPackageProvider).shows(DeskFeature.progress) &&
          (roles.mayCancel || training.status != DeskTrainingStatus.cancelled)) ...[
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const Key('training-progress'),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () => unawaited(context.push(StaffRoutes.memberProgress(training.memberId))),
          icon: const Icon(Icons.monitor_weight_outlined, size: 18),
          label: Text(l10n.deskProgressSee),
        ),
      ],
      if (training.owes) ...[
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const Key('pay-training'),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
          onPressed: () => showTakePaymentSheet(
            context,
            (id: training.memberId, name: training.memberName, phone: training.memberPhone),
            payFor: (DueKind.training, training.id),
            onPaid: () => reloadTraining(ref.invalidate),
          ),
          icon: const Icon(Icons.payments_rounded, size: 18),
          label: Text(l10n.deskTakePayment),
        ),
      ],
      Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 10),
        child: Text(l10n.trainingSessionsTitle, style: textTheme.titleMedium),
      ),
      if (sessions.isEmpty) Text(l10n.trainingNoSessions, style: textTheme.bodyMedium),
      for (final session in sessions) SessionCard(session: session, showDay: true, showMember: false),
      if (roles.mayCancel && training.status != DeskTrainingStatus.cancelled) ...[
        const SizedBox(height: 12),
        TextButton.icon(
          key: const Key('cancel-training'),
          style: TextButton.styleFrom(foregroundColor: AppColors.danger),
          onPressed: () => _cancel(context, ref, training),
          icon: const Icon(Icons.cancel_outlined, size: 18),
          label: Text(l10n.deskCancelTraining),
        ),
      ],
    ];
  }
}
