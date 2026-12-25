import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../core/form_sheet.dart';
import '../../member/data/member_profile_repository.dart';
import '../data/desk_referrals_repository.dart';
import 'sent_by_field.dart';

/// Records who sent [member], before their first plan. Answers the name of
/// the member who did, or null when nothing was recorded.
Future<String?> showSetSenderSheet(BuildContext context, DeskMemberProfile member) =>
    showFormSheet<String>(context, _SetSenderSheet(member: member));

class _SetSenderSheet extends ConsumerStatefulWidget {
  const _SetSenderSheet({required this.member});

  final DeskMemberProfile member;

  @override
  ConsumerState<_SetSenderSheet> createState() => _SetSenderSheetState();
}

class _SetSenderSheetState extends ConsumerState<_SetSenderSheet> {
  WhoSentThem? _sentBy;
  var _saving = false;
  String? _refused;
  String? _error;

  Future<void> _save(WhoSentThem sentBy) async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    setState(() {
      _saving = true;
      _refused = null;
      _error = null;
    });
    try {
      final member = await ref.read(deskReferralsRepositoryProvider).record(widget.member.id, sentBy);
      navigator.pop(member.sentBy?.name ?? sentByText(l10n, sentBy));
    } on Failure catch (failure) {
      if (!mounted) return;
      final refused = failure is ValidationFailure ? WhoSentThem.refusalIn(failure.fieldErrors) : null;
      setState(() {
        _saving = false;
        _refused = refused;
        _error = refused == null ? refusalMessage(l10n, failure) : null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return FormSheet(
      name: 'sender',
      title: l10n.deskSetSender,
      body: l10n.deskSetSenderBody(widget.member.name),
      saveLabel: l10n.deskSetSender,
      isSaving: _saving,
      onSave: switch (_sentBy) {
        final sentBy? => () => _save(sentBy),
        null => null,
      },
      error: _error,
      children: [
        SentByField(
          sentBy: _sentBy,
          error: _refused,
          onChanged: _saving
              ? null
              : (sentBy) => setState(() {
                  _sentBy = sentBy;
                  _refused = null;
                  _error = null;
                }),
        ),
      ],
    );
  }
}
