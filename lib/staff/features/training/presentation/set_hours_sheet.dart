import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/time/date_text.dart';
import '../../../core/desk_session.dart';
import '../../gym/data/branches_repository.dart';
import '../data/trainers_repository.dart';
import '../domain/desk_training.dart';
import 'trainer_hours_page.dart';

/// Sets the hours [trainer] works every week, from those they have now in
/// [week]. True once saved.
Future<bool> showSetHoursSheet(BuildContext context, DeskTrainer trainer, List<TrainerWindow> week) async {
  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.card))),
    builder: (context) => _SetHoursSheet(trainer: trainer, week: week),
  );
  return saved ?? false;
}

int _minutesOf(String time) {
  final [hour, minute] = time.split(':').map(int.parse).toList();
  return hour * 60 + minute;
}

String _timeOf(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

class _SetHoursSheet extends ConsumerStatefulWidget {
  const _SetHoursSheet({required this.trainer, required this.week});

  final DeskTrainer trainer;
  final List<TrainerWindow> week;

  @override
  ConsumerState<_SetHoursSheet> createState() => _SetHoursSheetState();
}

class _SetHoursSheetState extends ConsumerState<_SetHoursSheet> {
  /// The last half hour a window can end at, on the same day.
  static const _latest = 23 * 60 + 30;

  late final List<TrainerWindow> _week = [...widget.week];
  var _saving = false;
  String? _error;

  int get _deskBranchId => switch (ref.read(deskSessionProvider)) {
    DeskSignedIn(branch: final branch?) => branch.id,
    _ => throw StateError('No branch is chosen'),
  };

  /// Adds hours after the day's last, or a working day's to an empty one.
  void _add(int weekday) {
    final last = _week.where((window) => window.weekday == weekday).lastOrNull;
    final start = last == null ? 8 * 60 : min(_minutesOf(last.endsAt) + 60, _latest - 60);
    final end = last == null ? 17 * 60 : min(start + 120, _latest);
    setState(() {
      _error = null;
      _week.add((
        weekday: weekday,
        branchId: last?.branchId ?? _deskBranchId,
        startsAt: _timeOf(start),
        endsAt: _timeOf(end),
      ));
    });
  }

  void _change(int index, {String? startsAt, String? endsAt, int? branchId}) {
    final was = _week[index];
    final start = startsAt ?? was.startsAt;
    var end = endsAt ?? was.endsAt;
    // Hours can't end before they start.
    if (_minutesOf(end) <= _minutesOf(start)) end = _timeOf(min(_minutesOf(start) + 60, _latest));
    setState(() {
      _error = null;
      _week[index] = (weekday: was.weekday, branchId: branchId ?? was.branchId, startsAt: start, endsAt: end);
    });
  }

  Future<void> _save() async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(trainersRepositoryProvider).setWeek(widget.trainer.id, _week);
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
    final textTheme = Theme.of(context).textTheme;
    final languageCode = ref.watch(languageCodeProvider);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.paddingOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.deskSetHoursTitle(widget.trainer.name), style: textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(l10n.deskSetHoursBody, style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          for (var weekday = 1; weekday <= 7; weekday++) ...[
            Row(
              children: [
                Expanded(child: Text(weekdayName(languageCode, weekday), style: textTheme.titleSmall)),
                IconButton(
                  key: Key('add-hours-$weekday'),
                  tooltip: l10n.deskHoursAdd,
                  onPressed: _saving ? null : () => _add(weekday),
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            for (final (index, window) in _week.indexed)
              if (window.weekday == weekday) _window(index, window),
            const Divider(height: 1, color: AppColors.line),
          ],
          if (_error case final error?) ...[
            const SizedBox(height: 12),
            Text(error, style: textTheme.bodyMedium?.copyWith(color: AppColors.danger)),
          ],
          const SizedBox(height: 20),
          PrimaryButton(
            key: const Key('save-hours'),
            label: l10n.deskHoursSave,
            isLoading: _saving,
            onPressed: _saving ? null : _save,
          ),
        ],
      ),
    );
  }

  Widget _window(int index, TrainerWindow window) {
    final l10n = context.l10n;
    final dates = ref.watch(dateTextProvider);

    /// Every half hour from [first], and [value] when it is between two.
    Widget time(String key, String label, String value, int first, void Function(String) onChanged) =>
        DropdownButtonFormField<String>(
          key: Key('$key-$index-$value'),
          initialValue: value,
          isExpanded: true,
          decoration: InputDecoration(labelText: label),
          items: [
            for (final minutes in <int>{
              for (var minutes = first; minutes <= _latest; minutes += 30) minutes,
              _minutesOf(value),
            }.toList()..sort())
              DropdownMenuItem(value: _timeOf(minutes), child: Text(windowTime(dates, _timeOf(minutes)))),
          ],
          onChanged: _saving ? null : (chosen) => onChanged(chosen!),
        );

    final branches = [
      ...widget.trainer.branches ??
          [
            for (final branch in ref.watch(deskBranchesProvider).value ?? const <DeskBranch>[])
              (id: branch.id, name: branch.name),
          ],
    ];
    final start = _minutesOf(window.startsAt);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: time('hours-from', l10n.deskHoursFrom, window.startsAt, 0, (at) => _change(index, startsAt: at)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: time(
                  'hours-to',
                  l10n.deskHoursTo,
                  window.endsAt,
                  // The first half hour after they start.
                  (start ~/ 30 + 1) * 30,
                  (at) => _change(index, endsAt: at),
                ),
              ),
              IconButton(
                key: Key('remove-hours-$index'),
                tooltip: l10n.deskHoursRemove,
                onPressed: _saving ? null : () => setState(() => _week.removeAt(index)),
                icon: const Icon(Icons.close_rounded, size: 20),
              ),
            ],
          ),
          if (branches.length > 1 && branches.any((branch) => branch.id == window.branchId)) ...[
            const SizedBox(height: 8),
            DropdownButtonFormField<int>(
              key: Key('hours-branch-$index-${window.branchId}'),
              initialValue: window.branchId,
              isExpanded: true,
              decoration: InputDecoration(labelText: l10n.invoiceBranch),
              items: [for (final branch in branches) DropdownMenuItem(value: branch.id, child: Text(branch.name))],
              onChanged: _saving ? null : (branchId) => _change(index, branchId: branchId),
            ),
          ],
        ],
      ),
    );
  }
}
