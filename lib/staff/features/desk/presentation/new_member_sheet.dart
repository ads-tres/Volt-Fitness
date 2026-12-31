import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/time/clock.dart' as clock;
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../../../core/desk_session.dart';
import '../../../../core/utils/ethiopian_phone.dart';
import '../../gym/data/branches_repository.dart';
import '../../member/data/member_profile_repository.dart';
import '../../referrals/data/desk_referrals_repository.dart';
import '../../referrals/presentation/sent_by_field.dart';
import '../data/member_search.dart';
import '../data/new_member_repository.dart';
import '../../../../core/design/widgets/sheet.dart';

/// What came of the form: the member added, the edit saved, or a phone
/// already registered that the desk wants to find instead.
typedef NewMemberOutcome = ({DeskMember? added, bool saved, String? findPhone});

/// The form for someone joining at the desk, filled in from what was typed
/// in search: digits go in the phone, anything else in the name. [filledIn]
/// is what is known of them already, as of a lead, and [leadSentBy] the
/// member who sent that lead, who stays. With [editing], the same form
/// changes that member's details.
Future<NewMemberOutcome?> showNewMemberSheet(
  BuildContext context, {
  String typed = '',
  NewMember? filledIn,
  String? leadSentBy,
  DeskMemberProfile? editing,
}) {
  ScaffoldMessenger.of(context).removeCurrentSnackBar();
  return showAppSheet<NewMemberOutcome>(
    context,
    builder: (context) => NewMemberSheet(typed: typed, filledIn: filledIn, leadSentBy: leadSentBy, editing: editing),
  );
}

class NewMemberSheet extends ConsumerStatefulWidget {
  const NewMemberSheet({super.key, this.typed = '', this.filledIn, this.leadSentBy, this.editing});

  final String typed;

  /// The name, phone and email known already, or null.
  final NewMember? filledIn;

  /// Who sent them as a lead. The API passes it on by itself.
  final String? leadSentBy;

  /// The member whose details are changed, or null to add one.
  final DeskMemberProfile? editing;

  @override
  ConsumerState<NewMemberSheet> createState() => _NewMemberSheetState();
}

class _NewMemberSheetState extends ConsumerState<NewMemberSheet> {
  late final _name = TextEditingController();
  late final _phone = TextEditingController();
  final _email = TextEditingController();
  final _contactName = TextEditingController();
  final _contactPhone = TextEditingController();
  String? _gender;
  LocalDate? _dateOfBirth;
  String? _language;
  int? _homeBranchId;
  WhoSentThem? _sentBy;
  var _adding = false;
  Map<String, List<String>> _fieldErrors = const {};
  String? _error;

  /// Laravel's words for a phone another member of the gym has.
  static const _phoneTaken = 'has already been taken';

  @override
  void initState() {
    super.initState();
    if (widget.editing case final member?) {
      _name.text = member.name;
      _phone.text = member.phone.startsWith('+251') ? '0${member.phone.substring(4)}' : member.phone;
      _email.text = member.email ?? '';
      _contactName.text = member.emergencyContactName ?? '';
      final contactPhone = member.emergencyContactPhone;
      _contactPhone.text = contactPhone == null
          ? ''
          : contactPhone.startsWith('+251')
          ? '0${contactPhone.substring(4)}'
          : contactPhone;
      _gender = member.gender;
      _dateOfBirth = member.dateOfBirth;
      _language = member.messageLanguage;
      _homeBranchId = member.homeBranchId;
      return;
    }
    if (widget.filledIn case final known?) {
      _name.text = known.fullName;
      _phone.text = known.phone;
      _email.text = known.email;
      return;
    }
    final typed = widget.typed.trim();
    if (RegExp(r'^[\d\s+]{3,}$').hasMatch(typed)) {
      _phone.text = typed;
    } else {
      _name.text = typed;
    }
  }

  @override
  void dispose() {
    for (final controller in [_name, _phone, _email, _contactName, _contactPhone]) {
      controller.dispose();
    }
    super.dispose();
  }

  /// Clears the API's refusals once something is typed, and redraws what
  /// depends on the text (the phone-change note).
  void _changed() => setState(() {
    _fieldErrors = const {};
    _error = null;
  });

