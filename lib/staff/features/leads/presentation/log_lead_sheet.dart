import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../data/desk_leads_repository.dart';
import '../domain/desk_lead.dart';
import 'lead_sheet.dart';
import 'lead_text.dart';

/// Logs a call, a visit or a note about [lead], and the next day to follow
/// them up. True once it is logged.
Future<bool> showLogLeadSheet(BuildContext context, DeskLead lead) async =>
    await showLeadSheet<bool>(context, _LogLeadSheet(lead: lead)) ?? false;

class _LogLeadSheet extends ConsumerStatefulWidget {
  const _LogLeadSheet({required this.lead});

  final DeskLead lead;

  @override
  ConsumerState<_LogLeadSheet> createState() => _LogLeadSheetState();
}

class _LogLeadSheetState extends ConsumerState<_LogLeadSheet> {
  final _body = TextEditingController();
  var _kind = LeadNoteKind.call;
  LocalDate? _followUpOn;
  var _saving = false;
  String? _error;

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(deskLeadsRepositoryProvider).log(widget.lead.id, _kind, _body.text, followUpOn: _followUpOn);
      navigator.pop(true);
    } on Failure catch (failure) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = refusalMessage(l10n, failure);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return LeadSheet(
      title: l10n.leadLog,
      body: l10n.leadLogBody(widget.lead.name),
      saveLabel: l10n.leadLogSave,
      isSaving: _saving,
      onSave: _save,
      error: _error,
      children: [
        LeadChoice<LeadNoteKind>(
          title: l10n.leadLogWhat,
          options: [for (final kind in LeadNoteKind.logged) (kind, leadNoteName(l10n, kind))],
          selected: _kind,
          onSelected: _saving ? null : (kind) => setState(() => _kind = kind),
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('lead-note'),
          controller: _body,
          enabled: !_saving,
          maxLength: 1000,
          minLines: 2,
          maxLines: 5,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) => setState(() => _error = null),
          decoration: InputDecoration(labelText: l10n.leadKindNote, counterText: ''),
        ),
        const SizedBox(height: 12),
        FollowUpDayField(
          day: _followUpOn,
          onChanged: _saving ? null : (day) => setState(() => _followUpOn = day),
          help: switch (widget.lead.nextFollowUpOn) {
            final day? when _followUpOn == null => l10n.leadLogDayStays(ref.watch(dateTextProvider).weekdayDate(day)),
            _ => null,
          },
        ),
      ],
    );
  }
}
