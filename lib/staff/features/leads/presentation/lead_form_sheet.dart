import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/time/local_date.dart';
import '../../../app/staff_routes.dart';
import '../../../core/desk_session.dart';
import '../../../core/form_sheet.dart';
import '../../gym/data/branches_repository.dart';
import '../../referrals/data/desk_referrals_repository.dart';
import '../../referrals/presentation/sent_by_field.dart';
import '../data/desk_leads_repository.dart';
import '../domain/desk_lead.dart';
import 'follow_up_day_field.dart';
import 'lead_text.dart';

/// Adds someone who asked about joining, filled in from what was [typed] in
/// search, says what came of it and opens their page. A phone that already
/// has a lead is added to that one.
Future<void> addLead(BuildContext context, {String typed = ''}) async {
  final lead = await showFormSheet<DeskLead>(context, _LeadFormSheet(typed: typed));
  if (lead == null || !context.mounted) return;
  reloadLeads(ProviderScope.containerOf(context, listen: false).invalidate);
  final l10n = context.l10n;
  final said = switch (lead.history) {
    // At a branch the staff member doesn't work at.
    null => l10n.leadAskedElsewhere(lead.name),
    [] => l10n.leadAdded,
    _ => l10n.leadAskedAgain(lead.name),
  };
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(said)));
  if (lead.history != null) await context.push(StaffRoutes.lead(lead.id));
}

/// Changes who [lead] is, where they came from or what they want. True once
/// it is saved.
Future<bool> showChangeLeadSheet(BuildContext context, DeskLead lead) async =>
    await showFormSheet<DeskLead>(context, _LeadFormSheet(changing: lead)) != null;

class _LeadFormSheet extends ConsumerStatefulWidget {
  const _LeadFormSheet({this.typed = '', this.changing});

  final String typed;

  /// Null to add one.
  final DeskLead? changing;

  @override
  ConsumerState<_LeadFormSheet> createState() => _LeadFormSheetState();
}

class _LeadFormSheetState extends ConsumerState<_LeadFormSheet> {
  static const _shownByField = {
    'full_name',
    'phone',
    'email',
    'source',
    'interest',
    'branch_id',
    'next_follow_up_on',
    ...WhoSentThem.fields,
  };

  late final _name = TextEditingController(text: widget.changing?.name);
  final _phone = TextEditingController();
  late final _email = TextEditingController(text: widget.changing?.email);
  late final _interest = TextEditingController(text: widget.changing?.interest);
  late LeadSource _source = widget.changing?.source ?? LeadSource.desk;

