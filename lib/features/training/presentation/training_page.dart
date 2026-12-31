import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/design/brand.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/controls.dart';
import '../../../core/design/widgets/feedback.dart';
import '../../../core/design/widgets/surfaces.dart';
import '../../../core/errors/failure.dart';
import '../../../core/errors/failure_messages.dart';
import '../../../core/fees/cancel_terms.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/money/money.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/date_text.dart';
import '../../../l10n/app_localizations.dart';
import '../../payments/data/billing_repository.dart';
import '../../payments/presentation/pay_owed.dart';
import '../data/training_repository.dart';
import '../domain/training.dart';
import 'ask_session_sheet.dart';
import 'training_widgets.dart';

/// One training: sessions used and left, what is owed, the way to ask the
/// trainer for a session, and its sessions, coming first.
class TrainingPage extends ConsumerWidget {
  const TrainingPage({super.key, required this.trainingId});

  final String trainingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final training = ref.watch(trainingProvider(trainingId));

    return SoftBackground(
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(trainingProvider(trainingId).future),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              ScreenHeader(
                leading: HeaderButton(
                  tooltip: l10n.back,
                  // Opened from a notification there may be nothing to go back to.
                  onPressed: () => context.canPop() ? context.pop() : context.go(AppRoutes.membership),
                  child: const Icon(Icons.arrow_back_rounded, color: AppColors.ink),
                ),
                title: switch (training) {
                  AsyncData(:final value) => value.packageName,
                  _ => l10n.trainingTitle,
                },
              ),
              const SizedBox(height: 24),
              switch (training) {
                AsyncData(:final value) => _Details(training: value),
                AsyncError(:final error) => LoadFailedCard(
                  failure: error is Failure ? error : const UnexpectedFailure(),
                  onRetry: () => ref.invalidate(trainingProvider(trainingId)),
                ),
                _ => const Padding(
                  padding: EdgeInsets.all(48),
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
                ),
              },
            ],
          ),
        ),
      ),
    );
  }
}

class _Details extends ConsumerWidget {
  const _Details({required this.training});

  final Training training;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final sessions = training.sessions ?? const <TrainingSession>[];
    // Coming sessions first, soonest first; then the rest, newest first.
    final coming = sessions.where((session) => session.isComing).toList()
      ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    final past = sessions.where((session) => !session.isComing).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      training.trainerName.isEmpty ? training.packageName : l10n.trainingWith(training.trainerName),
                      style: textTheme.titleMedium,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      trainingStatusLabel(l10n, training.status),
                      textAlign: TextAlign.end,
                      style: textTheme.labelLarge?.copyWith(color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                [
                  ?training.branchName,
                  l10n.planDates(dates.date(training.startsOn), dates.date(training.endsOn)),
                ].join(' · '),
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              _SessionsGauge(training: training),
              const SizedBox(height: 8),
              Text(
                l10n.trainingLeftToBook(training.leftToBook, training.sessionsCount),
                style: textTheme.titleSmall,
              ),
              Text(l10n.trainingUsedBooked(training.sessionsUsed, training.sessionsBooked), style: textTheme.bodySmall),
            ],
          ),
        ),
        if (training.owes) ...[
          const SizedBox(height: 16),
          AppCard(
            padding: const EdgeInsets.all(18),
            child: PayOwed(
              owed: training.balanceDue!,
              parts: training.parts,
              start: (ref, pay) => ref.read(trainingRepositoryProvider).pay(training.id, pay: pay),
            ),
          ),
        ],
        if (training.canAsk) ...[
          const SizedBox(height: 20),
          PrimaryButton(
            label: l10n.trainingAsk,
            onPressed: () => unawaited(showAskSessionSheet(context, training)),
          ),
        ],
        const SizedBox(height: 28),
        SectionHeader(l10n.trainingSessionsTitle),
        if (sessions.isEmpty)
          AppCard(
            padding: const EdgeInsets.all(20),
            child: Text(
              l10n.trainingNoSessions,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
          ),
        for (final session in [...coming, ...past])
          Padding(padding: const EdgeInsets.only(bottom: 10), child: _SessionRow(session: session)),
      ],
    );
  }
}

/// Used, booked and free sessions as one bar.
class _SessionsGauge extends StatelessWidget {
  const _SessionsGauge({required this.training});

  final Training training;

