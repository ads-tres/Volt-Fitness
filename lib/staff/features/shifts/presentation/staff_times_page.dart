import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/form_sheet.dart';
import '../../../core/paged_list.dart';
import '../data/rota_repository.dart';
import '../domain/requests.dart';
import '../domain/rota.dart';
import 'answer_dialog.dart';
import 'rota_widgets.dart';
import 'shift_text.dart';
import 'staff_time_sheet.dart';

/// "8:00 AM – 4:00 PM", "8:00 AM – still in", or "8:00 AM – not known".
String staffTimeText(AppLocalizations l10n, DateText dates, StaffTime time) => [
  dates.time(time.inAt),
  switch (time.outAt) {
    null => l10n.timesStillInShort,
    _ when time.isEndUnknown => l10n.timesUnknown,
    final outAt => dates.time(outAt),
  },
].join(' – ');

String _filterName(AppLocalizations l10n, TimesFilter filter) => switch (filter) {
  TimesFilter.all => l10n.timesAll,
  TimesFilter.toCheck => l10n.timesToCheck,
  TimesFilter.stillIn => l10n.timesStillIn,
  TimesFilter.byHand => l10n.timesByHand,
  TimesFilter.removed => l10n.timesRemoved,
};

/// What there is to say of a time beyond when: to check first of all.
List<(String, Color)> _marks(AppLocalizations l10n, StaffTime time) => [
  if (time.removed) (l10n.timesRemoved, AppColors.textSecondary),
  if (time.toCheck && !time.removed) (l10n.timesToCheck, AppColors.danger),
  if (time.isCorrected) (l10n.timesCorrected, AppColors.textSecondary),
  if (time.recordedBy != null) (l10n.timesByHand, AppColors.textSecondary),
  if (time.shift == null && !time.removed) (l10n.timesExtra, AppColors.textSecondary),
];

/// When staff came and went, the latest first, for owners, managers and
/// accountants: everyone's, or [person]'s, in [month] when it is given.
/// Owners and managers put them right here: those closed for whoever forgot
/// to clock out, and times nobody could clock in for.
class StaffTimesPage extends ConsumerStatefulWidget {
  const StaffTimesPage({super.key, this.person, this.month, this.filter = TimesFilter.all});

  final Colleague? person;
  final LocalDate? month;
  final TimesFilter filter;

  @override
  ConsumerState<StaffTimesPage> createState() => _StaffTimesPageState();
}

class _StaffTimesPageState extends ConsumerState<StaffTimesPage> {
  late var _filter = widget.filter;
  late var _person = widget.person;
  late var _month = widget.month;

  /// Null is every branch.
  int? _branchId;

  void _say(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  Future<void> _record() async {
    final person = _person;
    final mayBeTheirs = person != null && ref.read(rotaRightsProvider).mayCorrect(person.id);
    final recorded = await showRecordTimeSheet(context, person: mayBeTheirs ? person : null);
    if (recorded != null && mounted) _say(context.l10n.timesRecordedDone(recorded));
  }

  Future<void> _open(StaffTime time) async {
    final action = await showFormSheet<_Action>(context, _TimeDetails(time: time));
    if (action == null || !mounted) return;
    final l10n = context.l10n;
    switch (action) {
      case _Action.correct:
        if (await showCorrectTimeSheet(context, time) && mounted) _say(l10n.timesCorrectedDone);
      case _Action.remove:
        final container = ProviderScope.containerOf(context, listen: false);
        final rota = ref.read(rotaRepositoryProvider);
        final removed = await askToAnswer(
          context,
          name: 'remove-time',
          title: l10n.timesRemoveTitle,
          body: [l10n.timesRemoveBody],
          confirmLabel: l10n.timesRemove,
          asksWhy: true,
          needsNote: true,
          noteLabel: l10n.timesReason,
          noteHelp: l10n.timesReasonKept,
          isRefusal: true,
          answer: (reason) async {
            try {
              await rota.removeTime(time.id, reason: reason ?? '');
              reloadRota(container.invalidate);
            } on NetworkFailure {
              // It may have been removed although the answer was lost.
              reloadRota(container.invalidate);
              rethrow;
            }
          },
        );
        if (removed && mounted) _say(l10n.timesRemovedDone);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final provider = staffTimesProvider((filter: _filter, staffId: _person?.id, branchId: _branchId, month: _month));
    final times = ref.watch(provider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.timesTitle)),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(provider),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            if (ref.watch(rotaRightsProvider).mayRecord)
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  key: const Key('record-time'),
                  onPressed: _record,
                  icon: const Icon(Icons.more_time_rounded, size: 20),
                  label: Text(l10n.timesRecord),
                ),
              ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                // Removing these shows everyone's, and every month's.
                if (_person case final person?)
                  InputChip(
                    key: const Key('times-person'),
                    label: Text(person.name),
                    onDeleted: () => setState(() => _person = null),
                  ),
                if (_month case final month?)
                  InputChip(
                    key: const Key('times-month'),
                    label: Text(DateFormat.yMMMM(ref.watch(languageCodeProvider)).format(month.toDateTime())),
                    onDeleted: () => setState(() => _month = null),
                  ),
                for (final filter in TimesFilter.values)
                  ChoiceChip(
                    key: Key('times-${filter.name}'),
                    label: Text(_filterName(l10n, filter)),
                    selected: _filter == filter,
                    onSelected: (_) => setState(() => _filter = filter),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            BranchChoice(selected: _branchId, onSelected: (id) => setState(() => _branchId = id)),
            const SizedBox(height: 8),
            if (times.items.isEmpty && !times.isLoading && times.failure == null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  _filter == TimesFilter.all ? l10n.timesNone : l10n.timesNoneSuch,
                  style: textTheme.bodyMedium,
                ),
              ),
            for (final time in times.items)
              ListTile(
                key: Key('time-${time.id}'),
                contentPadding: EdgeInsets.zero,
                title: Text(time.staff.name),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      [
                        dates.weekdayDate(LocalDate.of(time.inAt.toLocal())),
                        staffTimeText(l10n, dates, time),
                      ].join(' · '),
                      style: textTheme.bodyMedium,
                    ),
                    Text(
                      [
                        time.branch.name,
                        if (time.minutes case final minutes? when !time.isEndUnknown) durationText(l10n, minutes),
                      ].join(' · '),
                      style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                    ),
                    for (final (text, color) in _marks(l10n, time))
                      Text(
                        text,
                        style: textTheme.bodySmall?.copyWith(color: color, fontWeight: FontWeight.w600),
                      ),
                  ],
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => _open(time),
              ),
            ...pagedFooter(
              context,
              times,
              () => ref.read(provider.notifier).loadMore(),
              () => ref.read(provider.notifier).loadMore(),
            ),
          ],
        ),
      ),
    );
  }
}

