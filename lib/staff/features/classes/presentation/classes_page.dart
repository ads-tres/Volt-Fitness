import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/time/clock.dart' as clock;
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../../../app/staff_routes.dart';
import '../../../core/paged_list.dart';
import '../data/desk_classes_repository.dart';
import '../domain/desk_class.dart';

/// The group classes of one day at the desk's branch, today first. Tapping
/// one opens it, to book members and mark who came.
class ClassesPage extends ConsumerStatefulWidget {
  const ClassesPage({super.key});

  @override
  ConsumerState<ClassesPage> createState() => _ClassesPageState();
}

class _ClassesPageState extends ConsumerState<ClassesPage> {
  /// Null is today, also once midnight has passed.
  LocalDate? _chosen;

  void _show(LocalDate day) => setState(() => _chosen = day == ref.read(clock.todayProvider) ? null : day);

  Future<void> _pickDay(LocalDate day) async {
    final today = ref.read(clock.todayProvider);
    final picked = await showDatePicker(
      context: context,
      initialDate: day.toDateTime(),
      firstDate: today.addDays(-365).toDateTime(),
      lastDate: today.addDays(365).toDateTime(),
    );
    if (picked != null && mounted) _show(LocalDate.of(picked));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final today = ref.watch(clock.todayProvider);
    final day = _chosen ?? today;
    final classes = ref.watch(deskClassesProvider(day));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.classesTitle)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(deskClassesProvider(day).future).then((_) {}, onError: (_) {}),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Row(
              children: [
                IconButton(
                  key: const Key('classes-day-before'),
                  tooltip: l10n.deskDayBefore,
                  onPressed: () => _show(day.addDays(-1)),
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                Expanded(
                  child: TextButton(
                    key: const Key('classes-day'),
                    onPressed: () => _pickDay(day),
                    child: Text(
                      [if (day == today) l10n.today, dates.weekdayDate(day)].join(' · '),
                      textAlign: TextAlign.center,
                      style: textTheme.titleMedium,
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('classes-day-after'),
                  tooltip: l10n.deskDayAfter,
                  onPressed: () => _show(day.addDays(1)),
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...switch (classes) {
              AsyncData(value: []) => [Text(l10n.deskClassesNoneThisDay, style: textTheme.bodyMedium)],
              AsyncData(:final value) => [for (final groupClass in value) _ClassCard(groupClass: groupClass)],
              AsyncError(:final error) => [
                LoadFailedCard(
                  failure: error is Failure ? error : const UnexpectedFailure(),
                  onRetry: () => ref.invalidate(deskClassesProvider(day)),
                ),
              ],
              _ => const [listLoading],
            },
          ],
        ),
      ),
    );
  }
}

/// A class in the day's list: when, what, who takes it, and its places.
class _ClassCard extends ConsumerWidget {
  const _ClassCard({required this.groupClass});

  final DeskClass groupClass;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final faint = textTheme.bodySmall?.copyWith(color: AppColors.textSecondary);
    final cancelled = groupClass.cancelled;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          side: const BorderSide(color: AppColors.line),
        ),
        child: InkWell(
          key: Key('class-${groupClass.id}'),
          borderRadius: BorderRadius.circular(AppRadii.control),
          onTap: () => context.push(StaffRoutes.groupClass(groupClass.id)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${dates.time(groupClass.startsAt.wallClock)} · ${l10n.trainingMinutes(groupClass.minutes)}',
                  style: faint,
                ),
                const SizedBox(height: 2),
                Text(
                  groupClass.name,
                  style: textTheme.titleMedium?.copyWith(decoration: cancelled ? TextDecoration.lineThrough : null),
                ),
                Text(
                  [groupClass.trainerName ?? l10n.deskClassNoTrainer, ?groupClass.room].join(' · '),
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  cancelled ? l10n.memberStatusCancelled : deskClassPlaces(context, groupClass),
                  style: textTheme.titleSmall?.copyWith(color: cancelled ? AppColors.danger : null),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// "8 of 12 booked", with "Full" and how many wait.
String deskClassPlaces(BuildContext context, DeskClass groupClass) {
  final l10n = context.l10n;
  return [
    l10n.deskClassPlaces(groupClass.booked, groupClass.capacity),
    if (groupClass.isFull) l10n.classFull,
    if (groupClass.waiting > 0) l10n.classWaitingCount(groupClass.waiting),
  ].join(' · ');
}
