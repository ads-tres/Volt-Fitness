import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../../../core/day_field.dart';

/// The next day to follow a lead up, from today on, or none.
class FollowUpDayField extends ConsumerWidget {
  const FollowUpDayField({super.key, required this.day, required this.onChanged, this.help, this.error});

  final LocalDate? day;

  /// Null while saving.
  final ValueChanged<LocalDate?>? onChanged;
  final String? help;
  final String? error;

  Future<void> _pick(BuildContext context, WidgetRef ref) async {
    final today = ref.read(todayProvider);
    final chosen = day;
    final picked = await showDatePicker(
      context: context,
      initialDate: (chosen == null || chosen.compareTo(today) < 0 ? today : chosen).toDateTime(),
      firstDate: today.toDateTime(),
      lastDate: today.addDays(365).toDateTime(),
    );
    if (picked != null) onChanged?.call(LocalDate.of(picked));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.leadFollowUpOn, style: textTheme.titleSmall),
        const SizedBox(height: 6),
        DayField(
          key: const Key('lead-follow-up'),
          text: day == null ? l10n.leadNoDay : ref.watch(dateTextProvider).weekdayDate(day!),
          hasError: error != null,
          onTap: onChanged == null ? null : () => _pick(context, ref),
          clearTooltip: l10n.leadNoDay,
          onClear: day == null || onChanged == null ? null : () => onChanged!(null),
        ),
        if (error ?? help case final note?) ...[
          const SizedBox(height: 6),
          Text(
            note,
            style: textTheme.bodySmall?.copyWith(color: error == null ? AppColors.textSecondary : AppColors.attention),
          ),
        ],
      ],
    );
  }
}
