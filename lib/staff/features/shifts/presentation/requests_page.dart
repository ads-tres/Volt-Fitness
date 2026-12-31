import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/time/date_text.dart';
import '../../../app/staff_routes.dart';
import '../../../core/paged_list.dart';
import '../data/requests_repository.dart';
import '../domain/requests.dart';
import 'answer_dialog.dart';
import 'ask_time_off_sheet.dart';
import 'request_text.dart';

/// Asks for time off, then opens the request, which says what it takes.
Future<void> askForTimeOff(BuildContext context) async {
  final asked = await showAskTimeOffSheet(context);
  if (asked == null || !context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.requestAsked)));
  unawaited(context.push(StaffRoutes.timeOffRequest(asked.id)));
}

/// What staff ask of each other about shifts (the gym platform's ADR 0085):
/// time off and swaps, their own and what waits for them to answer. A
/// message about a swap opens it at [swapId]. Trainers keep their own hours,
/// so they have no swaps.
class RequestsPage extends ConsumerWidget {
  const RequestsPage({super.key, this.showsSwaps = false, this.swapId});

  final bool showsSwaps;
  final int? swapId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    if (!ref.watch(requestRightsProvider).seesSwaps) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.requestsTimeOff)),
        body: const _TimeOff(),
      );
    }
    return DefaultTabController(
      // Another link to this page opens the tab it is about.
      key: ValueKey((showsSwaps, swapId)),
      length: 2,
      initialIndex: showsSwaps ? 1 : 0,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.requestsTitle),
          bottom: TabBar(
            tabs: [
              Tab(key: const Key('tab-time-off'), text: l10n.requestsTimeOff),
              Tab(key: const Key('tab-swaps'), text: l10n.requestsSwaps),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            const _TimeOff(),
            _Swaps(swapId: swapId),
          ],
        ),
      ),
    );
  }
}

/// Their own requests and those of the staff they manage: the ones waiting
/// first, then the newest.
class _TimeOff extends ConsumerWidget {
  const _TimeOff();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final rights = ref.watch(requestRightsProvider);
    final requests = ref.watch(timeOffRequestsProvider);
    final notifier = ref.read(timeOffRequestsProvider.notifier);
    return RefreshIndicator(
      onRefresh: notifier.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        children: [
          if (rights.mayAsk)
            FilledButton.icon(
              key: const Key('ask-time-off'),
              onPressed: () => askForTimeOff(context),
              icon: const Icon(Icons.beach_access_rounded, size: 20),
              label: Text(l10n.timeOffAsk),
            ),
          if (rights.answers)
            OutlinedButton.icon(
              key: const Key('open-leave'),
              onPressed: () => unawaited(context.push(StaffRoutes.leave)),
              icon: const Icon(Icons.event_available_rounded, size: 20),
              label: Text(l10n.leaveTitle),
            ),
          const SizedBox(height: 8),
          if (requests.items.isEmpty && !requests.isLoading && requests.failure == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Text(rights.answers ? l10n.timeOffNoneToAnswer : l10n.timeOffNone, style: textTheme.bodyMedium),
            ),
          for (final request in requests.items)
            if (leaveStatusText(l10n, request.status) case (final status, final color))
              ListTile(
                key: Key('time-off-request-${request.id}'),
                contentPadding: EdgeInsets.zero,
                onTap: () => unawaited(context.push(StaffRoutes.timeOffRequest(request.id))),
                leading: Icon(Icons.beach_access_rounded, color: color),
                title: Text(
                  rights.answers ? request.staff.name : leaveDaysText(dates, request.startsOn, request.endsOn),
                ),
                subtitle: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: [
                          if (rights.answers) leaveDaysText(dates, request.startsOn, request.endsOn),
                          if (request.kind case final kind?) leaveKindName(l10n, kind),
                        ].join(' · '),
                      ),
                      const TextSpan(text: '\n'),
                      TextSpan(
                        text: status,
                        style: TextStyle(color: color, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
              ),
          ...pagedFooter(context, requests, notifier.loadMore, notifier.refresh),
        ],
      ),
    );
  }
}

