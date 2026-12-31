import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/time/date_text.dart';
import '../domain/shifts.dart';
import 'shift_text.dart';

/// When and where a shift is, how it went, and what there is to know of it,
/// with what can be done about it under it.
class ShiftTile extends ConsumerWidget {
  const ShiftTile({super.key, required this.shift, this.actions = const []});

  final StaffShift shift;
  final List<Widget> actions;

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
            Text(
              shiftHoursText(dates, shift.startsAt, shift.endsAt),
              style: shift.isOff
                  ? textTheme.titleMedium?.copyWith(
                      color: AppColors.textSecondary,
                      decoration: TextDecoration.lineThrough,
                    )
                  : textTheme.titleMedium,
            ),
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
            if (actions.isNotEmpty) Wrap(spacing: 8, children: actions),
          ],
        ),
      ),
    );
  }
}
