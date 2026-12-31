import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../../localization/l10n.dart';
import '../../localization/locale_controller.dart';
import '../../money/agreed_parts.dart';
import '../../time/date_text.dart';
import '../tokens.dart';
import '../volt_icons.dart';
import 'surfaces.dart';

String partStatusName(AppLocalizations l10n, PartStatus status) => switch (status) {
  PartStatus.paid => l10n.partPaid,
  PartStatus.late => l10n.partLate,
  PartStatus.dueToday => l10n.partDueToday,
  PartStatus.upcoming => l10n.partUpcoming,
  PartStatus.unknown => l10n.statusUnknown,
};

/// What is paid in parts: each part's day, amount and whether it is paid,
/// late or still to come.
class AgreedPartsList extends ConsumerWidget {
  const AgreedPartsList({super.key, required this.agreed});

  final AgreedParts agreed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final languageCode = ref.watch(languageCodeProvider);
    return Column(
      key: const Key('agreed-parts'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.partsTitle, style: textTheme.titleSmall),
        const SizedBox(height: 6),
        for (final (index, part) in agreed.parts.indexed)
          LineRow(
            padding: const EdgeInsets.symmetric(vertical: 10),
            lineAbove: index == 0,
            child: Row(
              children: [
                switch (part.status) {
                  PartStatus.paid => const IconCircle.success(size: 30),
                  PartStatus.late => const IconCircle.attention(icon: VoltIcons.alert, size: 30),
                  _ => const IconCircle(icon: VoltIcons.clock, size: 30, color: AppColors.textSecondary),
                },
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(dates.date(part.dueOn), style: textTheme.labelLarge),
                      Text(
                        partStatusName(l10n, part.status),
                        style: textTheme.bodySmall?.copyWith(
                          color: switch (part.status) {
                            PartStatus.late => AppColors.attention,
                            PartStatus.paid => AppColors.success,
                            _ => null,
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(part.amount.format(languageCode), style: textTheme.labelLarge),
                    // Paid some of, but not all.
                    if (part.owed.amountMinor > 0 && part.owed != part.amount)
                      Text(l10n.partLeft(part.owed.format(languageCode)), style: textTheme.bodySmall),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}
