import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../../../app/staff_routes.dart';
import '../../../core/paged_list.dart';
import '../../gym/data/branches_repository.dart';
import '../../scan/presentation/check_in_result.dart';
import '../data/shifts_repository.dart';
import '../domain/shifts.dart';
import 'shift_text.dart';

/// Who is clocked in now at the staff member's branches. Owners, managers
/// and accountants also see who hasn't come for a shift going on.
class StaffInNowPage extends ConsumerStatefulWidget {
  const StaffInNowPage({super.key});

  @override
  ConsumerState<StaffInNowPage> createState() => _StaffInNowPageState();
}

class _StaffInNowPageState extends ConsumerState<StaffInNowPage> {
  /// Null is every branch.
  int? _branchId;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final inNow = ref.watch(staffInNowProvider);
    final branches = ref.watch(deskBranchesProvider).value ?? const [];
    return Scaffold(
      appBar: AppBar(title: Text(l10n.shiftsStaffIn)),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(staffInNowProvider);
          // What went wrong shows in its place on the page.
          try {
            await ref.read(staffInNowProvider.future);
          } on Failure {
            return;
          }
        },
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            if (branches.length > 1)
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final (id, name) in [
                    (null, l10n.numbersAllBranches),
                    for (final branch in branches) (branch.id, branch.name),
                  ])
                    ChoiceChip(
                      key: Key('in-now-${id ?? 'all'}'),
                      label: Text(name),
                      selected: _branchId == id,
                      onSelected: (_) => setState(() => _branchId = id),
                    ),
                ],
              ),
            ...switch (inNow) {
              AsyncData(:final value) => _people(value),
              AsyncError(:final error) => [
                const SizedBox(height: 12),
                LoadFailedCard(
                  failure: error is Failure ? error : const UnexpectedFailure(),
                  onRetry: () => ref.invalidate(staffInNowProvider),
                ),
              ],
              _ => const [listLoading],
            },
          ],
        ),
      ),
    );
  }

  List<Widget> _people(StaffInNow inNow) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    bool isShown(ShiftBranch branch) => _branchId == null || branch.id == _branchId;
    final people = inNow.people.where((each) => isShown(each.branch)).toList();
    final late = inNow.late?.where((each) => isShown(each.branch)).toList();
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 4),
      child: Text(text, style: textTheme.titleMedium),
    );
    Widget person(
      Key key,
      ShiftPerson person,
      ShiftBranch branch,
      String when,
      IconData icon,
      Color color, {
      VoidCallback? onTap,
    }) => ListTile(
      key: key,
      onTap: onTap,
      trailing: onTap == null ? null : const Icon(Icons.chevron_right_rounded),
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: color),
      title: Text(person.name),
      subtitle: Text([staffRoleName(l10n, person.role), branch.name, when].join(' · ')),
    );
    return [
      if (late != null && late.isNotEmpty) ...[
        heading(l10n.staffInLate),
        for (final each in late)
          person(
            Key('late-${each.shiftId}'),
            each.person,
            each.branch,
            shiftHoursText(dates, each.startsAt, each.endsAt),
            Icons.running_with_errors_rounded,
            AppColors.danger,
            // Whoever is told who is late sees the rota, to put it right.
            onTap: () => unawaited(
              context.push(StaffRoutes.personWeek(each.person.id, LocalDate.of(each.startsAt.toLocal()).toIso())),
            ),
          ),
      ],
      heading(l10n.staffInHeading),
      if (people.isEmpty) Text(l10n.staffInNobody, style: textTheme.bodyMedium),
      for (final each in people)
        person(
          Key('in-${each.person.id}'),
          each.person,
          each.branch,
          l10n.staffInSince(dates.time(each.since)),
          Icons.watch_later_rounded,
          CheckInResultView.letInColor,
        ),
      if (late != null && late.isEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Text(l10n.staffInNobodyLate, style: textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary)),
        ),
    ];
  }
}
