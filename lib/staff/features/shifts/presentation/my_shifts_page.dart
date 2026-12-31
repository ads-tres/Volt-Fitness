import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../../../app/staff_routes.dart';
import '../../../core/paged_list.dart';
import '../data/requests_repository.dart';
import '../data/shifts_repository.dart';
import '../domain/requests.dart';
import '../domain/shifts.dart';
import 'clock_sheet.dart';
import 'request_text.dart';
import 'requests_page.dart';
import 'shift_text.dart';
import 'swap_shift_sheet.dart';

enum _Showing { from, toCome, past }

/// The staff member's own shifts: those to come, four weeks ahead, or the
/// last two months' and how they went, with what they worked each month,
/// clocking in and out, their days of leave left, and asking a colleague to
/// swap a shift. A message about their shifts opens it at [from].
class MyShiftsPage extends ConsumerStatefulWidget {
  const MyShiftsPage({super.key, this.from});

  final LocalDate? from;

  @override
  ConsumerState<MyShiftsPage> createState() => _MyShiftsPageState();
}

class _MyShiftsPageState extends ConsumerState<MyShiftsPage> {
  /// A day short of the API's 62, as the gym's day may not be the phone's.
  static const _daysBack = 61;

  late var _showing = widget.from == null ? _Showing.toCome : _Showing.from;

  /// Months before this one.
  var _monthsBack = 0;

  ShiftDays _daysOf(LocalDate today) {
    final earliest = today.addDays(-_daysBack);
    return switch (_showing) {
      _Showing.from => (from: widget.from!.compareTo(earliest) < 0 ? earliest : widget.from!, to: null),
      // Yesterday's too: a night shift may still be going on.
      _Showing.toCome => (from: today.addDays(-1), to: null),
      _Showing.past => (from: earliest, to: today),
    };
  }

  /// Those to show, by day, in the order to show them.
  Map<LocalDate, List<MyShift>> _byDay(List<MyShift> shifts) {
    final now = ref.read(clockProvider)();
    final shown = switch (_showing) {
      _Showing.from => shifts,
      _Showing.toCome => shifts.where((shift) => !shift.isOverAt(now)),
      _Showing.past => shifts.reversed.where((shift) => shift.isOverAt(now)),
    };
    final byDay = <LocalDate, List<MyShift>>{};
    for (final shift in shown) {
      byDay.putIfAbsent(shift.day, () => []).add(shift);
    }
    return byDay;
  }

