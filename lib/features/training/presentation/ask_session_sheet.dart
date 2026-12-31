import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/brand.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/controls.dart';
import '../../../core/errors/failure.dart';
import '../../../core/errors/failure_messages.dart';
import '../../../core/fees/cancel_terms.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/date_text.dart';
import '../../../core/time/local_date.dart';
import '../data/training_repository.dart';
import '../domain/training.dart';

/// Asks the trainer for a session: how long, which day, and one of the
/// trainer's free times that day (ADR 0054). The trainer then confirms or
/// declines it.
Future<void> showAskSessionSheet(BuildContext context, Training training) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  backgroundColor: AppColors.surface,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.card))),
  builder: (context) => AskSessionSheet(training: training),
);

/// The trainer's free start times for a training, day and session length.
final freeTimesProvider = FutureProvider.autoDispose.family<List<GymTime>, (String, LocalDate, int)>(
  (ref, key) => ref.watch(trainingRepositoryProvider).freeTimes(key.$1, date: key.$2, minutes: key.$3),
);

class AskSessionSheet extends ConsumerStatefulWidget {
  const AskSessionSheet({super.key, required this.training});

  final Training training;

  @override
  ConsumerState<AskSessionSheet> createState() => _AskSessionSheetState();
}

class _AskSessionSheetState extends ConsumerState<AskSessionSheet> {
  /// Days offered, from the first that can be booked.
  static const _daysShown = 14;

  late final List<LocalDate> _days;
  late int _minutes;
  late LocalDate _day;
  GymTime? _time;
  bool _asking = false;
  String? _error;

  Training get _training => widget.training;

  @override
  void initState() {
    super.initState();
    final today = ref.read(todayProvider);
    final first = _training.startsOn.compareTo(today) > 0 ? _training.startsOn : today;
    final count = max(1, min(_daysShown, first.daysUntil(_training.endsOn) + 1));
    _days = [for (var i = 0; i < count; i++) first.addDays(i)];
    _day = _days.first;
    _minutes = _training.sessionLengths.contains(60) ? 60 : _training.sessionLengths.first;
  }

  void _choose({LocalDate? day, int? minutes}) => setState(() {
    _day = day ?? _day;
    _minutes = minutes ?? _minutes;
    _time = null;
    _error = null;
  });

  Future<void> _ask(GymTime time) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    setState(() {
      _asking = true;
      _error = null;
    });
    try {
      await ref.read(trainingRepositoryProvider).askForSession(_training.id, startsAt: time, minutes: _minutes);
      ref
        ..invalidate(trainingProvider(_training.id))
        ..invalidate(trainingsProvider);
      navigator.pop();
      messenger.showSnackBar(SnackBar(content: Text(l10n.trainingAsked(_training.trainerName))));
    } on Failure catch (failure) {
      if (!mounted) return;
      // The time may have gone since the list came: show why, and the
      // times as they are now.
      ref.invalidate(freeTimesProvider((_training.id, _day, _minutes)));
      setState(() {
        _time = null;
        _error = switch (failure) {
          ValidationFailure(:final fieldErrors) when fieldErrors.isNotEmpty => fieldErrors.values.first.first,
          ValidationFailure(message: final message?) => message,
          _ => failureMessage(l10n, failure),
        };
      });
    } finally {
      if (mounted) setState(() => _asking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final times = ref.watch(freeTimesProvider((_training.id, _day, _minutes)));
    final time = _time;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 16 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.trainingAskTitle(_training.trainerName), style: textTheme.headlineSmall),
            const SizedBox(height: 18),
            if (_training.sessionLengths.length > 1) ...[
              Text(l10n.trainingAskLength, style: textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final minutes in _training.sessionLengths)
                    ChoiceChip(
                      label: Text(l10n.trainingMinutes(minutes)),
                      selected: minutes == _minutes,
                      onSelected: (_) => _choose(minutes: minutes),
                    ),
                ],
              ),
              const SizedBox(height: 18),
            ],
            Text(l10n.trainingAskDay, style: textTheme.titleSmall),
            const SizedBox(height: 8),
            SingleChildScrollView(
              key: const Key('session-days'),
              scrollDirection: Axis.horizontal,
              child: Row(
                spacing: 8,
                children: [
                  for (final day in _days)
                    ChoiceChip(
                      label: Text(dates.weekdayDate(day)),
                      selected: day == _day,
                      onSelected: (_) => _choose(day: day),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text(l10n.trainingAskTime, style: textTheme.titleSmall),
            const SizedBox(height: 8),
            switch (times) {
              AsyncData(value: final list) when list.isEmpty => Text(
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
                      onSelected: (_) => setState(() {
                        _time = option;
                        _error = null;
                      }),
                    ),
                ],
              ),
              AsyncError(:final error) => Text(
                failureMessage(l10n, error is Failure ? error : const UnexpectedFailure()),
                style: textTheme.bodyMedium?.copyWith(color: AppColors.danger),
              ),
              _ => const Padding(
                padding: EdgeInsets.all(12),
                child: Center(child: SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2))),
              ),
            },
            if (_error case final error?) ...[
              const SizedBox(height: 12),
              Text(error, style: textTheme.bodyMedium?.copyWith(color: AppColors.danger)),
            ],
            if (CancelTerms(l10n, dates, _training.fees).inGeneral() case final terms?) ...[
              const SizedBox(height: 18),
              Text(
                terms,
                key: const Key('session-fees'),
                style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
              ),
            ],
            const SizedBox(height: 22),
            PrimaryButton(
              label: time == null
                  ? l10n.trainingPickTime
                  : l10n.trainingAskSend(dates.weekdayDate(time.date), dates.time(time.wallClock)),
              isLoading: _asking,
              onPressed: time == null ? null : () => unawaited(_ask(time)),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.trainingLeftToBook(_training.leftToBook, _training.sessionsCount),
              textAlign: TextAlign.center,
              style: textTheme.bodySmall?.copyWith(color: context.brand.primary),
            ),
          ],
        ),
      ),
    );
  }
}
