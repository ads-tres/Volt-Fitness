import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/utils/ethiopian_phone.dart';
import '../domain/desk_numbers.dart';

/// The members to call: plans ending soon and visit packs nearly used,
/// with what each owes for those who see money. Tapping one dials them.
class MembersToCall extends ConsumerWidget {
  const MembersToCall({super.key, required this.members});

  final List<MemberToCall> members;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final languageCode = ref.watch(languageCodeProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(l10n.numbersToCall, space: 4),
        if (members.isEmpty) EmptyNote(l10n.numbersNoOneToCall),
        for (final member in members)
          LineRow(
            padding: const EdgeInsets.symmetric(vertical: 11),
            child: Row(
              children: [
                Initials(name: member.name),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(member.name, style: textTheme.titleSmall),
                      Text(
                        [
                          member.planName,
                          l10n.numbersEnds(dates.date(member.endsOn)),
                          if (member.visitsLeft case final visits?) l10n.visitsLeft(visits),
                        ].join(' · '),
                        style: textTheme.bodySmall,
                      ),
                      if (member.balanceDue case final owed? when owed.amountMinor > 0)
                        Text(
                          l10n.deskOwes(owed.format(languageCode)),
                          style: textTheme.bodySmall?.copyWith(color: AppColors.attention),
                        ),
                    ],
                  ),
                ),
                if (member.phone.isNotEmpty) ...[
                  const SizedBox(width: 12),
                  RoundButton(
                    icon: VoltIcons.call,
                    tooltip: l10n.numbersCall(EthiopianPhone.format(member.phone)),
                    onPressed: () => unawaited(launchUrl(Uri(scheme: 'tel', path: member.phone))),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}