  Future<void> _pickBirthday() async {
    final today = ref.read(clock.todayProvider);
    final picked = await showDatePicker(
      context: context,
      initialDate: (_dateOfBirth ?? today.addDays(-25 * 365)).toDateTime(),
      firstDate: today.addDays(-100 * 365).toDateTime(),
      lastDate: today.addDays(-1).toDateTime(),
      initialDatePickerMode: DatePickerMode.year,
    );
    if (picked == null || !mounted) return;
    setState(() => _dateOfBirth = LocalDate.of(picked));
  }

  Future<void> _add() async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    setState(() {
      _adding = true;
      _fieldErrors = const {};
      _error = null;
    });
    try {
      final typed = NewMember(
        fullName: _name.text,
        phone: _phone.text,
        gender: _gender,
        dateOfBirth: _dateOfBirth,
        email: _email.text,
        messageLanguage: _language ?? ref.read(languageCodeProvider),
        emergencyContactName: _contactName.text,
        emergencyContactPhone: _contactPhone.text,
        sentBy: _sentBy,
      );
      final repository = ref.read(newMemberRepositoryProvider);
      if (widget.editing case final member?) {
        final session = ref.read(deskSessionProvider);
        final deskBranch = session is DeskSignedIn ? session.branch?.id : null;
        await repository.update(member.id, typed, homeBranchId: _homeBranchId ?? deskBranch ?? 0);
        navigator.pop((added: null, saved: true, findPhone: null));
      } else {
        navigator.pop((added: await repository.add(typed), saved: false, findPhone: null));
      }
    } on ValidationFailure catch (failure) {
      if (!mounted) return;
      const shownByField = {
        'full_name',
        'phone',
        'email',
        'date_of_birth',
        'gender',
        'emergency_contact_name',
        'emergency_contact_phone',
        'home_branch_id',
        ...WhoSentThem.fields,
      };
      setState(() {
        _adding = false;
        _fieldErrors = failure.fieldErrors;
        _error = failure.fieldErrors.keys.any(shownByField.contains)
            ? null
            : failure.fieldErrors.values.firstOrNull?.firstOrNull ?? failureMessage(l10n, failure);
      });
    } on Failure catch (failure) {
      if (!mounted) return;
      setState(() {
        _adding = false;
        _error = failureMessage(l10n, failure);
      });
    }
  }

  Widget _section(String title, String description, List<Widget> children) => Padding(
    padding: const EdgeInsets.only(top: 22),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 2),
        Text(description, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 12),
        ...children,
      ],
    ),
  );

  Widget _field(
    TextEditingController controller, {
    required Key key,
    required String label,
    required String errorKey,
    String? helper,
    String? prefix,
    Widget? icon,
    TextInputType? keyboard,
    TextCapitalization capitalization = TextCapitalization.none,
  }) => FieldLabel(
    label,
    child: TextField(
      key: key,
      controller: controller,
      enabled: !_adding,
      keyboardType: keyboard,
      textCapitalization: capitalization,
      inputFormatters: keyboard == TextInputType.phone ? [FilteringTextInputFormatter.allow(RegExp(r'[\d\s+]'))] : null,
      onChanged: (_) => _changed(),
      decoration: InputDecoration(
        helperText: helper,
        prefixText: prefix,
        prefixIcon: icon,
        errorText: _fieldErrors[errorKey]?.firstOrNull,
        errorMaxLines: 3,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final branch = switch (ref.watch(deskSessionProvider)) {
      DeskSignedIn(branch: final branch?) => branch.name,
      _ => '',
    };
    final language = _language ?? ref.watch(languageCodeProvider);
    final phoneTaken = _fieldErrors['phone']?.any((error) => error.contains(_phoneTaken)) ?? false;

    return SheetFrame(
      title: switch (widget.editing) {
        final member? => l10n.editMemberTitle(member.name),
        null => l10n.newMemberTitle,
      },
      body: widget.editing == null ? l10n.newMemberBody(branch) : l10n.editMemberBody,
      children: [
        _section(l10n.newMemberWho, l10n.newMemberWhoHelp, [
          _field(
            _name,
            key: const Key('new-member-name'),
            label: l10n.newMemberName,
            errorKey: 'full_name',
            capitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 12),
          _field(
            _phone,
            key: const Key('new-member-phone'),
            label: l10n.newMemberPhone,
            errorKey: 'phone',
            helper: l10n.newMemberPhoneHelp,
            icon: const Icon(VoltIcons.call),
            keyboard: TextInputType.phone,
          ),
          if (widget.editing case final member?
              when (EthiopianPhone.normalize(_phone.text) ?? _phone.text.trim()) != member.phone &&
                  _phone.text.trim().isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                l10n.editMemberPhoneNote,
                key: const Key('phone-change-note'),
                style: textTheme.bodySmall?.copyWith(color: AppColors.attention),
              ),
            ),
          if (phoneTaken)
            Align(
              alignment: Alignment.centerLeft,
              child: PrimaryButton(
                label: l10n.newMemberFindThem,
                icon: VoltIcons.search,
                tone: ButtonTone.quiet,
                compact: true,
                onPressed: () => Navigator.of(context).pop((added: null, saved: false, findPhone: _phone.text.trim())),
              ),
            ),
          const SizedBox(height: 12),
          PillChoice<String>(
            options: [('female', l10n.newMemberFemale), ('male', l10n.newMemberMale)],
            selected: _gender,
            // Tapped again, it isn't said.
            onSelected: _adding ? null : (value) => setState(() => _gender = _gender == value ? null : value),
          ),
          const SizedBox(height: 8),
          TileLine(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(VoltIcons.cake),
              title: Text(l10n.newMemberBirthday),
              subtitle: _fieldErrors['date_of_birth'] == null
                  ? null
                  : Text(
                      _fieldErrors['date_of_birth']!.first,
                      style: textTheme.bodySmall?.copyWith(color: AppColors.attention),
                    ),
              trailing: Text(
                _dateOfBirth == null ? l10n.newMemberOptional : dates.date(_dateOfBirth!),
                style: textTheme.titleSmall,
              ),
              onTap: _adding ? null : _pickBirthday,
            ),
          ),
        ]),
        if (widget.editing != null)
          _section(l10n.editMemberHomeBranch, l10n.editMemberHomeBranchHelp, [
            switch (ref.watch(deskBranchesProvider)) {
              AsyncData(:final value) => PillChoice<int>(
                options: [for (final each in value) (each.id, each.name)],
                selected: _homeBranchId,
                onSelected: _adding ? null : (id) => setState(() => _homeBranchId = id),
              ),
              _ => Text(widget.editing?.homeBranchName ?? '', style: textTheme.bodyMedium),
            },
            if (_fieldErrors['home_branch_id']?.firstOrNull case final error?)
              Text(error, style: textTheme.bodySmall?.copyWith(color: AppColors.attention)),
          ]),
        _section(l10n.newMemberMessages, l10n.newMemberMessagesHelp, [
          PillChoice<String>(
            options: const [('am', 'አማርኛ'), ('en', 'English')],
            selected: language,
            onSelected: _adding ? null : (value) => setState(() => _language = value),
          ),
          const SizedBox(height: 12),
          _field(
            _email,
            key: const Key('new-member-email'),
            label: l10n.newMemberEmail,
            errorKey: 'email',
            helper: l10n.newMemberOptional,
            icon: const Icon(VoltIcons.at),
            keyboard: TextInputType.emailAddress,
          ),
        ]),
        if (widget.editing == null) ...[
          const SizedBox(height: 16),
          if (widget.leadSentBy case final name?)
            TileLine(
              child: ListTile(
                key: const Key('lead-sent-by'),
                contentPadding: EdgeInsets.zero,
                leading: const Icon(VoltIcons.gift),
                title: Text(l10n.leadSentBy),
                subtitle: Text(name),
              ),
            )
          else
            SentByField(
              sentBy: _sentBy,
              error: WhoSentThem.refusalIn(_fieldErrors),
              onChanged: _adding
                  ? null
                  : (sentBy) {
                      _sentBy = sentBy;
                      _changed();
                    },
            ),
        ],
        _section(l10n.newMemberEmergency, l10n.newMemberEmergencyHelp, [
          _field(
            _contactName,
            key: const Key('new-member-contact-name'),
            label: l10n.newMemberContactName,
            errorKey: 'emergency_contact_name',
            capitalization: TextCapitalization.words,
          ),
          const SizedBox(height: 12),
          _field(
            _contactPhone,
            key: const Key('new-member-contact-phone'),
            label: l10n.newMemberContactPhone,
            errorKey: 'emergency_contact_phone',
            icon: const Icon(VoltIcons.call),
            keyboard: TextInputType.phone,
          ),
        ]),
        if (_error case final error?) ...[const SizedBox(height: 16), FormMessage(error)],
        const SizedBox(height: 24),
        PrimaryButton(
          label: widget.editing == null ? l10n.newMemberAdd : l10n.editMemberSave,
          isLoading: _adding,
          onPressed: _adding ? null : _add,
        ),
      ],
    );
  }
}
