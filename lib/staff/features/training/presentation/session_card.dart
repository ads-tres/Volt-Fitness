import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/time/date_text.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/branch_rules.dart';
import '../../../core/cancel_booked.dart';
import '../../../core/desk_session.dart';
import '../../desk/data/new_member_repository.dart';
import '../data/desk_training_repository.dart';
import '../domain/desk_training.dart';

String deskSessionStatus(AppLocalizations l10n, DeskSessionStatus status) => switch (status) {
  DeskSessionStatus.requested => l10n.sessionRequested,
  DeskSessionStatus.booked => l10n.sessionBooked,
  DeskSessionStatus.done => l10n.sessionDone,
  DeskSessionStatus.noShow => l10n.deskClassNoShow,
  DeskSessionStatus.cancelled => l10n.memberStatusCancelled,
  DeskSessionStatus.declined => l10n.sessionDeclined,
  DeskSessionStatus.unknown => l10n.statusUnknown,
};

/// One training session, with what the desk or its trainer can do about it
/// now: answer one asked for in the app, mark one that has started, or
/// cancel it. Everything about training loads again after each.
class SessionCard extends ConsumerStatefulWidget {
  const SessionCard({super.key, required this.session, this.showDay = false, this.showMember = true, this.onTap});

  final DeskTrainingSession session;

  /// For lists of more than one day.
  final bool showDay;
  final bool showMember;
  final VoidCallback? onTap;

  @override
  ConsumerState<SessionCard> createState() => _SessionCardState();
}

class _SessionCardState extends ConsumerState<SessionCard> {
  /// Shows the marking buttons when the session starts while it is open.
  Timer? _atStart;
  var _busy = false;

  DeskTrainingSession get _session => widget.session;

  @override
  void initState() {
    super.initState();
    _watchForStart();
  }

  @override
  void didUpdateWidget(SessionCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _watchForStart();
  }

  @override
  void dispose() {
    _atStart?.cancel();
    super.dispose();
  }

  void _watchForStart() {
    _atStart?.cancel();
    final wait = _session.startsIn(ref.read(serverClockProvider).now());
    if (wait <= Duration.zero || wait > const Duration(hours: 24)) return;
    _atStart = Timer(wait + const Duration(seconds: 1), () {
      if (mounted) setState(() {});
    });
  }

