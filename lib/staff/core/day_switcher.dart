import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/localization/l10n.dart';
import '../../core/time/clock.dart';
import '../../core/time/date_text.dart';
import '../../core/time/local_date.dart';

/// The day a list shows, with the days before and after it, and any other
/// day from a calendar. The buttons have the keys `{name}-day-before`,
/// `{name}-day` and `{name}-day-after`.
class DaySwitcher extends ConsumerWidget {
  const DaySwitcher({super.key, required this.name, required this.day, required this.onChanged});

  final String name;

  /// Null is today, also once midnight has passed.
  final LocalDate? day;
  final ValueChanged<LocalDate?> onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final today = ref.watch(todayProvider);
    final shown = day ?? today;
    void show(LocalDate day) => onChanged(day == today ? null : day);

    Future<void> pick() async {
      final picked = await showDatePicker(
        context: context,
        initialDate: shown.toDateTime(),
        firstDate: today.addDays(-365).toDateTime(),
        lastDate: today.addDays(365).toDateTime(),
      );
      if (picked != null && context.mounted) show(LocalDate.of(picked));
    }

    return Row(
      children: [
        IconButton(
          key: Key('$name-day-before'),
          tooltip: l10n.deskDayBefore,
          onPressed: () => show(shown.addDays(-1)),
          icon: const Icon(Icons.chevron_left_rounded),
        ),
        Expanded(
          child: TextButton(
            key: Key('$name-day'),
            onPressed: pick,
            child: Text(
              [if (shown == today) l10n.today, ref.watch(dateTextProvider).weekdayDate(shown)].join(' · '),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
        ),
        IconButton(
          key: Key('$name-day-after'),
          tooltip: l10n.deskDayAfter,
          onPressed: () => show(shown.addDays(1)),
          icon: const Icon(Icons.chevron_right_rounded),
        ),
      ],
    );
  }
}
