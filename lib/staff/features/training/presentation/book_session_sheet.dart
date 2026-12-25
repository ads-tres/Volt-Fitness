import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../data/desk_training_repository.dart';
import '../domain/desk_training.dart';

/// Books a session of [training]: how long, which day, and one of the
/// trainer's free times that day (ADR 0054). It is booked straight away, so
/// the trainer has nothing to confirm. Answers the session, or null.
Future<DeskTrainingSession?> showBookSessionSheet(BuildContext context, DeskTraining training) =>
    showModalBottomSheet<DeskTrainingSession>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.card))),
      builder: (context) => _BookSessionSheet(training: training),
    );

class _BookSessionSheet extends ConsumerStatefulWidget {
  const _BookSessionSheet({required this.training});

  final DeskTraining training;

  @override
  ConsumerState<_BookSessionSheet> createState() => _BookSessionSheetState();
}

class _BookSessionSheetState extends ConsumerState<_BookSessionSheet> {
  /// Days offered, from the first that can be booked; the calendar has the
  /// others.
  static const _daysShown = 14;

  final _note = TextEditingController();
  late final LocalDate _first;
  late LocalDate _day;
  var _minutes = 60;
  GymTime? _time;
  var _booking = false;
  String? _error;

  DeskTraining get _training => widget.training;

  @override
  void initState() {
    super.initState();
    final today = ref.read(todayProvider);
    _first = _training.startsOn.compareTo(today) > 0 ? _training.startsOn : today;
    _day = _first;
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _choose({LocalDate? day, int? minutes}) => setState(() {
    _day = day ?? _day;
    _minutes = minutes ?? _minutes;
    _time = null;
    _error = null;
  });

  Future<void> _pickDay() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _day.toDateTime(),
      firstDate: _first.toDateTime(),
      lastDate: _training.endsOn.toDateTime(),
    );
    if (picked != null && mounted) _choose(day: LocalDate.of(picked));
  }

  Future<void> _book(GymTime time) async {
    final l10n = context.l10n;
    final navigator = Navigator.of(context);
    setState(() {
      _booking = true;
      _error = null;
    });
    try {
      final session = await ref
          .read(deskTrainingRepositoryProvider)
          .book(_training.id, at: time, minutes: _minutes, note: _note.text);
      navigator.pop(session);
    } on Failure catch (failure) {
      if (!mounted) return;
      // The time may have gone since the list came: show why, and the times
      // as they are now.
      ref.invalidate(deskFreeTimesProvider((_training.id, _day, _minutes)));
      setState(() {
        _booking = false;
        _time = null;
        _error = refusalMessage(l10n, failure);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final times = ref.watch(deskFreeTimesProvider((_training.id, _day, _minutes)));
    final time = _time;
    final daysLeft = _first.daysUntil(_training.endsOn) + 1;
    final days = [for (var i = 0; i < max(1, min(_daysShown, daysLeft)); i++) _first.addDays(i)];

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: Text(text, style: textTheme.titleSmall),
    );

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.deskBookSessionTitle(_training.memberName, _training.trainerName), style: textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(
              l10n.trainingLeftToBook(_training.sessionsLeftToBook, _training.sessionsCount),
              style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
            ),
            heading(l10n.trainingAskLength),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final minutes in DeskTrainingSession.lengths)
                  ChoiceChip(
                    label: Text(l10n.trainingMinutes(minutes)),
                    selected: minutes == _minutes,
                    onSelected: _booking ? null : (_) => _choose(minutes: minutes),
                  ),
              ],
            ),
            heading(l10n.trainingAskDay),
            SingleChildScrollView(
              key: const Key('session-days'),
              scrollDirection: Axis.horizontal,
              child: Row(
                spacing: 8,
                children: [
                  if (!days.contains(_day)) ChoiceChip(label: Text(dates.weekdayDate(_day)), selected: true),
                  for (final day in days)
                    ChoiceChip(
                      label: Text(dates.weekdayDate(day)),
                      selected: day == _day,
                      onSelected: _booking ? null : (_) => _choose(day: day),
                    ),
                ],
              ),
            ),
            if (daysLeft > _daysShown)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  key: const Key('session-other-day'),
                  onPressed: _booking ? null : _pickDay,
                  icon: const Icon(Icons.calendar_today_rounded, size: 16),
                  label: Text(l10n.deskBookOtherDay),
                ),
              ),
            heading(l10n.trainingAskTime),
            switch (times) {
              AsyncData(value: []) => Text(
                l10n.trainingNoFreeTime(_training.trainerName),
                style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
              ),
              AsyncData(:final value) => Wrap(
                key: const Key('free-times'),
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final option in value)
                    ChoiceChip(
                      label: Text(dates.time(option.wallClock)),
                      selected: option.iso == time?.iso,
                      onSelected: _booking
                          ? null
                          : (_) => setState(() {
                              _time = option;
                              _error = null;
                            }),
                    ),
                ],
              ),
              AsyncError(:final error) => Text(
                refusalMessage(l10n, error is Failure ? error : const UnexpectedFailure()),
                style: textTheme.bodyMedium?.copyWith(color: AppColors.danger),
              ),
              _ => const Padding(
                padding: EdgeInsets.all(12),
                child: Center(child: SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2))),
              ),
            },
            const SizedBox(height: 18),
            TextField(
              key: const Key('session-note'),
              controller: _note,
              enabled: !_booking,
              maxLength: 500,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l10n.deskSessionNote, counterText: ''),
            ),
            if (_error case final error?) ...[
              const SizedBox(height: 12),
              Text(error, style: textTheme.bodyMedium?.copyWith(color: AppColors.danger)),
            ],
            const SizedBox(height: 20),
            PrimaryButton(
              key: const Key('confirm-book-session'),
              label: time == null
                  ? l10n.trainingPickTime
                  : l10n.deskBookSessionAt(dates.weekdayDate(time.date), dates.time(time.wallClock)),
              isLoading: _booking,
              onPressed: time == null || _booking ? null : () => unawaited(_book(time)),
            ),
          ],
        ),
      ),
    );
  }
}
