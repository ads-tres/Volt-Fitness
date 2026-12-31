import 'dart:math';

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
import '../../../core/form_sheet.dart';
import '../data/rota_repository.dart';
import '../domain/rota.dart';
import '../domain/shifts.dart';
import 'hours_fields.dart';
import 'shift_text.dart';

/// Changes what [person] works on one [day] alone, from the [shifts] they
/// have on it at every branch. True once saved.
Future<bool> showChangeDaySheet(
  BuildContext context,
  ShiftPerson person,
  LocalDate day,
  List<StaffShift> shifts,
) async => await showFormSheet<bool>(context, _ChangeDaySheet(person: person, day: day, shifts: shifts)) ?? false;

class _ChangeDaySheet extends ConsumerStatefulWidget {
  const _ChangeDaySheet({required this.person, required this.day, required this.shifts});

  final ShiftPerson person;
  final LocalDate day;
  final List<StaffShift> shifts;

  @override
  ConsumerState<_ChangeDaySheet> createState() => _ChangeDaySheetState();
}

class _ChangeDaySheetState extends ConsumerState<_ChangeDaySheet> {
  late final DateTime _now = ref.read(clockProvider)();
  late final List<StaffShift> _onRota = widget.shifts.where((shift) => !shift.isOff).toList();

  /// Those that started stay whatever is sent.
  late final List<StaffShift> _started = _onRota.where((shift) => shift.hasStartedAt(_now)).toList();
  late final List<WorkHours> _hours = [
    for (final shift in _onRota)
      if (!shift.hasStartedAt(_now)) (branchId: shift.branch.id, startsAt: shift.from, endsAt: shift.until),
  ];
  late final _note = TextEditingController(text: widget.shifts.map((shift) => shift.note).nonNulls.firstOrNull);
  var _saving = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  /// Adds hours an hour after the last of the day, or a working day's; today
  /// from the next half hour on.
  void _add(List<({int id, String name})> branches) {
    final last =
        _hours.lastOrNull ??
        _started.map((shift) => (branchId: shift.branch.id, startsAt: shift.from, endsAt: shift.until)).lastOrNull;
    var start = last == null ? 8 * 60 : minutesOfClock(last.endsAt) + 60;
    var length = last == null ? 8 * 60 : 4 * 60;
    const latest = 23 * 60 + 30;
    if (widget.day == ref.read(todayProvider)) {
      final next = (_now.hour * 60 + _now.minute) ~/ 30 * 30 + 30;
      if (start < next) (start, length) = (next, 4 * 60);
    }
    setState(() {
      _error = null;
      _hours.add((
        branchId: last?.branchId ?? branchToStartWith(ref, branches),
        startsAt: clockOfMinutes(min(start, latest)),
        endsAt: clockOfMinutes(min(start, latest) + length),
      ));
    });
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    // Closed before the answer came, the rota behind still loads again.
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(rotaRepositoryProvider).setDay(widget.person.id, widget.day, _hours, note: _note.text);
      if (mounted && (ModalRoute.of(context)?.isCurrent ?? false)) Navigator.of(context).pop(true);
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
    final branches = watchBranchesOf(ref, widget.person.id);
    return FormSheet(
      name: 'day',
      title: l10n.rotaChangeDayOf(widget.person.name),
      body: l10n.rotaChangeDayBody(dates.weekdayDate(widget.day)),
      saveLabel: l10n.progressSave,
      isSaving: _saving,
      onSave: _save,
      error: _error,
      children: [
        if (_started.isNotEmpty) ...[
          Text(
            l10n.rotaStarted(_started.map((shift) => shiftHoursText(dates, shift.startsAt, shift.endsAt)).join(', ')),
            style: textTheme.bodyMedium,
          ),
          const SizedBox(height: 14),
        ],
        for (final (index, hours) in _hours.indexed) ...[
          HoursFields(
            index: index,
            hours: hours,
            branches: branches,
            onChanged: _saving
                ? null
                : (changed) => setState(() {
                    _error = null;
                    _hours[index] = changed;
                  }),
            onRemove: _saving
                ? null
                : () => setState(() {
                    _error = null;
                    _hours.removeAt(index);
                  }),
          ),
          const SizedBox(height: 14),
        ],
        if (_hours.isEmpty && _started.isEmpty) ...[
          Text(l10n.rotaDayNone, style: textTheme.bodyMedium),
          const SizedBox(height: 14),
        ],
        Align(
          alignment: Alignment.centerLeft,
          child: PrimaryButton(
            key: const Key('add-hours'),
            label: l10n.deskHoursAdd,
            icon: VoltIcons.plus,
            tone: ButtonTone.quiet,
            onPressed: _saving ? null : () => _add(branches),
          ),
        ),
        const SizedBox(height: 14),
        FieldLabel(
          l10n.cashNote,
          child: TextField(
            key: const Key('day-note'),
            controller: _note,
            enabled: !_saving,
            maxLength: 200,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              helperText: l10n.rotaNoteSeen,
              helperStyle: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
              counterText: '',
            ),
          ),
        ),
      ],
    );
  }
}
