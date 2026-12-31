import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/time/date_text.dart';
import '../../../core/desk_session.dart';
import '../../gym/data/branches_repository.dart';
import '../../training/presentation/trainer_hours_page.dart';
import '../data/rota_repository.dart';
import '../domain/rota.dart';

/// The branches one of the staff works at, once they are known.
List<({int id, String name})> watchBranchesOf(WidgetRef ref, int staffId) {
  final staff = ref.watch(rotaStaffProvider).value?.where((member) => member.id == staffId).firstOrNull;
  if (staff == null) return const [];
  return staff.branches ??
      [
        for (final branch in ref.watch(deskBranchesProvider).value ?? const <DeskBranch>[])
          (id: branch.id, name: branch.name),
      ];
}

/// The desk's branch when they work there, or else the first of theirs.
int branchToStartWith(WidgetRef ref, List<({int id, String name})> branches) {
  final here = switch (ref.read(deskSessionProvider)) {
    DeskSignedIn(branch: final branch?) => branch.id,
    _ => throw StateError('No branch is chosen'),
  };
  return branches.isEmpty || branches.any((branch) => branch.id == here) ? here : branches.first.id;
}

/// When someone works, from half hour to half hour, and at which of their
/// [branches]. Ending earlier than they start means the next morning. The
/// fields have the keys `from-{index}-…`, `to-{index}-…` and
/// `branch-{index}-…`.
class HoursFields extends ConsumerWidget {
  const HoursFields({
    super.key,
    required this.index,
    required this.hours,
    required this.branches,
    required this.onChanged,
    required this.onRemove,
  });

  final int index;
  final WorkHours hours;
  final List<({int id, String name})> branches;

  /// Null while saving.
  final ValueChanged<WorkHours>? onChanged;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final dates = ref.watch(dateTextProvider);

    /// Every half hour of the day, and [value] when it is between two.
    Widget time(String key, String label, String value, WorkHours Function(String) change) => FieldLabel(
      label,
      child: DropdownButtonFormField<String>(
        key: Key('$key-$index-$value'),
        initialValue: value,
        isExpanded: true,
        icon: const Icon(VoltIcons.down, size: 18),
        decoration: InputDecoration(),
        items: [
          for (final minutes in <int>{
            for (var minutes = 0; minutes < 24 * 60; minutes += 30) minutes,
            minutesOfClock(value),
          }.toList()..sort())
            DropdownMenuItem(value: clockOfMinutes(minutes), child: Text(windowTime(dates, clockOfMinutes(minutes)))),
        ],
        onChanged: onChanged == null ? null : (chosen) => onChanged!(change(chosen!)),
      ),
    );

    final isTheirs = branches.any((branch) => branch.id == hours.branchId);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: time(
                'from',
                l10n.deskHoursFrom,
                hours.startsAt,
                (at) => (branchId: hours.branchId, startsAt: at, endsAt: hours.endsAt),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: time(
                'to',
                l10n.deskHoursTo,
                hours.endsAt,
                (at) => (branchId: hours.branchId, startsAt: hours.startsAt, endsAt: at),
              ),
            ),
            IconButton(
              key: Key('remove-hours-$index'),
              tooltip: l10n.deskHoursRemove,
              onPressed: onRemove,
              icon: const Icon(VoltIcons.close, size: 20),
            ),
          ],
        ),
        if (runsOvernight(hours.startsAt, hours.endsAt))
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              l10n.rotaNextMorning,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
            ),
          ),
        if (branches.length > 1 || (branches.isNotEmpty && !isTheirs)) ...[
          const SizedBox(height: 8),
          FieldLabel(
            l10n.invoiceBranch,
            child: DropdownButtonFormField<int>(
              key: Key('branch-$index-${hours.branchId}'),
              // Hours at a branch they left are moved to one of theirs.
              initialValue: isTheirs ? hours.branchId : null,
              isExpanded: true,
              icon: const Icon(VoltIcons.down, size: 18),
              decoration: InputDecoration(),
              items: [for (final branch in branches) DropdownMenuItem(value: branch.id, child: Text(branch.name))],
              onChanged: onChanged == null
                  ? null
                  : (id) => onChanged!((branchId: id!, startsAt: hours.startsAt, endsAt: hours.endsAt)),
            ),
          ),
        ],
      ],
    );
  }
}
