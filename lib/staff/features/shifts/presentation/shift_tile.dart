import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../domain/shifts.dart';
import 'shift_text.dart';

/// A shift: its day, when and where it is, how it went, and what there is to
/// know of it, with what can be done about it at the end or under it.
class ShiftTile extends ConsumerWidget {
  const ShiftTile({super.key, required this.shift, this.action, this.actions = const [], this.showDay = true});

  final StaffShift shift;

  /// One short button beside it.
  final Widget? action;

  /// More than one, or longer ones, under it.
  final List<Widget> actions;

  /// Off where the day is over it already, as for a second shift that day.
  final bool showDay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    return LineRow(
      key: Key('shift-${shift.id}'),
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (showDay) ...[DayMark(shift.day), const SizedBox(width: 14)],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      shiftHoursText(dates, shift.startsAt, shift.endsAt),
                      style: shift.isOff
                          ? textTheme.titleSmall?.copyWith(
                              color: AppColors.textSecondary,
                              decoration: TextDecoration.lineThrough,
                            )
                          : textTheme.titleSmall,
                    ),
                    Text('${shift.branch.name} · ${durationText(l10n, shift.minutes)}', style: textTheme.bodySmall),
                    if (shiftStanding(l10n, shift) case (final words, final color)?) StatusText(words, color: color),
                    for (final line in [
                      if (shift.cameAt case final cameAt?)
                        [
                          l10n.shiftCame(dates.time(cameAt)),
                          if (shift.wentAt case final wentAt?) l10n.shiftWent(dates.time(wentAt)),
                        ].join(' · '),
                      if (shift.swappedWith case final name?)
                        l10n.shiftSwapped(name)
                      else if (shift.changed)
                        l10n.shiftChanged,
                      if (shift.note case final note? when note.isNotEmpty) note,
                    ])
                      Text(line, style: textTheme.bodySmall),
                  ],
                ),
              ),
              if (action case final action?) ...[const SizedBox(width: 12), action],
            ],
          ),
          if (actions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: PairGrid(children: actions),
            ),
        ],
      ),
    );
  }
}

/// A day at the start of a row: "Fri" over "1".
class DayMark extends ConsumerWidget {
  const DayMark(this.day, {super.key});

  final LocalDate day;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    return ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 46),
      child: Semantics(
        label: dates.weekdayDate(day),
        excludeSemantics: true,
        child: Column(
          children: [
            Text(dates.weekday(day), style: textTheme.labelSmall?.copyWith(color: AppColors.textSecondary)),
            Text(dates.dayNumber(day), style: textTheme.titleLarge),
          ],
        ),
      ),
    );
  }
}
