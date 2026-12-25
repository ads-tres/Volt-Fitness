import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/time/local_date.dart';
import '../../../core/paged_list.dart';
import '../../../core/form_sheet.dart';
import '../../desk/data/new_member_repository.dart';
import '../data/desk_leads_repository.dart';
import '../domain/desk_lead.dart';
import 'follow_up_day_field.dart';

/// Sets the day to follow [lead] up, and, for owners and managers, who
/// does: only they may list the staff. True once it is saved.
Future<bool> showFollowUpSheet(BuildContext context, DeskLead lead) async =>
    await showFormSheet<bool>(context, _FollowUpSheet(lead: lead)) ?? false;

class _FollowUpSheet extends ConsumerStatefulWidget {
  const _FollowUpSheet({required this.lead});

  final DeskLead lead;

  @override
  ConsumerState<_FollowUpSheet> createState() => _FollowUpSheetState();
}

class _FollowUpSheetState extends ConsumerState<_FollowUpSheet> {
  late LocalDate? _day = widget.lead.nextFollowUpOn;
  late int? _staffId = widget.lead.assignedTo?.id;
  var _saving = false;
  String? _error;

  Future<void> _save() async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(deskLeadsRepositoryProvider)
          .followUp(
            widget.lead.id,
            _day,
            assignTo: _staffId == widget.lead.assignedTo?.id ? null : (staffId: _staffId),
          );
      navigator.pop(true);
    } on Failure catch (failure) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _error = refusalMessage(l10n, failure);
      });
    }
  }

  void _change(VoidCallback change) => setState(() {
    change();
    _error = null;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lead = widget.lead;
    final mayAssign = ref.watch(deskRolesProvider).mayManageTrainers;
    return FormSheet(
      name: 'lead',
      title: l10n.leadFollowUp,
      body: mayAssign ? l10n.leadFollowUpBody : l10n.leadFollowUpDayBody,
      saveLabel: l10n.leadFollowUpSave,
      isSaving: _saving,
      onSave: _save,
      error: _error,
      children: [
        FollowUpDayField(day: _day, onChanged: _saving ? null : (day) => _change(() => _day = day)),
        if (mayAssign) ...[
          const SizedBox(height: 16),
          switch (ref.watch(leadFollowersProvider(lead.branch?.id))) {
            AsyncData(:final value) => FormChoice<int?>(
              title: l10n.leadAssignedTo,
              options: [
                (null, l10n.leadNobody),
                // Whoever has it now, also when they left or changed branch.
                if (lead.assignedTo case final now? when !value.any((staff) => staff.id == now.id)) (now.id, now.name),
                for (final staff in value) (staff.id, staff.name),
              ],
              selected: _staffId,
              onSelected: _saving ? null : (staffId) => _change(() => _staffId = staffId),
            ),
            AsyncError(:final error) => LoadFailedCard(
              failure: error is Failure ? error : const UnexpectedFailure(),
              onRetry: () => ref.invalidate(leadFollowersProvider(lead.branch?.id)),
            ),
            _ => listLoading,
          },
        ],
      ],
    );
  }
}
