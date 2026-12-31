import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../../../app/staff_routes.dart';
import '../../../core/page_bar.dart';
import '../../../core/paged_list.dart';
import '../../desk/data/new_member_repository.dart';
import '../data/rota_repository.dart';
import '../domain/rota.dart';
import '../domain/shifts.dart';
import 'answer_dialog.dart';
import 'ask_time_off_sheet.dart';
import 'change_day_sheet.dart';
import 'request_text.dart';
import 'rota_widgets.dart';
import 'set_week_sheet.dart';
import 'shift_text.dart';
import 'shift_tile.dart';
import 'staff_time_sheet.dart';

/// One person's week on the rota, and, for whoever manages them, all there
/// is to change: their usual week, a single day, time off, a shift they
/// weren't needed for after all, and a time they couldn't clock in for.
/// Trainers' shifts follow their Trainer hours. Opens at the week of [day].
class PersonWeekPage extends ConsumerStatefulWidget {
  const PersonWeekPage({super.key, required this.staffId, this.day});

  final int staffId;
  final LocalDate? day;

  @override
  ConsumerState<PersonWeekPage> createState() => _PersonWeekPageState();
}

class _PersonWeekPageState extends ConsumerState<PersonWeekPage> {
  late LocalDate _monday = mondayOf(widget.day ?? ref.read(todayProvider));