class _Swaps extends ConsumerStatefulWidget {
  const _Swaps({this.swapId});

  final int? swapId;

  @override
  ConsumerState<_Swaps> createState() => _SwapsState();
}

class _SwapsState extends ConsumerState<_Swaps> {
  /// Asks once more, then does [send], and loads everything again either
  /// way: someone else may have answered meanwhile.
  Future<void> _answer({
    required String name,
    required String title,
    required List<String> body,
    required String confirmLabel,
    required String done,
    required Future<void> Function(RequestsRepository requests, String? note) send,
    bool asksWhy = false,
    bool isRefusal = false,
    String? forbidden,
  }) async {
    final requests = ref.read(requestsRepositoryProvider);
    final container = ProviderScope.containerOf(context, listen: false);
    final answered = await askToAnswer(
      context,
      name: name,
      title: title,
      body: body,
      confirmLabel: confirmLabel,
      asksWhy: asksWhy,
      isRefusal: isRefusal,
      forbidden: forbidden,
      answer: (note) async {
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

  /// What approving does, a line for each shift.
  List<String> _changes(ShiftSwap swap) {
    final l10n = context.l10n;
    final dates = ref.read(dateTextProvider);
    final colleague = swap.colleague?.name ?? '';
    return [
      l10n.swapWorks(colleague, swapShiftText(dates, swap.shift), swap.staff.name),
      if (swap.inReturn case final back?) l10n.swapWorks(swap.staff.name, swapShiftText(dates, back), colleague),
    ];
  }

  List<Widget> _buttons(ShiftSwap swap) {
    final l10n = context.l10n;
    final danger = OutlinedButton.styleFrom(foregroundColor: AppColors.danger);
    return [
      if (swap.canAccept)
        FilledButton(
          key: Key('accept-swap-${swap.id}'),
          onPressed: () => _answer(
            name: 'accept',
            title: swap.isForEveryone ? l10n.swapTakeTitle : l10n.swapAgreeTitle,
            body: [l10n.swapAgreeBody],
            confirmLabel: swap.isForEveryone ? l10n.swapTakeIt : l10n.swapAgree,
            done: l10n.swapAgreedDone,
            // The first to agree gets it, and this one came second.
            forbidden: l10n.swapGone,
            send: (requests, _) => requests.acceptSwap(swap.id),
          ),
          child: Text(swap.isForEveryone ? l10n.swapTakeIt : l10n.swapAgree),
        ),
      if (swap.canDecline)
        OutlinedButton(
          key: Key('decline-swap-${swap.id}'),
          style: danger,
          onPressed: () => _answer(
            name: 'decline',
            title: l10n.swapDeclineTitle,
            body: [l10n.swapDeclineBody],
            confirmLabel: l10n.swapDecline,
            done: l10n.swapDeclinedDone,
            isRefusal: true,
            send: (requests, _) => requests.declineSwap(swap.id),
          ),
          child: Text(l10n.swapDecline),
        ),
      if (swap.canApprove) ...[
        FilledButton(
          key: Key('approve-swap-${swap.id}'),
          onPressed: () => _answer(
            name: 'approve',
            title: l10n.requestApproveTitle,
            body: [..._changes(swap), l10n.swapApproveBody],
            confirmLabel: l10n.requestApprove,
            done: l10n.requestApprovedDone,
            send: (requests, _) => requests.approveSwap(swap.id),
          ),
          child: Text(l10n.requestApprove),
        ),
        OutlinedButton(
          key: Key('refuse-swap-${swap.id}'),
          style: danger,
          onPressed: () => _answer(
            name: 'refuse',
            title: l10n.requestRefuseTitle,
            body: [l10n.requestRefuseBody],
            confirmLabel: l10n.requestRefuse,
            done: l10n.requestRefusedDone,
            asksWhy: true,
            isRefusal: true,
            send: (requests, note) => requests.refuseSwap(swap.id, note: note),
          ),
          child: Text(l10n.requestRefuse),
        ),
      ],
      if (swap.canWithdraw)
        OutlinedButton(
          key: Key('withdraw-swap-${swap.id}'),
          onPressed: () => _answer(
            name: 'withdraw',
            title: l10n.requestTakeBackTitle,
            body: [l10n.swapTakeBackBody],
            confirmLabel: l10n.requestTakeBack,
            done: l10n.requestTakenBackDone,
            send: (requests, _) => requests.withdrawSwap(swap.id),
          ),
          child: Text(l10n.requestTakeBack),
        ),
    ];
  }

  /// The one the message was about, then those waiting for them, then the
  /// other open ones, then the newest, as the API sends them.
  List<ShiftSwap> _inOrder(List<ShiftSwap> swaps) {
    int place(ShiftSwap swap) => swap.id == widget.swapId
        ? 0
        : swap.waitsForMe
        ? 1
        : swap.isOpen
        ? 2
        : 3;
    return [for (var each = 0; each <= 3; each++) ...swaps.where((swap) => place(swap) == each)];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final swaps = ref.watch(shiftSwapsProvider);
    final notifier = ref.read(shiftSwapsProvider.notifier);
    final isLoaded = !swaps.isLoading && swaps.failure == null;
    // Someone else took it, or it was taken back; an old one may be further
    // down.
    final isGone =
        widget.swapId != null &&
        isLoaded &&
        swaps.nextPage == null &&
        !swaps.items.any((swap) => swap.id == widget.swapId);
    return RefreshIndicator(
      onRefresh: notifier.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          if (isGone)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(l10n.swapGone, key: const Key('swap-gone'), style: textTheme.titleSmall),
            ),
          if (swaps.items.isEmpty && isLoaded)
            Text(
              ref.watch(requestRightsProvider).isOwner ? l10n.swapsNoneToApprove : l10n.swapsNone,
              style: textTheme.bodyMedium,
            ),
          for (final swap in _inOrder(swaps.items)) _SwapCard(swap: swap, buttons: _buttons(swap)),
          ...pagedFooter(context, swaps, notifier.loadMore, notifier.refresh),
        ],
      ),
    );
  }
}

