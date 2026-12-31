import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/errors/failure_messages.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/time/date_text.dart';
import '../../../app/staff_routes.dart';
import '../../../core/desk_settings.dart';
import '../../../core/paged_list.dart';
import '../../desk/data/new_member_repository.dart';
import '../../gym/data/branches_repository.dart';
import '../../shifts/presentation/requests_page.dart';
import '../data/desk_training_repository.dart';
import '../data/trainers_repository.dart';
import '../domain/desk_training.dart';
import 'add_time_off_sheet.dart';
import 'set_hours_sheet.dart';

/// "Monday" for 1, up to 7 for Sunday, as the API numbers them.
String weekdayName(String languageCode, int weekday) =>
    // 5 October 2026 was a Monday.
    DateFormat.EEEE(languageCode).format(DateTime(2026, 10, 4 + weekday));

/// "07:00" as the app writes times.
String windowTime(DateText dates, String time) {
  final [hour, minute] = time.split(':').map(int.parse).toList();
  return dates.time(DateTime(2026, 1, 1, hour, minute));
}

/// When each trainer works and their time off ahead (ADR 0054): sessions are
/// booked only then. Owners and managers set the hours; trainers see their
/// own, and add time off themselves, or ask for it where the gym plans
/// shifts. The rota opens it at [trainerId].
class TrainerHoursPage extends ConsumerStatefulWidget {
  const TrainerHoursPage({super.key, this.trainerId});

  final int? trainerId;

  @override
  ConsumerState<TrainerHoursPage> createState() => _TrainerHoursPageState();
}

class _TrainerHoursPageState extends ConsumerState<TrainerHoursPage> {
  late int? _trainerId = widget.trainerId;

