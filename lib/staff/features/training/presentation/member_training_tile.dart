import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/dial.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/time/date_text.dart';
import '../../../../l10n/app_localizations.dart';
import '../../payments/presentation/agree_parts_sheet.dart';
import '../domain/desk_training.dart';

String deskTrainingStatus(AppLocalizations l10n, DeskTrainingStatus status) => switch (status) {
  DeskTrainingStatus.upcoming => l10n.trainingStatusUpcoming,
  DeskTrainingStatus.active => l10n.trainingStatusActive,
  DeskTrainingStatus.usedUp => l10n.trainingStatusUsedUp,
  DeskTrainingStatus.expired => l10n.trainingStatusExpired,
  DeskTrainingStatus.cancelled => l10n.memberStatusCancelled,
  DeskTrainingStatus.unknown => l10n.statusUnknown,
};

/// A member's training in a list: its trainer, the sessions left, its last
/// day, and what is owed on it. [showMember] is for lists of everyone's.
class MemberTrainingTile extends ConsumerWidget {
  const MemberTrainingTile({super.key, required this.training, required this.onTap, this.showMember = false});

  final DeskTraining training;
  final VoidCallback onTap;
  final bool showMember;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final dates = ref.watch(dateTextProvider);
    final due = training.money?.due;
    final running = training.status == DeskTrainingStatus.active || training.status == DeskTrainingStatus.upcoming;
    final owes = due != null && training.owes ? l10n.deskOwes(due.format(ref.watch(languageCodeProvider))) : null;
    return OpenRow(
      onTap: onTap,
      leading: Dial(
        size: 52,
        total: training.sessionsCount,
        left: running ? training.sessionsLeftToBook : 0,
        color: AppColors.ink,
        child: ExcludeSemantics(child: DialNumber('${running ? training.sessionsLeftToBook : 0}', size: 17)),
      ),
      title: showMember ? training.memberName : '${training.name} · ${deskTrainingStatus(l10n, training.status)}',
      subtitle: [
        if (showMember)
          '${training.name} · ${l10n.deskWithTrainer(training.trainerName)}'
        else
          l10n.trainingWith(training.trainerName),
        if (running) l10n.trainingLeftToBook(training.sessionsLeftToBook, training.sessionsCount),
        '${dates.date(training.startsOn)} – ${dates.date(training.endsOn)}',
        if (training.parts case final parts?)
          ?partsInShort(l10n, dates, ref.watch(languageCodeProvider), sale: training.name, parts: parts),
      ].join('\n'),
      below: owes == null ? null : StatusText.attention(owes),
    );
  }
}