  Future<void> _swap(MyShift shift) async {
    final asked = await showSwapShiftSheet(context, shift);
    if (!asked || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.l10n.requestAsked)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final today = ref.watch(todayProvider);
    final now = ref.read(clockProvider)();
    final rights = ref.watch(requestRightsProvider);
    // Owners only approve swaps, and have none of their own.
    final swaps = rights.seesSwaps && !rights.isOwner ? ref.watch(shiftSwapsProvider) : null;
    final days = _daysOf(today);
    final shifts = ref.watch(myShiftsProvider(days));
    final month = LocalDate.of(DateTime(today.year, today.month - _monthsBack));
    final status = ref.watch(clockStatusProvider).value;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.shiftsMine)),
      body: RefreshIndicator(
        onRefresh: () async {
          reloadRequests(ref.invalidate);
          // What went wrong shows in its place on the page.
          try {
            await ref.read(myShiftsProvider(days).future);
          } on Failure {
            return;
          }
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            if (status != null && status.canClock) ...[_ClockCard(status: status), const SizedBox(height: 12)],
            _HoursCard(
              month: month,
              onMonthBefore: () => setState(() => _monthsBack++),
              onMonthAfter: _monthsBack == 0 ? null : () => setState(() => _monthsBack--),
            ),
            // Whoever comes from a message about a shift sees that shift first.
            if (widget.from == null) ...[const SizedBox(height: 12), const _TimeOffCard()],
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final (showing, label) in [
                  if (widget.from case final from?) (_Showing.from, l10n.shiftsFrom(dates.dayMonth(from))),
                  (_Showing.toCome, l10n.shiftsToCome),
                  (_Showing.past, l10n.shiftsPast),
                ])
                  ChoiceChip(
                    key: Key('shifts-${showing.name}'),
                    label: Text(label),
                    selected: _showing == showing,
                    onSelected: (_) => setState(() => _showing = showing),
                  ),
              ],
            ),
            ...switch (shifts) {
              AsyncData(:final value) => switch (_byDay(value)) {
                final byDay when byDay.isEmpty => [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text(switch (_showing) {
                      _Showing.from => l10n.shiftsNoneFrom,
                      _Showing.toCome => l10n.shiftsNone,
                      _Showing.past => l10n.shiftsNonePast,
                    }, style: textTheme.bodyMedium),
                  ),
                ],
                final byDay => [
                  for (final MapEntry(key: day, value: shifts) in byDay.entries) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 16, bottom: 6),
                      child: Text(
                        [if (day == today) l10n.today, dates.weekdayDate(day)].join(' · '),
                        style: textTheme.titleSmall,
                      ),
                    ),
                    for (final shift in shifts)
                      if (swaps?.items.where((swap) => swap.holds(shift)).firstOrNull case final swap)
                        _ShiftTile(
                          shift: shift,
                          swap: swap,
                          // Not before it is known whether it is in a swap.
                          onSwap:
                              rights.maySwap && swap == null && !swaps!.isLoading && shift.startsAt.isAfter(now)
                              ? () => _swap(shift)
                              : null,
                        ),
                  ],
                ],
              },
              AsyncError(:final error) => [
                const SizedBox(height: 12),
                LoadFailedCard(
                  failure: error is Failure ? error : const UnexpectedFailure(),
                  onRetry: () => ref.invalidate(myShiftsProvider(days)),
                ),
              ],
              _ => const [listLoading],
            },
            if (widget.from != null) ...[const SizedBox(height: 16), const _TimeOffCard()],
          ],
        ),
      ),
    );
  }
}

/// Whether they are in, or the shift to clock in for, and the button.
class _ClockCard extends ConsumerWidget {
  const _ClockCard({required this.status});

  final ClockStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(clockText(l10n, ref.watch(dateTextProvider), status), style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 12),
          FilledButton.icon(
            key: const Key('clock-now'),
            onPressed: () => askToClock(context),
            icon: Icon(status.isIn ? Icons.logout_rounded : Icons.login_rounded, size: 20),
            label: Text(status.isIn ? l10n.clockOut : l10n.clockIn),
          ),
        ],
      ),
    );
  }
}

/// What they worked in a month, with the months before it.
class _HoursCard extends ConsumerWidget {
  const _HoursCard({required this.month, required this.onMonthBefore, required this.onMonthAfter});

  final LocalDate month;
  final VoidCallback onMonthBefore;

  /// Null in the month it is now.
  final VoidCallback? onMonthAfter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final hours = ref.watch(myHoursProvider(month));
    String times(int count, int minutes) => [l10n.hoursTimes(count), durationText(l10n, minutes)].join(' · ');
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.hoursTitle, style: textTheme.titleMedium),
          Row(
            children: [
              IconButton(
                key: const Key('month-before'),
                tooltip: l10n.hoursMonthBefore,
                onPressed: onMonthBefore,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: Text(
                  DateFormat.yMMMM(ref.watch(languageCodeProvider)).format(month.toDateTime()),
                  textAlign: TextAlign.center,
                  style: textTheme.titleSmall,
                ),
              ),
              IconButton(
                key: const Key('month-after'),
                tooltip: l10n.hoursMonthAfter,
                onPressed: onMonthAfter,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
            ],
          ),
          ...switch (hours) {
            AsyncData(:final value) => [
              for (final (label, figure) in [
                (l10n.hoursWorked, durationText(l10n, value.workedMinutes)),
                (
                  l10n.hoursPlanned,
                  [
                    l10n.hoursShifts(value.shifts),
                    if (value.shifts > 0) durationText(l10n, value.plannedMinutes),
                  ].join(' · '),
                ),
                if (value.extraMinutes > 0) (l10n.hoursExtra, durationText(l10n, value.extraMinutes)),
                if (value.timesLate > 0) (l10n.hoursLate, times(value.timesLate, value.lateMinutes)),
                if (value.timesLeftEarly > 0) (l10n.hoursLeftEarly, times(value.timesLeftEarly, value.earlyMinutes)),
                if (value.missed > 0) (l10n.hoursMissed, l10n.hoursShifts(value.missed)),
              ])
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(label, style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Text(figure, textAlign: TextAlign.end, style: textTheme.titleSmall),
                      ),
                    ],
                  ),
                ),
              if (value.toCheck > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    l10n.hoursToCheck(value.toCheck),
                    key: const Key('hours-to-check'),
                    style: textTheme.bodyMedium?.copyWith(color: AppColors.danger),
                  ),
                ),
            ],
            AsyncError(:final error) => [
              LoadFailedCard(
                failure: error is Failure ? error : const UnexpectedFailure(),
                onRetry: () => ref.invalidate(myHoursProvider(month)),
              ),
            ],
            _ => const [listLoading],
          },
        ],
      ),
    );
  }
}