  void _say(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _setHours(DeskTrainer trainer, List<TrainerWindow> week) async {
    final saved = await showSetHoursSheet(context, trainer, week);
    if (!saved || !mounted) return;
    ref
      ..invalidate(trainerWeekProvider(trainer.id))
      ..invalidate(deskFreeTimesProvider);
    _say(context.l10n.deskHoursSaved(trainer.name));
  }

  Future<void> _addTimeOff(DeskTrainer trainer) async {
    final cancelled = await showAddTimeOffSheet(context, trainer);
    if (cancelled == null || !mounted) return;
    ref
      ..invalidate(trainerTimeOffProvider(trainer.id))
      ..invalidate(deskFreeTimesProvider);
    reloadTraining(ref.invalidate);
    _say(
      cancelled == 0
          ? context.l10n.deskTimeOffAdded(trainer.name)
          : context.l10n.deskTimeOffAddedCancelled(cancelled, trainer.name),
    );
  }

  Future<void> _removeTimeOff(DeskTrainer trainer, TrainerTimeOff off) async {
    final l10n = context.l10n;
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(l10n.deskTimeOffRemove),
        content: Text(l10n.deskTimeOffRemoveBody),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.deskKeepMembership)),
          FilledButton(
            key: const Key('confirm-remove-time-off'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.deskTimeOffRemove),
          ),
        ],
      ),
    );
    if (!(sure ?? false) || !mounted) return;
    try {
      await ref.read(trainersRepositoryProvider).removeTimeOff(off.id);
      if (!mounted) return;
      _say(l10n.deskTimeOffRemoved);
    } on Failure catch (failure) {
      if (!mounted) return;
      _say(refusalMessage(l10n, failure));
    }
    ref
      ..invalidate(trainerTimeOffProvider(trainer.id))
      ..invalidate(deskFreeTimesProvider);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final roles = ref.watch(deskRolesProvider);
    // Trainers may add time off, but only their own.
    final isTrainer = roles.mayAddTimeOff && !roles.mayManageTrainers;
    final trainers = ref.watch(deskTrainersProvider);
    return Scaffold(
      appBar: AppBar(title: Text(isTrainer ? l10n.deskMyHours : l10n.deskTrainerHours)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: switch (trainers) {
          AsyncData(value: []) => [
            Text(isTrainer ? l10n.deskMyHoursNone : l10n.trainingNoTrainers, style: textTheme.bodyMedium),
          ],
          AsyncData(:final value) => [
            if (value.length > 1)
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final trainer in value)
                    ChoiceChip(
                      key: Key('trainer-${trainer.id}'),
                      label: Text(trainer.name),
                      selected: trainer.id == (_trainerId ?? value.first.id),
                      onSelected: (_) => setState(() => _trainerId = trainer.id),
                    ),
                ],
              ),
            if (!roles.mayManageTrainers && !isTrainer)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  l10n.deskTrainersKnownHere,
                  style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                ),
              ),
            ..._of(value.where((trainer) => trainer.id == _trainerId).firstOrNull ?? value.first),
          ],
          AsyncError(:final error) => [
            LoadFailedCard(
              failure: error is Failure ? error : const UnexpectedFailure(),
              onRetry: () => ref.invalidate(deskTrainersProvider),
            ),
          ],
          _ => const [listLoading],
        },
      ),
    );
  }

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 8),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );

  List<Widget> _of(DeskTrainer trainer) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final roles = ref.watch(deskRolesProvider);
    // Where shifts are planned, trainers ask for time off instead (ADR 0085).
    final mustAsk = !roles.mayManageTrainers && ref.watch(deskPackageProvider).starts(DeskFeature.shifts);
    final mayAddTimeOff = roles.mayAddTimeOff && !mustAsk;
    final week = ref.watch(trainerWeekProvider(trainer.id));
    final timeOff = ref.watch(trainerTimeOffProvider(trainer.id));
    Widget failed(Object error, VoidCallback onRetry) =>
        LoadFailedCard(failure: error is Failure ? error : const UnexpectedFailure(), onRetry: onRetry);
    return [
      _heading(l10n.deskHoursWeek),
      ...switch (week) {
        AsyncData(:final value) => [
          if (value.isEmpty) Text(l10n.deskHoursAlways, style: textTheme.bodyMedium) else ..._week(value),
          if (roles.mayManageTrainers)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: OutlinedButton.icon(
                key: const Key('set-hours'),
                onPressed: () => _setHours(trainer, value),
                icon: const Icon(Icons.edit_calendar_rounded, size: 18),
                label: Text(l10n.deskSetHours),
              ),
            ),
        ],
        AsyncError(:final error) => [failed(error, () => ref.invalidate(trainerWeekProvider(trainer.id)))],
        _ => const [listLoading],
      },
      _heading(l10n.deskTimeOffAhead),
      ...switch (timeOff) {
        AsyncData(:final value) => [
          if (value.isEmpty) Text(l10n.deskTimeOffNone, style: textTheme.bodyMedium),
          for (final off in value)
            ListTile(
              key: Key('time-off-${off.id}'),
              contentPadding: EdgeInsets.zero,
              title: Text(
                off.startsOn == off.endsOn
                    ? dates.date(off.startsOn)
                    : '${dates.date(off.startsOn)} – ${dates.date(off.endsOn)}',
              ),
              subtitle: off.reason == null ? null : Text(off.reason!),
              trailing: mayAddTimeOff
                  ? IconButton(
                      key: Key('remove-time-off-${off.id}'),
                      tooltip: l10n.deskTimeOffRemove,
                      onPressed: () => _removeTimeOff(trainer, off),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    )
                  : null,
            ),
          if (roles.mayAddTimeOff && mustAsk) ...[
            const SizedBox(height: 8),
            Text(l10n.deskTimeOffAsk, style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                OutlinedButton.icon(
                  key: const Key('ask-time-off'),
                  onPressed: () => askForTimeOff(context),
                  icon: const Icon(Icons.beach_access_rounded, size: 18),
                  label: Text(l10n.timeOffAsk),
                ),
                TextButton(
                  key: const Key('open-requests'),
                  onPressed: () => unawaited(context.push(StaffRoutes.requests)),
                  child: Text(l10n.requestsOpen),
                ),
              ],
            ),
          ],
          if (mayAddTimeOff)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: OutlinedButton.icon(
                key: const Key('add-time-off'),
                onPressed: () => _addTimeOff(trainer),
                icon: const Icon(Icons.beach_access_rounded, size: 18),
                label: Text(l10n.deskTimeOffAdd),
              ),
            ),
        ],
        AsyncError(:final error) => [failed(error, () => ref.invalidate(trainerTimeOffProvider(trainer.id)))],
        _ => const [listLoading],
      },
    ];
  }

  /// A line for every weekday, with its hours; the branch too at a gym
  /// where the staff member works at more than one.
  List<Widget> _week(List<TrainerWindow> week) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final languageCode = ref.watch(languageCodeProvider);
    final branches = ref.watch(deskBranchesProvider).value ?? const [];
    String line(TrainerWindow window) {
      final branch = branches.where((branch) => branch.id == window.branchId).firstOrNull;
      return [
        '${windowTime(dates, window.startsAt)} – ${windowTime(dates, window.endsAt)}',
        if (branches.length > 1 && branch != null) branch.name,
      ].join(' · ');
    }

    return [
      for (var weekday = 1; weekday <= 7; weekday++)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 2, child: Text(weekdayName(languageCode, weekday), style: textTheme.bodyMedium)),
              const SizedBox(width: 12),
              Expanded(
                flex: 3,
                child: switch ([
                  for (final window in week)
                    if (window.weekday == weekday) line(window),
                ]) {
                  [] => Text(l10n.deskHoursOff, style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
                  final lines => Text(lines.join('\n'), style: textTheme.titleSmall),
                },
              ),
            ],
          ),
        ),
    ];
  }
}