  /// Runs [change] on the session, then says [done]. A refusal says why, as
  /// someone else has likely changed it.
  Future<void> _change(Future<void> Function(DeskTrainingRepository training) change, String done) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() => _busy = true);
    String said;
    try {
      await change(ref.read(deskTrainingRepositoryProvider));
      said = done;
      reloadTraining(container.invalidate);
    } on Failure catch (failure) {
      said = refusalMessage(l10n, failure);
      if (failure is ValidationFailure) reloadTraining(container.invalidate);
    }
    if (mounted) setState(() => _busy = false);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(said)));
  }

  Future<bool> _ask({
    required String title,
    required String body,
    required String confirm,
    bool isDanger = false,
  }) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(context.l10n.sessionKeep)),
          FilledButton(
            key: const Key('confirm-session-change'),
            style: isDanger ? FilledButton.styleFrom(backgroundColor: AppColors.attention) : null,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(confirm),
          ),
        ],
      ),
    );
    return (sure ?? false) && mounted;
  }

  Future<void> _mark({required bool done, bool costs = false}) async {
    final l10n = context.l10n;
    final name = _session.memberName;
    // A mark can't be taken back.
    final sure = await _ask(
      title: done ? l10n.deskSessionDoneTitle(name) : l10n.deskSessionNoShowTitle(name),
      body: [l10n.deskSessionMarkBody, if (costs) l10n.deskSessionNoShowFee].join(' '),
      confirm: done ? l10n.deskSessionMarkDone : l10n.deskSessionMarkNoShow,
    );
    if (!sure) return;
    await _change(
      (training) => training.mark(_session.id, done: done),
      done ? l10n.deskSessionMarkedDone : l10n.deskSessionMarkedNoShow,
    );
  }

  Future<void> _confirm() =>
      _change((training) => training.answer(_session.id, confirm: true), context.l10n.deskSessionConfirmed);

  Future<void> _decline() async {
    final l10n = context.l10n;
    final sure = await _ask(
      title: l10n.deskSessionDeclineTitle(_session.memberName),
      body: l10n.deskSessionDeclineBody(_session.trainerName),
      confirm: l10n.deskSessionDecline,
      isDanger: true,
    );
    if (sure) await _change((training) => training.answer(_session.id, confirm: false), l10n.deskSessionWasDeclined);
  }

  Future<void> _cancel() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    var session = _session;
    if (session.status == DeskSessionStatus.booked) {
      // It may have got too late to be free since the list loaded.
      setState(() => _busy = true);
      try {
        session = await ref.read(deskTrainingRepositoryProvider).readAgain(session) ?? session;
      } on Failure catch (failure) {
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(refusalMessage(l10n, failure))));
        return;
      } finally {
        if (mounted) setState(() => _busy = false);
      }
      if (!mounted) return;
    }
    final fee = session.cancelFeeNow;
    final charge = await askToCancelForMember(
      context,
      title: l10n.sessionCancelTitle,
      body: l10n.deskSessionCancelBody,
      keepLabel: l10n.sessionKeep,
      confirmLabel: l10n.sessionCancelConfirm,
      confirmKey: const Key('confirm-session-change'),
      isDanger: true,
      fee: fee,
    );
    if (charge == null || !mounted) return;
    await _change(
      (training) => training.cancelSession(session.id, chargeFee: charge),
      [l10n.sessionCancelled, if (fee != null) lateFeeSaid(l10n, fee, charged: charge)].join(' '),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final now = ref.read(serverClockProvider).now();
    final mayRun = ref.watch(deskRolesProvider).mayRunClasses;
    final time = dates.time(_session.startsAt.wallClock);
    final id = _session.id;
    final canMark = mayRun && _session.canMark(now);
    final canAnswer = mayRun && _session.canAnswer(now);
    // The session doesn't say what not coming costs this member, so only
    // whether the desk's branch has a fee for it.
    final branch = switch (ref.watch(deskSessionProvider)) {
      DeskSignedIn(:final branch?) when canMark => branch,
      _ => null,
    };
    final costs = branch != null && ref.watch(branchRulesProvider(branch.id)).value?.sessionNoShowFee != null;
    final when = widget.showDay
        ? l10n.sessionWhen(dates.weekdayDate(_session.startsAt.date), time, _session.minutes)
        : '$time · ${l10n.trainingMinutes(_session.minutes)}';

    return LineRow(
      key: Key('session-$id'),
      padding: const EdgeInsets.symmetric(vertical: 13),
      onTap: widget.onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (widget.showMember) ...[Initials(name: _session.memberName), const SizedBox(width: 14)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.showMember ? _session.memberName : when, style: textTheme.titleSmall),
                    if (widget.showMember) ...[
                      Text(when, style: textTheme.bodySmall),
                      Text(
                        [_session.packageName, l10n.deskWithTrainer(_session.trainerName)].join(' · '),
                        style: textTheme.bodySmall,
                      ),
                    ],
                    if (_session.note case final note?) Text(note, style: textTheme.bodySmall),
                  ],
                ),
              ),
              if (!canAnswer) ...[
                const SizedBox(width: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 110),
                  child: StatusText(
                    deskSessionStatus(l10n, _session.status),
                    textAlign: TextAlign.end,
                    color: switch (_session.status) {
                      DeskSessionStatus.done => AppColors.success,
                      DeskSessionStatus.noShow => AppColors.attention,
                      _ => AppColors.textSecondary,
                    },
                  ),
                ),
              ],
              if (mayRun && _session.canCancel && !canAnswer) ...[
                const SizedBox(width: 10),
                RoundButton(
                  key: Key('cancel-session-$id'),
                  icon: VoltIcons.close,
                  tooltip: l10n.sessionCancelConfirm,
                  onPressed: _busy ? null : _cancel,
                ),
              ],
            ],
          ),
          if (canMark || canAnswer) ...[
            const SizedBox(height: 12),
            PairGrid(
              children: [
                PrimaryButton(
                  key: Key(canMark ? 'no-show-$id' : 'decline-$id'),
                  label: canMark ? l10n.deskSessionMarkNoShow : l10n.deskSessionDecline,
                  tone: ButtonTone.quiet,
                  compact: true,
                  onPressed: _busy
                      ? null
                      : canMark
                      ? () => _mark(done: false, costs: costs)
                      : _decline,
                ),
                PrimaryButton(
                  key: Key(canMark ? 'done-$id' : 'confirm-$id'),
                  label: canMark ? l10n.deskSessionMarkDone : l10n.deskSessionConfirm,
                  compact: true,
                  onPressed: _busy
                      ? null
                      : canMark
                      ? () => _mark(done: true)
                      : _confirm,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
