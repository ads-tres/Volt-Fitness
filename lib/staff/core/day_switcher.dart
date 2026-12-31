import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/design/volt_icons.dart';
import '../../core/design/widgets/day_strip.dart';
import '../../core/design/widgets/surfaces.dart';
import '../../core/localization/l10n.dart';
import '../../core/time/clock.dart';
import '../../core/time/date_text.dart';
import '../../core/time/local_date.dart';

/// The day a list shows, out of the week from today. A day further away,
/// from [DayPicker], comes after today, with the days that follow it.
class DaySwitcher extends ConsumerWidget {
  const DaySwitcher({super.key, required this.day, required this.onChanged});

  /// Null is today, also once midnight has passed.
  final LocalDate? day;
  final ValueChanged<LocalDate?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final shown = day ?? today;
    final away = today.daysUntil(shown);
    final isNear = away >= 0 && away < 7;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DayStrip(
          days: isNear
              ? [for (var after = 0; after < 7; after++) today.addDays(after)]
              : [
                  today,
                  for (var after = 0; after < 6; after++)
                    if (shown.addDays(after) != today) shown.addDays(after),
                ],
          selected: shown,
          onSelected: (day) => onChanged(day == today ? null : day),
        ),
        if (!isNear) ...[
          const SizedBox(height: 14),
          // The strip says the day but not its month.
          Text(ref.watch(dateTextProvider).weekdayDate(shown), style: Theme.of(context).textTheme.titleMedium),
        ],
      ],
    );
  }
}

/// Opens a calendar to choose any day within a year, with the key
/// `{name}-day`.
class DayPicker extends ConsumerWidget {
  const DayPicker({super.key, required this.name, required this.day, required this.onChanged});

  final String name;

  /// As in [DaySwitcher].
  final LocalDate? day;
  final ValueChanged<LocalDate?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    return RoundButton(
      key: Key('$name-day'),
      icon: VoltIcons.calendar,
      tooltip: context.l10n.deskOtherDay,
      onPressed: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: (day ?? today).toDateTime(),
          firstDate: today.addDays(-365).toDateTime(),
          lastDate: today.addDays(365).toDateTime(),
        );
        if (picked == null || !context.mounted) return;
        final chosen = LocalDate.of(picked);
        onChanged(chosen == today ? null : chosen);
      },
    );
  }
}
