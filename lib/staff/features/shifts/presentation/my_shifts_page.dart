import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/dial.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../../../app/staff_routes.dart';
import '../../../core/page_bar.dart';
import '../../../core/paged_list.dart';
import '../data/requests_repository.dart';
import '../data/shifts_repository.dart';
import '../domain/shifts.dart';
import 'clock_sheet.dart';
import 'request_text.dart';
import 'requests_page.dart';
import 'rota_widgets.dart';
import 'shift_text.dart';
import 'shift_tile.dart';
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
  Map<LocalDate, List<StaffShift>> _byDay(List<StaffShift> shifts) {
    final now = ref.read(clockProvider)();
    final shown = switch (_showing) {
      _Showing.from => shifts,
      _Showing.toCome => shifts.where((shift) => !shift.isOverAt(now)),
      _Showing.past => shifts.reversed.where((shift) => shift.isOverAt(now)),
    };
    final byDay = <LocalDate, List<StaffShift>>{};
    for (final shift in shown) {
      byDay.putIfAbsent(shift.day, () => []).add(shift);
    }
    return byDay;
  }

  Future<void> _swap(StaffShift shift) async {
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
      appBar: PageBar(title: l10n.shiftsMine),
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
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            if (status != null && status.canClock) ...[
              _Clock(status: status),
              const SizedBox(height: AppSpace.section),
            ],
            SegmentBar<_Showing>(
              name: 'shifts',
              options: [
                if (widget.from case final from?) (_Showing.from, l10n.shiftsFrom(dates.dayMonth(from))),
                (_Showing.toCome, l10n.shiftsToCome),
                (_Showing.past, l10n.shiftsPast),
              ],
              selected: _showing,
              onSelected: (showing) => setState(() => _showing = showing),
            ),
            const SizedBox(height: 6),
            ...switch (shifts) {
              AsyncData(:final value) => switch (_byDay(value)) {
                final byDay when byDay.isEmpty => [
                  EmptyNote(switch (_showing) {
                    _Showing.from => l10n.shiftsNoneFrom,
                    _Showing.toCome => l10n.shiftsNone,
                    _Showing.past => l10n.shiftsNonePast,
                  }),
                ],
                final byDay => [
                  for (final (index, MapEntry(key: day, value: shifts)) in byDay.entries.indexed) ...[
                    // The rows say the day but not its month.
                    if (index == 0 || dates.month(day).first != dates.month(byDay.keys.elementAt(index - 1)).first)
                      Padding(
                        padding: const EdgeInsets.only(top: 14, bottom: 2),
                        child: Text(dates.monthYear(day), style: textTheme.bodySmall),
                      ),
                    for (final shift in shifts)
                      if (swaps?.items.where((swap) => swap.holds(shift)).firstOrNull case final swap)
                        ShiftTile(
                          shift: shift,
                          // Not before it is known whether it is in a swap.
                          action: swap == null && rights.maySwap && !swaps!.isLoading && shift.startsAt.isAfter(now)
                              ? PrimaryButton(
                                  key: Key('swap-${shift.id}'),
                                  label: l10n.swapThis,
                                  tone: ButtonTone.quiet,
                                  compact: true,
                                  onPressed: () => _swap(shift),
                                )
                              : null,
                          actions: [
                            if (swap != null)
                              PrimaryButton(
                                key: Key('open-swap-${swap.id}'),
                                label: swapWaitingText(l10n, swap),
                                icon: VoltIcons.swap,
                                tone: ButtonTone.quiet,
                                compact: true,
                                onPressed: () => unawaited(context.push(StaffRoutes.swaps(swap.id))),
                              ),
                          ],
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
            const SizedBox(height: AppSpace.section),
            _Hours(
              month: month,
              onMonthBefore: () => setState(() => _monthsBack++),
              onMonthAfter: _monthsBack == 0 ? null : () => setState(() => _monthsBack--),
            ),
            const SizedBox(height: AppSpace.section),
            const _TimeOff(),
          ],
        ),
      ),
    );
  }
}

/// What is left of the shift going on, whether they are in, and the button
/// to clock in or out.
class _Clock extends ConsumerWidget {
  const _Clock({required this.status});

  final ClockStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final now = ref.watch(minuteProvider);
    final shift = status.shift;
    final minutes = shift?.endsAt.difference(shift.startsAt).inMinutes ?? 0;
    final left = shift == null ? 0 : shift.endsAt.difference(now).inMinutes.clamp(0, minutes);
    final said = clockText(l10n, dates, status);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (shift != null) ...[
              Dial(
                size: 96,
                total: minutes,
                left: left,
                semanticLabel: l10n.clockLeftToday(durationText(l10n, left)),
                child: ExcludeSemantics(
                  child: DialNumber('${left ~/ 60}:${(left % 60).toString().padLeft(2, '0')}', size: 24),
                ),
              ),
              const SizedBox(width: 18),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  if (shift != null)
                    Text(shiftHoursText(dates, shift.startsAt, shift.endsAt), style: textTheme.titleMedium),
                  Text(
                    status.isIn || shift == null ? said : shift.branch.name,
                    style: shift == null ? textTheme.titleMedium : textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        PrimaryButton(
          key: const Key('clock-now'),
          label: status.isIn ? l10n.clockOut : l10n.clockIn,
          icon: VoltIcons.clock,
          tone: ButtonTone.second,
          onPressed: () => askToClock(context),
        ),
      ],
    );
  }
}

/// What they worked in a month, with the months before it.
class _Hours extends ConsumerWidget {
  const _Hours({required this.month, required this.onMonthBefore, required this.onMonthAfter});

  final LocalDate month;
  final VoidCallback onMonthBefore;

  /// Null in the month it is now.
  final VoidCallback? onMonthAfter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final hours = ref.watch(myHoursProvider(month));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(l10n.hoursTitle),
        PeriodSwitcher(
          name: 'month',
          text: DateFormat.yMMMM(ref.watch(languageCodeProvider)).format(month.toDateTime()),
          beforeTooltip: l10n.hoursMonthBefore,
          afterTooltip: l10n.hoursMonthAfter,
          onBefore: onMonthBefore,
          onAfter: onMonthAfter,
        ),
        ...switch (hours) {
          AsyncData(:final value) => [
            HoursFigures(hours: value),
            if (value.toCheck > 0)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: StatusText.attention(l10n.hoursToCheck(value.toCheck), key: const Key('hours-to-check')),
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
    );
  }
}

/// How many annual days they have left, asking for time off, and what they
/// asked for.
class _TimeOff extends ConsumerWidget {
  const _TimeOff();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final balance = ref.watch(myLeaveProvider(null)).value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(l10n.requestsTimeOff),
        if (balance != null) ...[AnnualLeaveLeft(balance), const SizedBox(height: 14)],
        if (ref.watch(requestRightsProvider).mayAsk)
          PrimaryButton(
            key: const Key('ask-time-off'),
            label: l10n.timeOffAsk,
            icon: VoltIcons.plus,
            tone: ButtonTone.quiet,
            onPressed: () => askForTimeOff(context),
          ),
        SettingRow(
          key: const Key('open-requests'),
          icon: VoltIcons.sun,
          label: l10n.requestsOpen,
          onTap: () => unawaited(context.push(StaffRoutes.requests)),
        ),
      ],
    );
  }
}