  void _say(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _setWeek(ShiftPerson person) async {
    if (await showSetWeekSheet(context, person) && mounted) _say(context.l10n.rotaWeekSaved(person.name));
  }

  Future<void> _changeDay(ShiftPerson person, LocalDate day, List<StaffShift> shifts) async {
    if (!await showChangeDaySheet(context, person, day, shifts) || !mounted) return;
    _say(context.l10n.rotaDaySaved(ref.read(dateTextProvider).weekdayDate(day), person.name));
  }

  Future<void> _addTimeOff(ShiftPerson person, RotaRights rights) async {
    final today = ref.read(todayProvider);
    final given = await showGiveTimeOffSheet(
      context,
      person,
      from: _monday.compareTo(today) > 0 ? _monday : today,
      // What has passed of their own, a manager can't change.
      mayBePast: rights.mayCorrect(person.id),
    );
    if (given && mounted) _say(context.l10n.deskTimeOffAdded(person.name));
  }

  Future<void> _openTrainerHours() async {
    // The page may be left before the hours are.
    final container = ProviderScope.containerOf(context, listen: false);
    await context.push(StaffRoutes.hoursOfTrainer(widget.staffId));
    reloadRota(container.invalidate);
  }

  /// Asks once more, then does it and says so.
  Future<void> _confirm({
    required String name,
    required String title,
    required List<String> body,
    required String action,
    required String done,
    required Future<void> Function(RotaRepository rota, String? note) change,
    bool asksWhy = false,
  }) async {
    final container = ProviderScope.containerOf(context, listen: false);
    final rota = ref.read(rotaRepositoryProvider);
    final isDone = await askToAnswer(
      context,
      name: name,
      title: title,
      body: body,
      confirmLabel: action,
      asksWhy: asksWhy,
      noteLabel: context.l10n.cashNote,
      noteHelp: context.l10n.rotaNoteSeen,
      answer: (note) async {
        try {
          await change(rota, note);
          reloadRota(container.invalidate);
        } on NetworkFailure {
          // It may have been done although the answer was lost.
          reloadRota(container.invalidate);
          rethrow;
        }
      },
    );
    if (isDone && mounted) _say(done);
  }

  Future<void> _takeOff(StaffShift shift) => _confirm(
    name: 'take-off',
    title: context.l10n.rotaTakeOffTitle,
    body: [context.l10n.rotaTakeOffBody],
    action: context.l10n.rotaTakeOff,
    done: context.l10n.rotaTakenOff,
    asksWhy: true,
    change: (rota, note) => rota.takeOff(shift.id, note: note),
  );

  Future<void> _putBack(StaffShift shift) => _confirm(
    name: 'put-back',
    title: context.l10n.rotaPutBackTitle,
    body: [context.l10n.rotaPutBackBody],
    action: context.l10n.rotaPutBack,
    done: context.l10n.rotaPutBackDone,
    change: (rota, _) => rota.undo(shift.id),
  );

  /// The changed shifts to come of one day go together.
  Future<void> _undoDay(List<StaffShift> changed) => _confirm(
    name: 'undo',
    title: context.l10n.rotaUndoTitle,
    body: [
      context.l10n.rotaUndoBody,
      for (final name in {...changed.map((shift) => shift.swappedWith).nonNulls}) context.l10n.rotaUndoSwapped(name),
    ],
    action: context.l10n.rotaUndo,
    done: context.l10n.rotaUndone,
    change: (rota, _) => rota.undo(changed.first.id),
  );

  Future<void> _removeTimeOff(RotaTimeOff off) => _confirm(
    name: 'remove-time-off',
    title: context.l10n.deskTimeOffRemove,
    body: [context.l10n.rotaTimeOffRemoveBody],
    action: context.l10n.deskTimeOffRemove,
    done: context.l10n.deskTimeOffRemoved,
    change: (rota, _) => rota.removeTimeOff(off.id),
  );

  Future<void> _recordTime(ShiftPerson person, StaffShift shift) async {
    final now = ref.read(clockProvider)();
    final recorded = await showRecordTimeSheet(
      context,
      person: (id: person.id, name: person.name),
      branchId: shift.branch.id,
      inAt: shift.startsAt,
      outAt: shift.isOverAt(now) ? shift.endsAt : null,
    );
    if (recorded != null && mounted) _say(context.l10n.timesRecordedDone(recorded));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final dates = ref.watch(dateTextProvider);
    final today = ref.watch(todayProvider);
    // Every branch's: a day is changed as a whole.
    final provider = rotaProvider((monday: _monday, branchId: null));
    final week = ref.watch(provider);
    final person = week.value?.people.where((each) => each.person.id == widget.staffId).firstOrNull;
    final lastDay = week.value?.lastDay ?? today.addDays(27);
    return Scaffold(
      appBar: PageBar(title: person?.person.name ?? l10n.rotaTitle),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(provider.future).then((_) {}, onError: (_) {}),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            PeriodSwitcher(
              name: 'week',
              text: '${dates.dayMonth(_monday)} – ${dates.dayMonth(_monday.addDays(6))}',
              beforeTooltip: l10n.rotaWeekBefore,
              afterTooltip: l10n.rotaWeekAfter,
              onBefore: () => setState(() => _monday = _monday.addDays(-7)),
              onAfter: _monday.addDays(7).compareTo(lastDay) > 0
                  ? null
                  : () => setState(() => _monday = _monday.addDays(7)),
            ),
            ...switch (week) {
              AsyncError(:final error) => [
                LoadFailedCard(
                  failure: error is Failure ? error : const UnexpectedFailure(),
                  onRetry: () => ref.invalidate(provider),
                ),
              ],
              AsyncValue(value: _?) when person != null => _week(person, today, lastDay),
              AsyncValue(value: _?) => [Text(l10n.rotaGone, style: Theme.of(context).textTheme.bodyMedium)],
              _ => const [listLoading],
            },
          ],
        ),
      ),
    );
  }

  List<Widget> _week(RotaPerson week, LocalDate today, LocalDate lastDay) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final now = ref.read(clockProvider)();
    final rights = ref.watch(rotaRightsProvider);
    final person = week.person;
    final isTrainer = person.role == 'trainer';
    final mayPlan = rights.mayPlan(person.id) && !isTrainer;
    final mayCorrect = rights.mayCorrect(person.id);

    List<Widget> dayOf(LocalDate day) {
      final shifts = week.shiftsOn(day);
      final off = week.timeOffOn(day);
      final changed = shifts.where((shift) => shift.changed && !shift.hasStartedAt(now)).toList();
      final mayChange = mayPlan && off == null && day.compareTo(today) >= 0 && day.compareTo(lastDay) <= 0;
      return [
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  [if (day == today) l10n.today, dates.weekdayDate(day)].join(' · '),
                  style: textTheme.titleSmall,
                ),
              ),
              if (mayChange)
                RoundButton(
                  key: Key('change-${day.toIso()}'),
                  icon: VoltIcons.edit,
                  tooltip: l10n.rotaChangeDay,
                  onPressed: () => _changeDay(person, day, shifts),
                ),
            ],
          ),
        ),
        if (off != null)
          Text(l10n.requestsTimeOff, style: textTheme.bodyMedium)
        else if (shifts.where((shift) => !shift.isOff).isEmpty)
          Text(l10n.rotaNoShift, style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
        if (shifts.isNotEmpty) const SizedBox(height: 6),
        for (final shift in shifts)
          ShiftTile(
            shift: shift,
            showDay: false,
            actions: [
              if (mayCorrect && shift.hasStartedAt(now)) ...[
                if (rights.mayRecord && (shift.state == ShiftState.missed || shift.state == ShiftState.late))
                  PrimaryButton(
                    key: Key('record-${shift.id}'),
                    label: l10n.timesRecord,
                    tone: ButtonTone.quiet,
                    compact: true,
                    onPressed: () => _recordTime(person, shift),
                  ),
                if (!shift.isOff && _countsAgainstThem(shift))
                  PrimaryButton(
                    key: Key('take-off-${shift.id}'),
                    label: l10n.rotaTakeOff,
                    tone: ButtonTone.quiet,
                    compact: true,
                    onPressed: () => _takeOff(shift),
                  ),
                // One taken off for time off comes back with its removal.
                if (shift.isOff && shift.changed && off == null)
                  PrimaryButton(
                    key: Key('put-back-${shift.id}'),
                    label: l10n.rotaPutBack,
                    tone: ButtonTone.quiet,
                    compact: true,
                    onPressed: () => _putBack(shift),
                  ),
              ],
            ],
          ),
        if (mayPlan && changed.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: PrimaryButton(
              key: Key('undo-${day.toIso()}'),
              label: l10n.rotaUndo,
              icon: VoltIcons.undo,
              tone: ButtonTone.quiet,
              compact: true,
              onPressed: () => _undoDay(changed),
            ),
          ),
      ];
    }

    return [
      LineRow(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              [staffRoleName(l10n, person.role), l10n.rotaInTheWeek(durationText(l10n, week.minutes))].join(' · '),
              key: const Key('week-summary'),
              style: textTheme.titleSmall,
            ),
            if (isTrainer) ...[
              const SizedBox(height: 6),
              Text(l10n.rotaTrainer, style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
            ],
            const SizedBox(height: 14),
            PairGrid(
              children: [
                if (mayPlan) ...[
                  PrimaryButton(
                    key: const Key('set-week'),
                    label: l10n.rotaSetWeek,
                    icon: VoltIcons.calendar,
                    tone: ButtonTone.quiet,
                    compact: true,
                    onPressed: () => _setWeek(person),
                  ),
                  PrimaryButton(
                    key: const Key('add-time-off'),
                    label: l10n.deskTimeOffAdd,
                    icon: VoltIcons.sun,
                    tone: ButtonTone.quiet,
                    compact: true,
                    onPressed: () => _addTimeOff(person, rights),
                  ),
                ],
                if (isTrainer && ref.watch(deskRolesProvider).mayManageTrainers)
                  PrimaryButton(
                    key: const Key('open-trainer-hours'),
                    label: l10n.deskTrainerHours,
                    icon: VoltIcons.clock,
                    tone: ButtonTone.quiet,
                    compact: true,
                    onPressed: _openTrainerHours,
                  ),
              ],
            ),
          ],
        ),
      ),
      SettingRow(
        key: const Key('open-times'),
        icon: VoltIcons.history,
        label: l10n.timesOpen,
        onTap: () => unawaited(context.push(StaffRoutes.staffTimes(staffId: person.id, name: person.name))),
      ),
      for (final off in week.timeOff) ...[
        const SizedBox(height: 8),
        LineRow(
          key: Key('time-off-${off.id}'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(leaveDaysText(dates, off.startsOn, off.endsOn), style: textTheme.titleSmall),
              const SizedBox(height: 2),
              Text(
                off.kind == null ? l10n.requestsTimeOff : leaveKindName(l10n, off.kind!),
                style: textTheme.bodyMedium,
              ),
              if (off.reason case final reason? when reason.isNotEmpty)
                Text(reason, style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
              if (mayPlan && (mayCorrect || off.startsOn.compareTo(today) >= 0))
                PrimaryButton(
                  key: Key('remove-time-off-${off.id}'),
                  label: l10n.deskTimeOffRemove,
                  tone: ButtonTone.quiet,
                  compact: true,
                  onPressed: () => _removeTimeOff(off),
                ),
            ],
          ),
        ),
      ],
      for (var index = 0; index < 7; index++) ...dayOf(_monday.addDays(index)),
    ];
  }

  /// Whether taking it off the rota changes anything for them.
  static bool _countsAgainstThem(StaffShift shift) =>
      shift.state == ShiftState.missed ||
      shift.state == ShiftState.late ||
      shift.minutesLate > 0 ||
      shift.minutesEarly > 0;
}
