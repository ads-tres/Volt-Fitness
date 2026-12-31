import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../../../core/day_field.dart';
import '../../../core/form_sheet.dart';
import '../../../core/paged_list.dart';
import '../data/rota_repository.dart';
import '../domain/requests.dart';
import '../domain/rota.dart';
import 'hours_fields.dart';

/// Records when someone came and went who couldn't clock in: [person], or
/// whoever is chosen, with the times of a shift they missed to begin with.
/// Answers their name once recorded, or null.
Future<String?> showRecordTimeSheet(
  BuildContext context, {
  Colleague? person,
  int? branchId,
  DateTime? inAt,
  DateTime? outAt,
}) => showFormSheet<String>(context, _TimeSheet(person: person, branchId: branchId, inAt: inAt, outAt: outAt));

/// Puts right when someone came and went. True once corrected.
Future<bool> showCorrectTimeSheet(BuildContext context, StaffTime time) async =>
    await showFormSheet<String>(
      context,
      _TimeSheet(
        corrects: time,
        person: time.staff,
        branchId: time.branch.id,
        inAt: time.inAt,
        // Closed without hours, as nobody knew: it is to be found out.
        outAt: time.isEndUnknown ? null : time.outAt,
      ),
    ) !=
    null;

class _TimeSheet extends ConsumerStatefulWidget {
  const _TimeSheet({this.corrects, this.person, this.branchId, this.inAt, this.outAt});

  final StaffTime? corrects;
  final Colleague? person;
  final int? branchId;
  final DateTime? inAt;
  final DateTime? outAt;

  @override
  ConsumerState<_TimeSheet> createState() => _TimeSheetState();
}

class _TimeSheetState extends ConsumerState<_TimeSheet> {
  /// A day short of the API's 62, as the gym's day may not be the phone's.
  static const _daysBack = 61;

  final _reason = TextEditingController();
  late Colleague? _person = widget.person;
  late int? _branchId = widget.branchId;
  late LocalDate _day = switch (widget.inAt) {
    final inAt? => LocalDate.of(inAt.toLocal()),
    null => ref.read(todayProvider),
  };
  late TimeOfDay? _in = _clockOf(widget.inAt);
  late TimeOfDay? _out = _clockOf(widget.outAt);
  var _saving = false;
  String? _error;

  static TimeOfDay? _clockOf(DateTime? at) => at == null ? null : TimeOfDay.fromDateTime(at.toLocal());

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  /// [time] on the day they came, or as it was when nothing but the seconds
  /// would change.
  DateTime _at(TimeOfDay time, DateTime? was, {DateTime? after}) {
    DateTime on(int days) => DateTime(_day.year, _day.month, _day.day + days, time.hour, time.minute);
    if (was?.toLocal() case final was? when on(0) == _toMinute(was) || (after != null && on(1) == _toMinute(was))) {
      return was;
    }
    // Gone earlier than they came means the next morning.
    return after != null && !on(0).isAfter(after) ? on(1) : on(0);
  }

  static DateTime _toMinute(DateTime at) => DateTime(at.year, at.month, at.day, at.hour, at.minute);

  void _change(VoidCallback change) => setState(() {
    _error = null;
    change();
  });

  Future<void> _pickDay() async {
    final today = ref.read(todayProvider);
    final earliest = today.addDays(-_daysBack);
    final picked = await showDatePicker(
      context: context,
      initialDate: _day.toDateTime(),
      firstDate: (_day.compareTo(earliest) < 0 ? _day : earliest).toDateTime(),
      lastDate: today.toDateTime(),
    );
    if (picked != null && mounted) _change(() => _day = LocalDate.of(picked));
  }

