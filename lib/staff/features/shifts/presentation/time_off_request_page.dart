import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/time/date_text.dart';
import '../../../core/paged_list.dart';
import '../data/requests_repository.dart';
import '../domain/requests.dart';
import 'answer_dialog.dart';
import 'request_text.dart';
import 'requests_page.dart';

/// Time off someone asked for: what it means while it waits, and answering
/// it or taking it back.
class TimeOffRequestPage extends ConsumerStatefulWidget {
  const TimeOffRequestPage({super.key, required this.requestId});

  final int requestId;

  @override
  ConsumerState<TimeOffRequestPage> createState() => _TimeOffRequestPageState();
}

class _TimeOffRequestPageState extends ConsumerState<TimeOffRequestPage> {
  Future<void> _answer({
    required String name,
    required String title,
    required List<String> body,
    required String confirmLabel,
    required String done,
    required Future<void> Function(RequestsRepository requests, String? note) send,
    bool isRefusal = false,
  }) async {
    final requests = ref.read(requestsRepositoryProvider);
    final container = ProviderScope.containerOf(context, listen: false);
    final answered = await askToAnswer(
      context,
      name: name,
      title: title,
      body: body,
      confirmLabel: confirmLabel,
      asksWhy: isRefusal,
      isRefusal: isRefusal,
      answer: (note) async {
        // Someone else may have answered meanwhile, so what is shown loads
        // again either way.
        try {
          await send(requests, note);
        } on Failure {
          reloadRequests(container.invalidate);
          rethrow;
        }
        reloadRequests(container.invalidate);
      },
    );
    if (!answered || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(done)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final provider = timeOffRequestProvider(widget.requestId);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.requestsTimeOff)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(provider.future).then((_) {}, onError: (_) {}),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: switch (ref.watch(provider)) {
            AsyncData(:final value) => _content(value),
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

  List<Widget> _content(LeaveRequestDetail detail) {
    final (:request, :meaning) = detail;
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final (status, color) = leaveStatusText(l10n, request.status);
    const wide = Size.fromHeight(48);
    return [
      Text(request.staff.name, style: textTheme.headlineSmall),
      Text(
        status,
        key: const Key('time-off-status'),
        style: textTheme.titleSmall?.copyWith(color: color),
      ),
      const Divider(height: 28, color: AppColors.line),
      RequestLine(l10n.timeOffDaysAsked, leaveDaysText(dates, request.startsOn, request.endsOn)),
      if (request.kind case final kind?) RequestLine(l10n.timeOffKind, leaveKindName(l10n, kind)),
      if (request.reason case final reason?) RequestLine(l10n.timeOffReason, reason),
      if (request.answeredBy case final name?) RequestLine(l10n.requestAnsweredBy, name),
      if (request.answerNote case final note?) RequestLine(l10n.requestTheirAnswer, note),
      // Once it is approved, its days are already counted as taken.
      if (request.status == LeaveStatus.waiting) ...[
        const SizedBox(height: 20),
        Text(l10n.timeOffMeans, style: textTheme.titleMedium),
        for (final (line, isWarning) in leaveMeaningLines(l10n, dates, meaning))
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(line, style: textTheme.bodyMedium?.copyWith(color: isWarning ? AppColors.danger : null)),
          ),
      ],
      const SizedBox(height: 24),
      if (request.canAnswer) ...[
        FilledButton.icon(
          key: const Key('approve-time-off'),
          style: FilledButton.styleFrom(minimumSize: wide),
          onPressed: () => _answer(
            name: 'approve',
            title: l10n.requestApproveTitle,
            body: [l10n.timeOffApproveBody, if (meaning.sessions > 0) l10n.timeOffSessions(meaning.sessions)],
            confirmLabel: l10n.requestApprove,
            done: l10n.requestApprovedDone,
            send: (requests, _) => requests.approveTimeOff(request.id),
          ),
          icon: const Icon(Icons.check_rounded, size: 18),
          label: Text(l10n.requestApprove),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          key: const Key('refuse-time-off'),
          style: OutlinedButton.styleFrom(foregroundColor: AppColors.danger, minimumSize: wide),
          onPressed: () => _answer(
            name: 'refuse',
            title: l10n.requestRefuseTitle,
            body: [l10n.requestRefuseBody],
            confirmLabel: l10n.requestRefuse,
            done: l10n.requestRefusedDone,
            isRefusal: true,
            send: (requests, note) => requests.refuseTimeOff(request.id, note: note),
          ),
          icon: const Icon(Icons.close_rounded, size: 18),
          label: Text(l10n.requestRefuse),
        ),
      ],
      if (request.canWithdraw)
        OutlinedButton.icon(
          key: const Key('withdraw-time-off'),
          style: OutlinedButton.styleFrom(minimumSize: wide),
          onPressed: () => _answer(
            name: 'withdraw',
            title: l10n.requestTakeBackTitle,
            body: [l10n.timeOffTakeBackBody],
            confirmLabel: l10n.requestTakeBack,
            done: l10n.requestTakenBackDone,
            send: (requests, _) => requests.withdrawTimeOff(request.id),
          ),
          icon: const Icon(Icons.undo_rounded, size: 18),
          label: Text(l10n.requestTakeBack),
        ),
    ];
  }
}
