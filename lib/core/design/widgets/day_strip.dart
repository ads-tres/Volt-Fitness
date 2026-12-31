import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../time/date_text.dart';
import '../../time/local_date.dart';
import '../tokens.dart';

/// Days to choose from, seven to the width, the chosen one in ink. More of
/// them scroll sideways.
class DayStrip extends ConsumerWidget {
  const DayStrip({super.key, required this.days, required this.selected, required this.onSelected, this.isQuiet});

  final List<LocalDate> days;
  final LocalDate selected;
  final ValueChanged<LocalDate> onSelected;

  /// Whether there is nothing on a day, so it is shown fainter.
  final bool Function(LocalDate day)? isQuiet;

  static const _gap = 6.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dates = ref.watch(dateTextProvider);
    return LayoutBuilder(
      builder: (context, constraints) {
        // A little of the eighth shows when there are more to scroll to.
        final fit = days.length > 7 ? 7.35 : 7.0;
        final width = (constraints.maxWidth - _gap * 6) / fit;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: Row(
            spacing: _gap,
            children: [
              for (final day in days)
                _Day(
                  key: Key('day-${day.toIso()}'),
                  width: width,
                  weekday: dates.weekday(day),
                  number: dates.dayNumber(day),
                  semanticLabel: dates.weekdayDate(day),
                  selected: day == selected,
                  quiet: isQuiet?.call(day) ?? false,
                  onTap: () => onSelected(day),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({
    super.key,
    required this.width,
    required this.weekday,
    required this.number,
    required this.semanticLabel,
    required this.selected,
    required this.quiet,
    required this.onTap,
  });

  final double width;
  final String weekday;
  final String number;
  final String semanticLabel;
  final bool selected;
  final bool quiet;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final ink = selected
        ? Colors.white
        : quiet
        ? AppColors.textSecondary
        : AppColors.ink;
    return Semantics(
      label: semanticLabel,
      selected: selected,
      button: true,
      excludeSemantics: true,
      child: Material(
        color: selected ? AppColors.ink : AppColors.press,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: width,
            height: 64,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(weekday, style: textTheme.labelSmall?.copyWith(color: ink)),
                    const SizedBox(height: 3),
                    Text(
                      number,
                      textAlign: TextAlign.center,
                      style: textTheme.titleMedium?.copyWith(fontSize: 17, height: 20 / 17, color: ink),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
