import 'dart:math';
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/end_row.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../../../app/staff_routes.dart';
import '../../../core/page_bar.dart';
import '../../../core/paged_list.dart';
import '../data/shifts_repository.dart';
import '../domain/shifts.dart';
import 'rota_widgets.dart';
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
    return Scaffold(
      appBar: PageBar(title: l10n.shiftsStaffIn),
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
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            BranchChoice(name: 'in-now', selected: _branchId, onSelected: (id) => setState(() => _branchId = id)),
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
    final lateShifts = inNow.late?.where((each) => isShown(each.branch)).toList();
    final now = ref.watch(minuteProvider);
    Widget heading(String text) =>
        Padding(padding: const EdgeInsets.only(top: 18), child: SectionHeader(text, space: 4));
    Widget person(Key key, ShiftPerson person, String where, Widget standing, {VoidCallback? onTap}) => LineRow(
      key: key,
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Initials(name: person.name),
          const SizedBox(width: 14),
          Expanded(
            child: EndRow(
              start: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(person.name, style: textTheme.titleSmall),
                  Text('${staffRoleName(l10n, person.role)} · $where', style: textTheme.bodySmall),
                ],
              ),
              end: standing,
            ),
          ),
        ],
      ),
    );
    final late = [
      if (lateShifts != null && lateShifts.isNotEmpty) ...[
        heading(l10n.staffInLate),
        for (final each in lateShifts)
          person(
            Key('late-${each.shiftId}'),
            each.person,
            '${each.branch.name} · ${shiftHoursText(dates, each.startsAt, each.endsAt)}',
            StatusText.attention(
              l10n.shiftLateBy(durationText(l10n, max(1, now.difference(each.startsAt).inMinutes))),
              textAlign: TextAlign.end,
            ),
            // Whoever is told who is late sees the rota, to put it right.
            onTap: () => unawaited(
              context.push(StaffRoutes.personWeek(each.person.id, LocalDate.of(each.startsAt.toLocal()).toIso())),
            ),
          ),
      ],
    ];
    return [
      heading(l10n.staffInHeading),
      if (people.isEmpty) EmptyNote(l10n.staffInNobody),
      for (final each in people)
        person(
          Key('in-${each.person.id}'),
          each.person,
          each.branch.name,
          Text(l10n.staffInSince(dates.time(each.since)), textAlign: TextAlign.end, style: textTheme.labelLarge),
        ),
      ...late,
      if (lateShifts != null && lateShifts.isEmpty) EmptyNote(l10n.staffInNobodyLate),
    ];
  }
}