/// How many annual days they have left, asking for time off, and what they
/// asked for.
class _TimeOffCard extends ConsumerWidget {
  const _TimeOffCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final balance = ref.watch(myLeaveProvider(null)).value;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.requestsTimeOff, style: textTheme.titleMedium),
          if (balance != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                l10n.leaveMineLeft(dates.date(balance.endsOn), balance.left, balance.allowed),
                key: const Key('my-leave-left'),
                style: textTheme.bodyMedium,
              ),
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              if (ref.watch(requestRightsProvider).mayAsk)
                OutlinedButton.icon(
                  key: const Key('ask-time-off'),
                  onPressed: () => askForTimeOff(context),
                  icon: const Icon(Icons.beach_access_rounded, size: 18),
                  label: Text(l10n.timeOffAsk),
                ),
              TextButton(
                key: const Key('open-requests'),
                onPressed: () => unawaited(context.push(StaffRoutes.requests)),
                child: Text(l10n.requestsOpen),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// When and where a shift is, how it went, and what there is to know of it,
/// with the swap it waits in or the button to ask for one.
class _ShiftTile extends ConsumerWidget {
  const _ShiftTile({required this.shift, this.swap, this.onSwap});

  final MyShift shift;
  final ShiftSwap? swap;

  /// Null when it can't be swapped, or already waits in a swap.
  final VoidCallback? onSwap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final secondary = textTheme.bodySmall?.copyWith(color: AppColors.textSecondary);
    return Padding(
      key: Key('shift-${shift.id}'),
      padding: const EdgeInsets.only(bottom: 8),
      child: AppCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(shiftHoursText(dates, shift.startsAt, shift.endsAt), style: textTheme.titleMedium),
            const SizedBox(height: 2),
            Text('${shift.branch.name} · ${durationText(l10n, shift.minutes)}', style: textTheme.bodyMedium),
            if (shiftStanding(l10n, shift) case (final words, final color)?)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(words, style: textTheme.titleSmall?.copyWith(color: color)),
              ),
            for (final line in [
              if (shift.cameAt case final cameAt?)
                [
                  l10n.shiftCame(dates.time(cameAt)),
                  if (shift.wentAt case final wentAt?) l10n.shiftWent(dates.time(wentAt)),
                ].join(' · '),
              if (shift.swappedWith case final name?) l10n.shiftSwapped(name) else if (shift.changed) l10n.shiftChanged,
              if (shift.note case final note? when note.isNotEmpty) note,
            ])
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(line, style: secondary),
              ),
            if (swap case final swap?)
              TextButton.icon(
                key: Key('open-swap-${swap.id}'),
                onPressed: () => unawaited(context.push(StaffRoutes.swaps(swap.id))),
                icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                label: Text(swapWaitingText(l10n, swap)),
              ),
            if (onSwap != null)
              TextButton.icon(
                key: Key('swap-${shift.id}'),
                onPressed: onSwap,
                icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                label: Text(l10n.swapThis),
              ),
          ],
        ),
      ),
    );
  }
}