/// Who swaps which shift with whom, where it stands, and what the staff
/// member can do about it.
class _SwapCard extends ConsumerWidget {
  const _SwapCard({required this.swap, required this.buttons});

  final ShiftSwap swap;
  final List<Widget> buttons;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final (status, color) = swapStatusText(l10n, swap.status);
    return Padding(
      key: Key('shift-swap-${swap.id}'),
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(status, style: textTheme.titleSmall?.copyWith(color: color)),
            const SizedBox(height: 6),
            RequestLine(l10n.timeOffAskedBy, swap.staff.name),
            RequestLine(l10n.swapShift, swapShiftText(dates, swap.shift)),
            RequestLine(l10n.swapColleague, swap.colleague?.name ?? l10n.swapEveryone),
            if (swap.inReturn case final back?) RequestLine(l10n.swapInReturn, swapShiftText(dates, back)),
            if (swap.note case final note?) RequestLine(l10n.cashNote, note),
            if (swap.answeredBy case final name?) RequestLine(l10n.requestAnsweredBy, name),
            if (swap.answerNote case final note?) RequestLine(l10n.requestTheirAnswer, note),
            if (buttons.isNotEmpty) ...[const SizedBox(height: 10), Wrap(spacing: 8, runSpacing: 4, children: buttons)],
          ],
        ),
      ),
    );
  }
}

/// Something about a request, named on the left.
class RequestLine extends StatelessWidget {
  const RequestLine(this.label, this.text, {super.key});

  final String label;
  final String text;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: Text(label, style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Text(text, textAlign: TextAlign.end, style: textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