  /// Null when they aren't sure yet.
  late int? _branchId;
  LocalDate? _followUpOn;
  WhoSentThem? _sentBy;
  var _saving = false;
  Map<String, List<String>> _fieldErrors = const {};
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.changing case final lead?) {
      _branchId = lead.branch?.id;
      return;
    }
    _branchId = switch (ref.read(deskSessionProvider)) {
      DeskSignedIn(branch: final branch?) => branch.id,
      _ => null,
    };
    final typed = widget.typed.trim();
    (RegExp(r'^[\d\s+]{3,}$').hasMatch(typed) ? _phone : _name).text = typed;
  }

  @override
  void dispose() {
    for (final controller in [_name, _phone, _email, _interest]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _change(VoidCallback change) => setState(() {
    change();
    _fieldErrors = const {};
    _error = null;
  });

  Future<void> _save() async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    _change(() => _saving = true);
    final leads = ref.read(deskLeadsRepositoryProvider);
    try {
      navigator.pop(await switch (widget.changing) {
        final lead? => leads.change(
          lead,
          name: _name.text,
          email: _email.text,
          source: _source,
          interest: _interest.text,
          branchId: _branchId,
        ),
        null => leads.add(
          NewLead(
            name: _name.text,
            phone: _phone.text,
            source: _source,
            email: _email.text,
            interest: _interest.text,
            branchId: _branchId,
            followUpOn: _followUpOn,
            sentBy: _sentBy,
          ),
        ),
      });
    } on Failure catch (failure) {
      if (!mounted) return;
      final fields = failure is ValidationFailure ? failure.fieldErrors : const <String, List<String>>{};
      setState(() {
        _saving = false;
        _fieldErrors = fields;
        _error = fields.keys.any(_shownByField.contains) ? null : refusalMessage(l10n, failure);
      });
    }
  }

  Widget _field(
    TextEditingController controller, {
    required String key,
    required String label,
    required String errorKey,
    String? helper,
    IconData? icon,
    TextInputType? keyboard,
    TextCapitalization capitalization = TextCapitalization.none,
    int? maxLength,
    int maxLines = 1,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: FieldLabel(
      label,
      child: TextField(
        key: Key(key),
        controller: controller,
        enabled: !_saving,
        keyboardType: keyboard,
        textCapitalization: capitalization,
        inputFormatters: keyboard == TextInputType.phone
            ? [FilteringTextInputFormatter.allow(RegExp(r'[\d\s+]'))]
            : null,
        maxLength: maxLength,
        minLines: maxLines == 1 ? null : 2,
        maxLines: maxLines,
        onChanged: (_) => _change(() {}),
        decoration: InputDecoration(
          helperText: helper,
          helperMaxLines: 3,
          prefixIcon: icon == null ? null : Icon(icon),
          counterText: '',
          errorText: _fieldErrors[errorKey]?.firstOrNull,
          errorMaxLines: 3,
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final lead = widget.changing;
    // The lead's own branch too, when they don't work there.
    final branches = {
      if (lead?.branch case final branch?) branch.id: branch.name,
      for (final branch in ref.watch(deskBranchesProvider).value ?? const <DeskBranch>[]) branch.id: branch.name,
    };
    return FormSheet(
      name: 'lead',
      title: lead == null ? l10n.leadAdd : l10n.leadChange,
      body: lead == null ? l10n.leadAddBody : l10n.leadChangeBody,
      saveLabel: lead == null ? l10n.leadAdd : l10n.editMemberSave,
      isSaving: _saving,
      onSave: _save,
      error: _error,
      children: [
        _field(
          _name,
          key: 'lead-name',
          label: l10n.newMemberName,
          errorKey: 'full_name',
          capitalization: TextCapitalization.words,
          maxLength: 120,
        ),
        if (lead == null)
          _field(
            _phone,
            key: 'lead-phone',
            label: l10n.newMemberPhone,
            errorKey: 'phone',
            helper: l10n.newMemberPhoneHelp,
            icon: VoltIcons.call,
            keyboard: TextInputType.phone,
          ),
        _field(
          _interest,
          key: 'lead-interest',
          label: l10n.leadInterest,
          errorKey: 'interest',
          helper: l10n.leadInterestHint,
          capitalization: TextCapitalization.sentences,
          maxLength: 500,
          maxLines: 4,
        ),
        FormChoice<LeadSource>(
          title: l10n.leadSource,
          options: [
            for (final source in {...LeadSource.forStaff, ?lead?.source}) (source, leadSourceName(l10n, source)),
          ],
          selected: _source,
          onSelected: _saving ? null : (source) => _change(() => _source = source),
          error: _fieldErrors['source']?.firstOrNull,
        ),
        const SizedBox(height: 12),
        // The first member recorded stays, so it isn't among the changes.
        if (lead == null)
          SentByField(
            sentBy: _sentBy,
            error: WhoSentThem.refusalIn(_fieldErrors),
            onChanged: _saving
                ? null
                : (sentBy) => _change(() {
                    _sentBy = sentBy;
                    if (sentBy != null) _source = LeadSource.referral;
                  }),
          ),
        const SizedBox(height: 12),
        FormChoice<int?>(
          title: l10n.invoiceBranch,
          options: [for (final MapEntry(:key, :value) in branches.entries) (key, value), (null, l10n.leadBranchUnsure)],
          selected: _branchId,
          onSelected: _saving ? null : (branchId) => _change(() => _branchId = branchId),
          error: _fieldErrors['branch_id']?.firstOrNull,
        ),
        const SizedBox(height: 12),
        if (lead == null) ...[
          FollowUpDayField(
            day: _followUpOn,
            onChanged: _saving ? null : (day) => _change(() => _followUpOn = day),
            error: _fieldErrors['next_follow_up_on']?.firstOrNull,
          ),
          const SizedBox(height: 16),
        ],
        _field(
          _email,
          key: 'lead-email',
          label: l10n.newMemberEmail,
          errorKey: 'email',
          helper: l10n.newMemberOptional,
          icon: VoltIcons.at,
          keyboard: TextInputType.emailAddress,
          maxLength: 190,
        ),
      ],
    );
  }
}
