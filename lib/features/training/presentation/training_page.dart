import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/controls.dart';
import '../../../core/design/widgets/dial.dart';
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

    return AppPage(
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(trainingProvider(trainingId).future),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
            children: [
              ScreenHeader(
                // Opened from a notification there may be nothing to go back to.
                onBack: () => context.canPop() ? context.pop() : context.go(AppRoutes.membership),
                title: switch (training) {
                  AsyncData(:final value) => value.packageName,
                  _ => l10n.trainingTitle,
                },
              ),
              const SizedBox(height: 18),
              switch (training) {
                AsyncData(:final value) => _Details(training: value),
                AsyncError(:final error) => LoadFailedCard(
                  failure: error is Failure ? error : const UnexpectedFailure(),
                  onRetry: () => ref.invalidate(trainingProvider(trainingId)),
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
        Row(
          children: [
            Dial(
              size: 136,
              total: training.sessionsCount,
              left: training.isCurrent ? training.leftToBook : 0,
              semanticLabel: l10n.trainingLeftToBook(training.leftToBook, training.sessionsCount),
              child: ExcludeSemantics(
                child: DialNumber('${training.leftToBook}', size: 42, label: l10n.trainingLeftWord),
              ),
            ),
            const SizedBox(width: 22),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    training.trainerName.isEmpty ? training.packageName : l10n.trainingWith(training.trainerName),
                    style: textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    trainingStatusLabel(l10n, training.status),
                    style: textTheme.labelLarge?.copyWith(
                      color: training.status == TrainingStatus.active ? AppColors.success : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.trainingLeftToBook(training.leftToBook, training.sessionsCount),
                    style: textTheme.bodySmall,
                  ),
                  Text(
                    l10n.trainingUsedBooked(training.sessionsUsed, training.sessionsBooked),
                    style: textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        DetailRow(
          label: l10n.trainingDates,
          value: l10n.planDates(dates.date(training.startsOn), dates.date(training.endsOn)),
        ),
        if (training.branchName case final branch?) DetailRow(label: l10n.invoiceBranch, value: branch),
        const Divider(),
        if (training.owes) ...[
          const SizedBox(height: 20),
          PayOwed(
            owed: training.balanceDue!,
            parts: training.parts,
            start: (ref, pay) => ref.read(trainingRepositoryProvider).pay(training.id, pay: pay),
          ),
        ],
        if (training.canAsk) ...[
          const SizedBox(height: 20),
          PrimaryButton(
            label: l10n.trainingAsk,
            // Paying is the main thing to do while something is owed.
            tone: training.owes ? ButtonTone.quiet : ButtonTone.main,
            onPressed: () => unawaited(showAskSessionSheet(context, training)),
          ),
        ],
        const SizedBox(height: 28),
        SectionHeader(l10n.trainingSessionsTitle, space: 0),
        if (sessions.isEmpty) EmptyNote(l10n.trainingNoSessions),
        for (final session in [...coming, ...past]) _SessionRow(session: session),
      ],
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
      TrainingSessionStatus.booked || TrainingSessionStatus.done => AppColors.success,
      TrainingSessionStatus.requested => AppColors.ink,
      TrainingSessionStatus.declined || TrainingSessionStatus.noShow => AppColors.attention,
      _ => AppColors.textSecondary,
    };
    return LineRow(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(sessionWhen(l10n, dates, session), style: textTheme.titleSmall),
                const SizedBox(height: 2),
                StatusText(sessionStatusLabel(l10n, session.status), color: color),
                if (_terms(l10n, dates) case final terms?)
                  Text(terms, key: Key('cancel-terms-${session.id}'), style: textTheme.bodySmall),
              ],
            ),
          ),
          if (session.canCancel || session.cancelFeeNow != null)
            _cancelling
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                  )
                : PrimaryButton(
                    label: l10n.cancel,
                    tone: ButtonTone.quiet,
                    compact: true,
                    onPressed: () => unawaited(_cancel(session.cancelFeeNow)),
                  ),
        ],
      ),
    );
  }
}
