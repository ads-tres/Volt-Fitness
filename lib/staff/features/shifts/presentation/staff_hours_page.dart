import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/locale_controller.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/time/local_date.dart';
import '../../../app/staff_routes.dart';
import '../../../core/paged_list.dart';
import '../data/rota_repository.dart';
import '../domain/rota.dart';
import 'rota_widgets.dart';
import 'shift_text.dart';

/// What each person worked in a month, from when they came and went, for
/// owners, managers and accountants. Times to check, of those who forgot to
/// clock out, are a tap away.
class StaffHoursPage extends ConsumerStatefulWidget {
  const StaffHoursPage({super.key});

  @override
  ConsumerState<StaffHoursPage> createState() => _StaffHoursPageState();
}

class _StaffHoursPageState extends ConsumerState<StaffHoursPage> {
  /// Months before this one.
  var _monthsBack = 0;

  /// Null is every branch.
  int? _branchId;

  void _openTimes(LocalDate month, {PersonHours? of, TimesFilter filter = TimesFilter.all}) => unawaited(
    context.push(
      StaffRoutes.staffTimes(
        staffId: of?.person.id,
        name: of?.person.name,
        month: month.toIso(),
        status: filter.apiName,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final today = ref.watch(todayProvider);
    final month = LocalDate.of(DateTime(today.year, today.month - _monthsBack));
    final provider = staffHoursProvider((month: month, branchId: _branchId));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.hoursTitle)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(provider.future).then((_) {}, onError: (_) {}),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            BranchChoice(selected: _branchId, onSelected: (id) => setState(() => _branchId = id)),
            PeriodSwitcher(
              name: 'month',
              text: DateFormat.yMMMM(ref.watch(languageCodeProvider)).format(month.toDateTime()),
              beforeTooltip: l10n.hoursMonthBefore,
              afterTooltip: l10n.hoursMonthAfter,
              onBefore: () => setState(() => _monthsBack++),
              onAfter: _monthsBack == 0 ? null : () => setState(() => _monthsBack--),
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                key: const Key('open-times'),
                onPressed: () => _openTimes(month),
                child: Text(l10n.timesTitle),
              ),
            ),
            ...switch (ref.watch(provider)) {
              AsyncError(:final error) => [
                LoadFailedCard(
                  failure: error is Failure ? error : const UnexpectedFailure(),
                  onRetry: () => ref.invalidate(provider),
                ),
              ],
              AsyncValue(value: final everyone?) when everyone.isEmpty => [
                Text(l10n.hoursNobody, style: textTheme.bodyMedium),
              ],
              AsyncValue(value: final everyone?) => [
                for (final each in everyone)
                  if (_hasHours(each)) _person(each, month),
                if (everyone.where((each) => !_hasHours(each)).toList() case final others when others.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(l10n.hoursNone, style: textTheme.titleSmall?.copyWith(color: AppColors.textSecondary)),
                  const SizedBox(height: 4),
                  Text(
                    others.map((each) => each.person.name).join(', '),
                    key: const Key('without-hours'),
                    style: textTheme.bodyMedium,
                  ),
                ],
              ],
              _ => const [listLoading],
            },
          ],
        ),
      ),
    );
  }

  static bool _hasHours(PersonHours each) =>
      each.hours.shifts > 0 || each.hours.workedMinutes > 0 || each.hours.toCheck > 0;

  Widget _person(PersonHours each, LocalDate month) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      key: Key('hours-${each.person.id}'),
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        onTap: () => _openTimes(month, of: each),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(each.person.name, style: textTheme.titleMedium),
            Text(
              [staffRoleName(l10n, each.person.role), if (each.archived) l10n.hoursArchived].join(' · '),
              style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 6),
            HoursFigures(hours: each.hours),
            if (each.hours.toCheck > 0)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: Key('to-check-${each.person.id}'),
                  style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                  onPressed: () => _openTimes(month, of: each, filter: TimesFilter.toCheck),
                  icon: const Icon(Icons.report_gmailerrorred_rounded, size: 18),
                  label: Text(l10n.hoursTimesToCheck(each.hours.toCheck)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