  Future<void> _pickTime(TimeOfDay? from, ValueChanged<TimeOfDay> onPicked) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: from ?? TimeOfDay.fromDateTime(ref.read(clockProvider)()),
      initialEntryMode: TimePickerEntryMode.input,
    );
    if (picked != null && mounted) _change(() => onPicked(picked));
  }

  Future<void> _save(Colleague person, int branchId, TimeOfDay came) async {
    final l10n = context.l10n;
    // Closed before the answer came, the lists behind still load again.
    final container = ProviderScope.containerOf(context, listen: false);
    final rota = ref.read(rotaRepositoryProvider);
    final inAt = _at(came, widget.corrects?.inAt);
    final outAt = _out == null ? null : _at(_out!, widget.corrects?.outAt, after: inAt);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      if (widget.corrects case final time?) {
        await rota.correctTime(time.id, inAt: inAt, outAt: outAt, reason: _reason.text);
      } else {
        await rota.recordTime(staffId: person.id, branchId: branchId, inAt: inAt, outAt: outAt, reason: _reason.text);
      }
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) Navigator.of(context).pop(person.name);
      reloadRota(container.invalidate);
    } on Failure catch (failure) {
      // It may have been saved although the answer was lost.
      if (failure is NetworkFailure) reloadRota(container.invalidate);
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
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final corrects = widget.corrects;
    final person = _person;
    final came = _in;
    final branches = corrects != null || person == null ? null : watchBranchesOf(ref, person.id);
    final branchId = branches == null || branches.isEmpty || branches.any((branch) => branch.id == _branchId)
        ? _branchId
        : branchToStartWith(ref, branches);
    final isReady =
        person != null &&
        branchId != null &&
        came != null &&
        _reason.text.trim().isNotEmpty &&
        // Left out it would say they are still in.
        (_out != null || !(corrects?.isEndUnknown ?? false));
    String timeText(TimeOfDay time) => dates.time(DateTime(2026, 1, 1, time.hour, time.minute));
    return FormSheet(
      name: 'time',
      title: corrects == null ? l10n.timesRecord : l10n.timesCorrectTitle(corrects.staff.name),
      body: corrects == null ? l10n.timesRecordBody : l10n.timesCorrectBody,
      saveLabel: corrects == null ? l10n.timesRecord : l10n.timesCorrect,
      isSaving: _saving,
      onSave: isReady ? () => _save(person, branchId, came) : null,
      error: _error,
      children: [
        if (widget.person == null)
          _PersonField(selected: person, onSelected: _saving ? null : (chosen) => _change(() => _person = chosen))
        else if (corrects == null)
          Text(widget.person!.name, style: textTheme.titleMedium),
        if (branches != null && branches.length > 1) ...[
          const SizedBox(height: 14),
          FieldLabel(
            l10n.invoiceBranch,
            child: DropdownButtonFormField<int>(
              key: Key('time-branch-${person?.id}'),
              initialValue: branchId,
              isExpanded: true,
              decoration: InputDecoration(),
              items: [for (final branch in branches) DropdownMenuItem(value: branch.id, child: Text(branch.name))],
              onChanged: _saving ? null : (id) => _change(() => _branchId = id),
            ),
          ),
        ],
        const SizedBox(height: 14),
        Text(l10n.timesDay, style: textTheme.titleSmall),
        const SizedBox(height: 6),
        DayField(key: const Key('time-day'), text: dates.weekdayDate(_day), onTap: _saving ? null : _pickDay),
        const SizedBox(height: 14),
        Text(l10n.timesCame, style: textTheme.titleSmall),
        const SizedBox(height: 6),
        DayField(
          key: const Key('time-in'),
          icon: VoltIcons.clock,
          text: came == null ? l10n.timesChoose : timeText(came),
          onTap: _saving ? null : () => _pickTime(came, (time) => _in = time),
        ),
        const SizedBox(height: 14),
        Text(l10n.timesWent, style: textTheme.titleSmall),
        const SizedBox(height: 6),
        DayField(
          key: const Key('time-out'),
          icon: VoltIcons.clock,
          text: switch (_out) {
            final out? => timeText(out),
            null when corrects?.isEndUnknown ?? false => l10n.timesChoose,
            null => l10n.timesStillIn,
          },
          onTap: _saving ? null : () => _pickTime(_out ?? came, (time) => _out = time),
          clearTooltip: l10n.timesStillIn,
          onClear: _out == null || _saving ? null : () => _change(() => _out = null),
        ),
        const SizedBox(height: 6),
        Text(l10n.timesWentHelp, style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
        const SizedBox(height: 14),
        FieldLabel(
          l10n.timesReason,
          child: TextField(
            key: const Key('time-reason'),
            controller: _reason,
            enabled: !_saving,
            maxLength: 200,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(hintText: l10n.timesReasonHint, counterText: ''),
          ),
        ),
      ],
    );
  }
}

/// Whose time to record: those the staff member may correct.
class _PersonField extends ConsumerWidget {
  const _PersonField({required this.selected, required this.onSelected});

  final Colleague? selected;

  /// Null while saving.
  final ValueChanged<Colleague>? onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final staff = ref.watch(rotaStaffProvider);
    final rights = ref.watch(rotaRightsProvider);
    if (staff case AsyncError(:final error)) {
      return Text(
        failureMessage(l10n, error is Failure ? error : const UnexpectedFailure()),
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.attention),
      );
    }
    final people = staff.value?.where((member) => rights.mayCorrect(member.id)).toList()
      ?..sort((a, b) => a.name.compareTo(b.name));
    if (people == null) return listLoading;
    return FieldLabel(
      l10n.timesPerson,
      child: DropdownButtonFormField<int>(
        key: const Key('time-person'),
        initialValue: selected?.id,
        isExpanded: true,
        decoration: InputDecoration(),
        items: [for (final member in people) DropdownMenuItem(value: member.id, child: Text(member.name))],
        onChanged: onSelected == null
            ? null
            : (id) => onSelected!((id: id!, name: people.firstWhere((member) => member.id == id).name)),
      ),
    );
  }
}