enum _Action { correct, remove }

/// One time in full: the shift it was for, who changed it and why, and, for
/// whoever may, correcting and removing it.
class _TimeDetails extends ConsumerWidget {
  const _TimeDetails({required this.time});

  final StaffTime time;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final secondary = textTheme.bodySmall?.copyWith(color: AppColors.textSecondary);

    String moments(DateTime inAt, DateTime? outAt) => [
      dates.dayMonth(LocalDate.of(inAt.toLocal())),
      '${dates.time(inAt)} – ${outAt == null ? l10n.timesStillInShort : dates.time(outAt)}',
    ].join(', ');
    String what(TimeChange change) => switch ((change.wasInAt, change.inAt)) {
      (final was?, final now?) => l10n.timesChangeCorrected(moments(was, change.wasOutAt), moments(now, change.outAt)),
      (final was?, null) => l10n.timesChangeRemoved(moments(was, change.wasOutAt)),
      (null, final now?) => l10n.timesChangeRecorded(moments(now, change.outAt)),
      (null, null) => '',
    };

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(time.staff.name, style: textTheme.titleLarge),
            const SizedBox(height: 6),
            Text(dates.weekdayDate(LocalDate.of(time.inAt.toLocal())), style: textTheme.bodyMedium),
            Text(staffTimeText(l10n, dates, time), key: const Key('time-moments'), style: textTheme.titleMedium),
            Text(
              [
                time.branch.name,
                if (time.minutes case final minutes? when !time.isEndUnknown) durationText(l10n, minutes),
              ].join(' · '),
              style: textTheme.bodyMedium,
            ),
            if (time.shift case final shift?)
              Text(
                l10n.timesForShift(shiftHoursText(dates, shift.startsAt, shift.endsAt)),
                style: textTheme.bodyMedium,
              ),
            for (final (text, color) in _marks(l10n, time))
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(text, style: textTheme.titleSmall?.copyWith(color: color)),
              ),
            if (time.toCheck && !time.removed) ...[
              const SizedBox(height: 4),
              Text(time.isEndUnknown ? l10n.timesCheckUnknown : l10n.timesCheckShift, style: textTheme.bodyMedium),
            ],
            if (time.changes.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(l10n.timesChanges, style: textTheme.titleSmall),
              for (final change in time.changes)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(what(change), style: textTheme.bodyMedium),
                      Text(change.reason, style: textTheme.bodyMedium),
                      Text(
                        [
                          change.by,
                          if (change.at case final at?) '${dates.date(LocalDate.of(at.toLocal()))}, ${dates.time(at)}',
                        ].join(' · '),
                        style: secondary,
                      ),
                    ],
                  ),
                ),
            ],
            if (!time.removed && ref.watch(rotaRightsProvider).mayCorrect(time.staff.id)) ...[
              const SizedBox(height: 20),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  FilledButton(
                    key: const Key('correct-time'),
                    onPressed: () => Navigator.of(context).pop(_Action.correct),
                    child: Text(l10n.timesCorrect),
                  ),
                  TextButton(
                    key: const Key('remove-time'),
                    onPressed: () => Navigator.of(context).pop(_Action.remove),
                    child: Text(l10n.timesRemove),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
