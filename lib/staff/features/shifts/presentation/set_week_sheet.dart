import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../../../core/form_sheet.dart';
import '../../../core/paged_list.dart';
import '../data/rota_repository.dart';
import '../domain/rota.dart';
import '../domain/shifts.dart';
import 'hours_fields.dart';
import 'shift_text.dart';

/// Sets the hours [person] usually works, which their shifts are made from.
/// True once saved.
Future<bool> showSetWeekSheet(BuildContext context, ShiftPerson person) async =>
    await showFormSheet<bool>(context, _SetWeekSheet(person: person)) ?? false;

class _SetWeekSheet extends ConsumerWidget {
  const _SetWeekSheet({required this.person});

  final ShiftPerson person;

  @override
  Widget build(BuildContext context, WidgetRef ref) => switch (ref.watch(usualWeekProvider(person.id))) {
    AsyncValue(:final value?) => _WeekForm(person: person, week: value),
    AsyncError(:final error) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
      child: LoadFailedCard(
        failure: error is Failure ? error : const UnexpectedFailure(),
        onRetry: () => ref.invalidate(usualWeekProvider(person.id)),
      ),
    ),
    _ => const SizedBox(height: 200, child: listLoading),
  };
}

class _WeekForm extends ConsumerStatefulWidget {
  const _WeekForm({required this.person, required this.week});

  final ShiftPerson person;
  final List<WeekdayHours> week;

  @override
  ConsumerState<_WeekForm> createState() => _WeekFormState();
}

class _WeekFormState extends ConsumerState<_WeekForm> {
  late final _week = HoursOnDays.group(widget.week);
  var _saving = false;
  String? _error;

  /// Adds hours on the weekdays that have none yet: all but the weekend to
  /// begin with.
  void _add(List<({int id, String name})> branches) {
    final taken = {for (final hours in _week) ...hours.weekdays};
    final last = _week.lastOrNull?.hours;
    setState(() {
      _error = null;
      _week.add(
        HoursOnDays(
          weekdays: taken.isEmpty ? const {1, 2, 3, 4, 5} : {1, 2, 3, 4, 5, 6, 7}.difference(taken),
          hours: last ?? (branchId: branchToStartWith(ref, branches), startsAt: '08:00', endsAt: '16:00'),
        ),
      );
    });
  }

  void _change(int index, {Set<int>? weekdays, WorkHours? hours}) => setState(() {
    _error = null;
    _week[index] = HoursOnDays(weekdays: weekdays ?? _week[index].weekdays, hours: hours ?? _week[index].hours);
  });

  Future<void> _save() async {
    final l10n = context.l10n;
    // Closed before the answer came, the rota behind still loads again.
    final container = ProviderScope.containerOf(context, listen: false);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(rotaRepositoryProvider).setUsualWeek(widget.person.id, HoursOnDays.spread(_week));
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
      name: 'week',
      title: l10n.rotaWeekOf(widget.person.name),
      body: l10n.rotaWeekBody,
      saveLabel: l10n.progressSave,
      isSaving: _saving,
      onSave: _week.any((hours) => hours.weekdays.isEmpty) ? null : _save,
      error: _error,
      children: [
        for (final (index, hours) in _week.indexed) ...[
          Text(l10n.rotaWeekdays, style: textTheme.titleSmall),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (var weekday = 1; weekday <= 7; weekday++)
                FilterChip(
                  key: Key('weekday-$index-$weekday'),
                  // 5 October 2026 was a Monday.
                  label: Text(dates.weekday(LocalDate(2026, 10, 4 + weekday))),
                  showCheckmark: false,
                  selected: hours.weekdays.contains(weekday),
                  onSelected: _saving
                      ? null
                      : (isOn) => _change(
                          index,
                          weekdays: isOn ? {...hours.weekdays, weekday} : hours.weekdays.difference({weekday}),
                        ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          HoursFields(
            index: index,
            hours: hours.hours,
            branches: branches,
            onChanged: _saving ? null : (changed) => _change(index, hours: changed),
            onRemove: _saving
                ? null
                : () => setState(() {
                    _error = null;
                    _week.removeAt(index);
                  }),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(height: 1, color: AppColors.line),
          ),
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
        const SizedBox(height: 12),
        Text(
          _week.isEmpty
              ? l10n.rotaWeekNone
              : l10n.rotaAWeek(durationText(l10n, _week.fold(0, (total, hours) => total + hours.minutes))),
          key: const Key('week-total'),
          style: textTheme.titleSmall,
        ),
      ],
    );
  }
}
