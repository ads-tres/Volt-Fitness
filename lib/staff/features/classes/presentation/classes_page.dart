import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/dial.dart';
import '../../../../core/design/widgets/feedback.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/time/clock.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../../../app/staff_routes.dart';
import '../../../core/day_switcher.dart';
import '../../../core/page_bar.dart';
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

  void _choose(LocalDate? day) => setState(() => _chosen = day);

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final LocalDate day = _chosen ?? ref.watch(todayProvider);
    final classes = ref.watch(deskClassesProvider(day));
    return Scaffold(
      appBar: PageBar(
        title: l10n.classesTitle,
        actions: [DayPicker(name: 'classes', day: _chosen, onChanged: _choose)],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(deskClassesProvider(day).future).then((_) {}, onError: (_) {}),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
          children: [
            DaySwitcher(day: _chosen, onChanged: _choose),
            const SizedBox(height: 8),
            ...switch (classes) {
              AsyncData(value: []) => [EmptyNote(l10n.deskClassesNoneThisDay)],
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
    final cancelled = groupClass.cancelled;
    return LineRow(
      key: Key('class-${groupClass.id}'),
      padding: const EdgeInsets.symmetric(vertical: 18),
      onTap: () => context.push(StaffRoutes.groupClass(groupClass.id)),
      child: Row(
        children: [
          Dial(
            size: 64,
            total: groupClass.capacity,
            left: cancelled ? 0 : groupClass.booked,
            color: AppColors.ink,
            child: ExcludeSemantics(child: DialNumber('${groupClass.booked}')),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  groupClass.name,
                  style: textTheme.titleMedium?.copyWith(decoration: cancelled ? TextDecoration.lineThrough : null),
                ),
                Text(
                  '${dates.time(groupClass.startsAt.wallClock)} · ${l10n.trainingMinutes(groupClass.minutes)}',
                  style: textTheme.bodyMedium,
                ),
                Text(
                  [groupClass.trainerName ?? l10n.deskClassNoTrainer, ?groupClass.room].join(' · '),
                  style: textTheme.bodySmall,
                ),
                StatusText(
                  cancelled ? l10n.memberStatusCancelled : deskClassPlaces(context, groupClass),
                  color: cancelled || groupClass.isFull ? AppColors.attention : AppColors.textSecondary,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const Chevron(),
        ],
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
