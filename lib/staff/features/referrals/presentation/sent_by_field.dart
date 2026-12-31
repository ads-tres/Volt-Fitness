import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/form_sheet.dart';
import '../../desk/presentation/pick_member_sheet.dart';
import '../data/desk_referrals_repository.dart';

String sentByText(AppLocalizations l10n, WhoSentThem? sentBy) => switch (sentBy) {
  SentByMember(:final name) => name,
  SentByCode(:final code) => l10n.deskSentByCode(code),
  null => l10n.deskSentByNobody,
};

/// Finds who sent someone, by name or phone, or by the invite code they
/// gave. Null when the sheet was closed.
Future<WhoSentThem?> showPickSenderSheet(BuildContext context) => showFormSheet<WhoSentThem>(
  context,
  Builder(
    builder: (context) {
      final l10n = context.l10n;
      final navigator = Navigator.of(context);
      return PickMemberSheet(
        title: l10n.deskSentByTitle,
        help: l10n.deskSentByHelp,
        searchLabel: l10n.deskSentBySearch,
        onPicked: (member) => navigator.pop(SentByMember(member.id, member.name)),
        // Six letters may be a name as well, so it is offered, not assumed.
        otherChoice: (typed) => switch (SentByCode.from(typed)) {
          final sentBy? => TileLine(
            child: ListTile(
              key: const Key('use-invite-code'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(VoltIcons.gift),
              title: Text(l10n.deskUseInviteCode(sentBy.code)),
              onTap: () => navigator.pop(sentBy),
            ),
          ),
          null => null,
        },
      );
    },
  ),
);

/// Who sent the person in a form: nobody until one is chosen.
class SentByField extends StatelessWidget {
  const SentByField({super.key, required this.sentBy, required this.onChanged, this.error});

  final WhoSentThem? sentBy;

  /// Null while saving.
  final ValueChanged<WhoSentThem?>? onChanged;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TileLine(
          child: ListTile(
            key: const Key('sent-by'),
            contentPadding: EdgeInsets.zero,
            leading: const Icon(VoltIcons.gift),
            title: Text(l10n.leadSentBy),
            subtitle: Text(sentByText(l10n, sentBy)),
            trailing: sentBy == null
                ? const Icon(VoltIcons.search)
                : IconButton(
                    key: const Key('clear-sent-by'),
                    tooltip: l10n.deskSentByClear,
                    onPressed: onChanged == null ? null : () => onChanged!(null),
                    icon: const Icon(VoltIcons.close),
                  ),
            onTap: onChanged == null
                ? null
                : () async {
                    final picked = await showPickSenderSheet(context);
                    if (picked != null && context.mounted) onChanged!(picked);
                  },
          ),
        ),
        if (error case final error?) Text(error, style: textTheme.bodySmall?.copyWith(color: AppColors.attention)),
      ],
    );
  }
}
