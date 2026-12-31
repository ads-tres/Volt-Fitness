import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/end_row.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/time/date_text.dart';
import '../../../app/staff_routes.dart';
import '../../../core/page_bar.dart';
import '../../../core/paged_list.dart';
import '../data/requests_repository.dart';
import '../domain/requests.dart';
import 'answer_dialog.dart';
import 'ask_time_off_sheet.dart';
import 'request_text.dart';
import 'rota_widgets.dart';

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
        appBar: PageBar(title: l10n.requestsTimeOff),
        body: const _TimeOff(),
      );
    }
    return DefaultTabController(
      // Another link to this page opens the tab it is about.
      key: ValueKey((showsSwaps, swapId)),
      length: 2,
      initialIndex: showsSwaps ? 1 : 0,
      child: Scaffold(
        appBar: PageBar(
          title: l10n.requestsTitle,
          bottom: PageTabs(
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
    // Only those who ask have days of their own.
    final balance = rights.mayAsk ? ref.watch(myLeaveProvider(null)).value : null;
    final notifier = ref.read(timeOffRequestsProvider.notifier);
    return RefreshIndicator(
      onRefresh: notifier.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          if (!rights.answers && requests.items.isNotEmpty) SectionHeader(l10n.requestsYours, space: 4),
          if (requests.items.isEmpty && !requests.isLoading && requests.failure == null)
            EmptyNote(rights.answers ? l10n.timeOffNoneToAnswer : l10n.timeOffNone),
          for (final request in requests.items)
            if (leaveStatusText(l10n, request.status) case (final status, final color))
              LineRow(
                key: Key('time-off-request-${request.id}'),
                padding: const EdgeInsets.symmetric(vertical: 13),
                onTap: () => unawaited(context.push(StaffRoutes.timeOffRequest(request.id))),
                child: Row(
                  children: [
                    if (rights.answers) ...[Initials(name: request.staff.name), const SizedBox(width: 14)],
                    Expanded(
                      child: EndRow(
                        start: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              rights.answers
                                  ? request.staff.name
                                  : leaveDaysText(dates, request.startsOn, request.endsOn),
                              style: textTheme.titleSmall,
                            ),
                            Text(
                              [
                                if (request.kind case final kind?) leaveKindName(l10n, kind),
                                if (rights.answers) leaveDaysText(dates, request.startsOn, request.endsOn),
                              ].join(' · '),
                              style: textTheme.bodySmall,
                            ),
                          ],
                        ),
                        end: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 108),
                          child: StatusText(status, color: color, textAlign: TextAlign.end),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          if (balance != null) ...[const SizedBox(height: 18), AnnualLeaveLeft(balance)],
          const SizedBox(height: 18),
          if (rights.mayAsk)
            PrimaryButton(
              key: const Key('ask-time-off'),
              label: l10n.timeOffAsk,
              icon: VoltIcons.plus,
              tone: ButtonTone.second,
              onPressed: () => askForTimeOff(context),
            ),
          if (rights.answers) ...[
            const SizedBox(height: 8),
            PrimaryButton(
              key: const Key('open-leave'),
              label: l10n.leaveTitle,
              icon: VoltIcons.calendar,
              tone: ButtonTone.quiet,
              onPressed: () => unawaited(context.push(StaffRoutes.leave)),
            ),
          ],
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
    return [
      if (swap.canDecline)
        PrimaryButton(
          key: Key('decline-swap-${swap.id}'),
          label: l10n.swapDecline,
          tone: ButtonTone.quiet,
          compact: true,
          onPressed: () => _answer(
            name: 'decline',
            title: l10n.swapDeclineTitle,
            body: [l10n.swapDeclineBody],
            confirmLabel: l10n.swapDecline,
            done: l10n.swapDeclinedDone,
            isRefusal: true,
            send: (requests, _) => requests.declineSwap(swap.id),
          ),
        ),
      if (swap.canAccept)
        PrimaryButton(
          key: Key('accept-swap-${swap.id}'),
          label: swap.isForEveryone ? l10n.swapTakeIt : l10n.swapAgree,
          compact: true,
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
        ),
      if (swap.canApprove) ...[
        PrimaryButton(
          key: Key('refuse-swap-${swap.id}'),
          label: l10n.requestRefuse,
          tone: ButtonTone.quiet,
          compact: true,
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
        ),
        PrimaryButton(
          key: Key('approve-swap-${swap.id}'),
          label: l10n.requestApprove,
          compact: true,
          onPressed: () => _answer(
            name: 'approve',
            title: l10n.requestApproveTitle,
            body: [..._changes(swap), l10n.swapApproveBody],
            confirmLabel: l10n.requestApprove,
            done: l10n.requestApprovedDone,
            send: (requests, _) => requests.approveSwap(swap.id),
          ),
        ),
      ],
      if (swap.canWithdraw)
        PrimaryButton(
          key: Key('withdraw-swap-${swap.id}'),
          label: l10n.requestTakeBack,
          tone: ButtonTone.quiet,
          compact: true,
          onPressed: () => _answer(
            name: 'withdraw',
            title: l10n.requestTakeBackTitle,
            body: [l10n.swapTakeBackBody],
            confirmLabel: l10n.requestTakeBack,
            done: l10n.requestTakenBackDone,
            send: (requests, _) => requests.withdrawSwap(swap.id),
          ),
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
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          if (isGone)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(l10n.swapGone, key: const Key('swap-gone'), style: textTheme.titleSmall),
            ),
          if (swaps.items.isEmpty && isLoaded)
            EmptyNote(ref.watch(requestRightsProvider).isOwner ? l10n.swapsNoneToApprove : l10n.swapsNone),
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
    return LineRow(
      key: Key('shift-swap-${swap.id}'),
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Initials(name: swap.staff.name),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(swap.staff.name, style: textTheme.titleSmall),
                    StatusText(status, color: color),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          RequestLine(l10n.swapShift, swapShiftText(dates, swap.shift)),
          RequestLine(l10n.swapColleague, swap.colleague?.name ?? l10n.swapEveryone),
          if (swap.inReturn case final back?) RequestLine(l10n.swapInReturn, swapShiftText(dates, back)),
          if (swap.note case final note?) RequestLine(l10n.cashNote, note),
          if (swap.answeredBy case final name?) RequestLine(l10n.requestAnsweredBy, name),
          if (swap.answerNote case final note?) RequestLine(l10n.requestTheirAnswer, note),
          if (buttons.isNotEmpty) ...[const SizedBox(height: 12), PairGrid(children: buttons)],
        ],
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
  Widget build(BuildContext context) => DetailRow(label: label, value: text);
}