  @override
  Widget build(BuildContext context) {
    final brand = context.brand;
    final count = training.sessionsCount < 1 ? 1 : training.sessionsCount;
    final free = (count - training.sessionsUsed - training.sessionsBooked).clamp(0, count);
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: SizedBox(
        height: 8,
        child: Row(
          children: [
            if (training.sessionsUsed > 0) Expanded(flex: training.sessionsUsed, child: ColoredBox(color: brand.primary)),
            if (training.sessionsBooked > 0)
              Expanded(flex: training.sessionsBooked, child: ColoredBox(color: brand.primary.withValues(alpha: 0.45))),
            if (free > 0) Expanded(flex: free, child: const ColoredBox(color: AppColors.line)),
          ],
        ),
      ),
    );
  }
}

class _SessionRow extends ConsumerStatefulWidget {
  const _SessionRow({required this.session});

  final TrainingSession session;

  @override
  ConsumerState<_SessionRow> createState() => _SessionRowState();
}

class _SessionRowState extends ConsumerState<_SessionRow> {
  var _cancelling = false;

  void _refresh() => ref
    ..invalidate(trainingProvider(widget.session.trainingId))
    ..invalidate(trainingsProvider);

  /// Cancels the session, for [fee] when it is too late to be free. When it
  /// got too late, or the fee changed, while the member looked, they are
  /// asked again with what it costs now.
  Future<void> _cancel(Money? fee) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final dates = ref.read(dateTextProvider);
    final confirmed = await askToCancelBooked(
      context,
      title: l10n.sessionCancelTitle,
      what: sessionWhen(l10n, dates, widget.session),
      confirmLabel: l10n.sessionCancelConfirm,
      fee: fee,
    );
    if (!confirmed || !mounted) return;
    setState(() => _cancelling = true);
    Money? feeNow;
    try {
      await ref.read(trainingRepositoryProvider).cancelSession(widget.session.id, fee: fee);
      _refresh();
      // The fee is an invoice, in Payments.
      if (fee != null) ref.invalidate(memberInvoicesProvider);
      messenger.showSnackBar(
        SnackBar(
          content: Text(fee == null ? l10n.sessionCancelled : l10n.cancelledForFee(fee.format(dates.languageCode))),
        ),
      );
    } on Failure catch (failure) {
      if (asksForFee(failure)) feeNow = await _loadFee();
      // Too late is the API's own words: "Call the gym."
      if (feeNow == null) messenger.showSnackBar(SnackBar(content: Text(refusalMessage(l10n, failure))));
    } finally {
      if (mounted) setState(() => _cancelling = false);
    }
    if (feeNow != null && mounted) await _cancel(feeNow);
  }

  /// What cancelling costs by now, or null when that can't be loaded.
  Future<Money?> _loadFee() async {
    _refresh();
    try {
      final training = await ref.read(trainingProvider(widget.session.trainingId).future);
      return training.sessions?.where((session) => session.id == widget.session.id).firstOrNull?.cancelFeeNow;
    } on Failure {
      return null;
    }
  }

  /// Until when it can be cancelled free, and what it costs later; null when
  /// there is nothing to say.
  String? _terms(AppLocalizations l10n, DateText dates) {
    final session = widget.session;
    final now = ref.read(serverClockProvider).now();
    if (!session.isComing || session.hasStarted(now)) return null;
    final terms = CancelTerms(l10n, dates, session.fees);
    if (!session.canCancel) return terms.tooLate(session.cancelFeeNow);
    return switch (session.cancelUntil) {
      final until? when !now.isAfter(DateTime.parse(until.iso)) => terms.freeUntil(until),
      // Only asked for: free until the trainer confirms it.
      _ => terms.inGeneral(),
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final session = widget.session;
    final dates = ref.watch(dateTextProvider);
    final color = switch (session.status) {
      TrainingSessionStatus.booked || TrainingSessionStatus.done => context.brand.primary,
      TrainingSessionStatus.requested => AppColors.ink,
      TrainingSessionStatus.declined || TrainingSessionStatus.noShow => AppColors.danger,
      _ => AppColors.textTertiary,
    };
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(sessionWhen(l10n, dates, session), style: textTheme.titleSmall),
                Text(
                  sessionStatusLabel(l10n, session.status),
                  style: textTheme.labelLarge?.copyWith(color: color, fontWeight: FontWeight.w600),
                ),
                if (_terms(l10n, dates) case final terms?)
                  Text(
                    terms,
                    key: Key('cancel-terms-${session.id}'),
                    style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                  ),
              ],
            ),
          ),
          if (session.canCancel || session.cancelFeeNow != null)
            _cancelling
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                  )
                : TextButton(onPressed: () => unawaited(_cancel(session.cancelFeeNow)), child: Text(l10n.cancel)),
        ],
      ),
    );
  }
}
