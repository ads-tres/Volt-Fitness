import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/day_strip.dart';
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
import '../data/rota_repository.dart';
import '../domain/rota.dart';
import '../domain/shifts.dart';
import 'request_text.dart';
import 'rota_widgets.dart';
import 'shift_text.dart';

/// Who works when, a week at a time, for owners, managers and accountants:
/// on the day chosen, who works, who has time off and who doesn't work. A
/// person opens their week, where it is changed.
class RotaPage extends ConsumerStatefulWidget {
  const RotaPage({super.key});

  @override
  ConsumerState<RotaPage> createState() => _RotaPageState();
}

class _RotaPageState extends ConsumerState<RotaPage> {
  late LocalDate _day = ref.read(todayProvider);

  /// Null is every branch.
  int? _branchId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final dates = ref.watch(dateTextProvider);
    final today = ref.watch(todayProvider);
    final monday = mondayOf(_day);
    final provider = rotaProvider((monday: monday, branchId: _branchId));
    final week = ref.watch(provider);
    final lastDay = week.value?.lastDay ?? today.addDays(27);
    return Scaffold(
      appBar: PageBar(title: l10n.rotaTitle),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(provider.future).then((_) {}, onError: (_) {}),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            BranchChoice(selected: _branchId, onSelected: (id) => setState(() => _branchId = id)),
            PeriodSwitcher(
              name: 'week',
              text: '${dates.dayMonth(monday)} – ${dates.dayMonth(monday.addDays(6))}',
              beforeTooltip: l10n.rotaWeekBefore,
              afterTooltip: l10n.rotaWeekAfter,
              onBefore: () => setState(() => _day = _day.addDays(-7)),
              // Shifts are made four weeks ahead.
              onAfter: monday.addDays(7).compareTo(lastDay) > 0 ? null : () => setState(() => _day = _day.addDays(7)),
            ),
            if (monday != mondayOf(today))
              Center(
                child: PrimaryButton(
                  key: const Key('this-week'),
                  label: l10n.rotaThisWeek,
                  tone: ButtonTone.quiet,
                  compact: true,
                  onPressed: () => setState(() => _day = today),
                ),
              ),
            const SizedBox(height: 10),
            DayStrip(
              days: [for (var after = 0; after < 7; after++) monday.addDays(after)],
              selected: _day,
              onSelected: (day) => setState(() => _day = day),
            ),
            const SizedBox(height: 20),
            ...switch (week) {
              AsyncError(:final error) => [
                LoadFailedCard(
                  failure: error is Failure ? error : const UnexpectedFailure(),
                  onRetry: () => ref.invalidate(provider),
                ),
              ],
              AsyncValue(:final value?) => _dayOf(value, today),
              _ => const [listLoading],
            },
          ],
        ),
      ),
    );
  }

  List<Widget> _dayOf(RotaWeek week, LocalDate today) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    if (week.people.isEmpty) return [EmptyNote(l10n.rotaNobody)];
    List<StaffShift> shiftsOf(RotaPerson person) => person.shiftsOn(_day).where((shift) => !shift.isOff).toList();
    final working = week.people.where((person) => shiftsOf(person).isNotEmpty).toList()
      ..sort((a, b) => shiftsOf(a).first.startsAt.compareTo(shiftsOf(b).first.startsAt));
    final others = week.people.where((person) => !working.contains(person));
    final off = others.where((person) => person.timeOffOn(_day) != null).toList();
    final free = others.where((person) => person.timeOffOn(_day) == null).toList();

    Widget heading(String text) =>
        Padding(padding: const EdgeInsets.only(top: 20), child: SectionHeader(text, space: 4));
    return [
      Text(
        [if (_day == today) l10n.today, dates.weekdayDate(_day)].join(' · '),
        key: const Key('rota-day'),
        style: textTheme.titleMedium,
      ),
      heading(l10n.rotaWorking),
      if (working.isEmpty) EmptyNote(l10n.rotaNobodyWorks),
      for (final person in working)
        _PersonRow(
          person: person,
          day: _day,
          lines: [
            for (final shift in shiftsOf(person)) ...[
              ('${shiftHoursText(dates, shift.startsAt, shift.endsAt)} · ${shift.branch.name}', null),
              ?shiftStanding(l10n, shift),
            ],
          ],
        ),
      if (off.isNotEmpty) ...[
        heading(l10n.requestsTimeOff),
        for (final person in off)
          _PersonRow(
            person: person,
            day: _day,
            lines: [if (person.timeOffOn(_day)?.kind case final kind?) (leaveKindName(l10n, kind), null)],
          ),
      ],
      if (free.isNotEmpty) ...[
        heading(l10n.rotaNotWorking),
        for (final person in free) _PersonRow(person: person, day: _day, lines: const []),
      ],
    ];
  }
}

class _PersonRow extends StatelessWidget {
  const _PersonRow({required this.person, required this.day, required this.lines});

  final RotaPerson person;
  final LocalDate day;
  final List<(String, Color?)> lines;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return LineRow(
      key: Key('rota-${person.person.id}'),
      padding: const EdgeInsets.symmetric(vertical: 12),
      onTap: () => unawaited(context.push(StaffRoutes.personWeek(person.person.id, day.toIso()))),
      child: Row(
        children: [
          Initials(name: person.person.name),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(person.person.name, style: textTheme.titleSmall),
                for (final (text, color) in lines)
                  color == null ? Text(text, style: textTheme.bodySmall) : StatusText(text, color: color),
                Text(
                  [
                    staffRoleName(l10n, person.person.role),
                    if (person.minutes > 0) l10n.rotaInTheWeek(durationText(l10n, person.minutes)),
                  ].join(' · '),
                  style: textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const Chevron(),
        ],
      ),
    );
  }
}
