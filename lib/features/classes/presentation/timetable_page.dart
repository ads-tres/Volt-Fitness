import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/design/brand.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/controls.dart';
import '../../../core/design/widgets/feedback.dart';
import '../../../core/design/widgets/surfaces.dart';
import '../../../core/errors/failure.dart';
import '../../../core/errors/failure_messages.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/time/date_text.dart';
import '../../../l10n/app_localizations.dart';
import '../../home/data/dashboard_repository.dart';
import '../data/classes_repository.dart';
import '../domain/classes.dart';
import 'classes_section.dart';

/// The gym's classes for the next two weeks, day by day: places left, the
/// member's own place, and the way to book one, join the waiting list or
/// give a place up.
class TimetablePage extends ConsumerWidget {
  const TimetablePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final timetable = ref.watch(timetableProvider);

    return SoftBackground(
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () {
            ref.invalidate(classBookingsProvider);
            return ref.refresh(timetableProvider.future);
          },
          child: ListView(
            key: const Key('timetable'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              ScreenHeader(
                leading: HeaderButton(
                  tooltip: l10n.back,
                  // Opened from a notification there may be nothing to go back to.
                  onPressed: () => context.canPop() ? context.pop() : context.go(AppRoutes.membership),
                  child: const Icon(Icons.arrow_back_rounded, color: AppColors.ink),
                ),
                title: l10n.classesTitle,
              ),
              const SizedBox(height: 8),
              ...switch (timetable) {
                AsyncData(:final value) when value.isEmpty => [
                  const SizedBox(height: 16),
                  AppCard(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      l10n.classesNone,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                    ),
                  ),
                ],
                AsyncData(:final value) => _byDay(ref.watch(dateTextProvider), value),
                AsyncError(:final error) => [
                  const SizedBox(height: 16),
                  LoadFailedCard(
                    failure: error is Failure ? error : const UnexpectedFailure(),
                    onRetry: () => ref.invalidate(timetableProvider),
                  ),
                ],
                _ => [
                  const Padding(
                    padding: EdgeInsets.all(48),
                    child: Center(child: CircularProgressIndicator(strokeWidth: 2.4)),
                  ),
                ],
              },
            ],
          ),
        ),
      ),
    );
  }

  /// A header for each day, then its classes, soonest first.
  static List<Widget> _byDay(DateText dates, List<GroupClass> classes) {
    final sorted = [...classes]..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    return [
      for (final (index, groupClass) in sorted.indexed) ...[
        if (index == 0 || sorted[index - 1].startsAt.date != groupClass.startsAt.date) ...[
          const SizedBox(height: 16),
          SectionHeader(dates.weekdayDate(groupClass.startsAt.date)),
        ],
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: ClassCard(key: Key('class-${groupClass.id}'), groupClass: groupClass),
        ),
      ],
    ];
  }
}

/// A class on the timetable, with what the member can do about it.
class ClassCard extends ConsumerStatefulWidget {
  const ClassCard({super.key, required this.groupClass});

  final GroupClass groupClass;

  @override
  ConsumerState<ClassCard> createState() => _ClassCardState();
}

class _ClassCardState extends ConsumerState<ClassCard> {
  var _busy = false;

  void _refresh() {
    ref
      ..invalidate(timetableProvider)
      ..invalidate(classBookingsProvider)
      // A place booked with a class pass holds one of its classes.
      ..invalidate(classPassesProvider);
    // A class booked through a visit pack holds one of its visits.
    unawaited(ref.read(dashboardProvider.notifier).refresh());
  }

  Future<void> _run(Future<String> Function(AppLocalizations l10n) action) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final message = await action(l10n);
      _refresh();
      messenger.showSnackBar(SnackBar(content: Text(message)));
    } on Failure catch (failure) {
      // What the rules refuse comes in the API's own words, such as "This
      // member has another class then." or "Call the gym."
      final message = switch (failure) {
        ValidationFailure(:final fieldErrors) when fieldErrors.isNotEmpty => fieldErrors.values.first.first,
        ValidationFailure(message: final message?) => message,
        _ => failureMessage(l10n, failure),
      };
      messenger.showSnackBar(SnackBar(content: Text(message)));
      if (failure is ValidationFailure) _refresh();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _book() => _run((l10n) async {
    final booking = await ref.read(classesRepositoryProvider).book(widget.groupClass.id);
    return booking.status == ClassBookingStatus.waiting ? l10n.classWaiting : l10n.classBooked;
  });

  Future<void> _cancel(MyPlace place) async {
    final l10n = context.l10n;
    final waiting = place.status == ClassBookingStatus.waiting;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(waiting ? l10n.classLeaveTitle : l10n.classGiveUpTitle),
        content: Text('${widget.groupClass.name}\n${classWhen(l10n, ref.read(dateTextProvider), widget.groupClass)}'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.sessionKeep)),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(waiting ? l10n.classLeaveWaitlist : l10n.classGiveUp),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run((l10n) async {
      await ref.read(classesRepositoryProvider).cancel(place.bookingId);
      return waiting ? l10n.classLeftWaitlist : l10n.classGivenUp;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final brand = context.brand;
    final dates = ref.watch(dateTextProvider);
    final groupClass = widget.groupClass;
    final place = groupClass.myPlace;
    // The timetable doesn't say whether a place can still be given up; the
    // member's bookings do.
    final canCancel =
        place != null &&
        (ref.watch(classBookingsProvider).value ?? const <ClassBooking>[]).any(
          (booking) => booking.id == place.bookingId && booking.canCancel,
        );
    final booked = place?.status == ClassBookingStatus.booked;

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(groupClass.name, style: textTheme.titleSmall)),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  switch (groupClass) {
                    GroupClass(isFull: false, :final placesLeft) => l10n.classPlacesLeft(placesLeft),
                    GroupClass(waiting: 0) => l10n.classFull,
                    GroupClass(:final waiting) => '${l10n.classFull} · ${l10n.classWaitingCount(waiting)}',
                  },
                  textAlign: TextAlign.end,
                  style: textTheme.labelLarge?.copyWith(
                    color: groupClass.isFull ? AppColors.danger : AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          Text(
            '${dates.time(groupClass.startsAt.wallClock)} · ${l10n.trainingMinutes(groupClass.minutes)}',
            style: textTheme.bodyMedium,
          ),
          Text(
            [
              if (groupClass.trainer case final trainer?) l10n.trainingWith(trainer),
              if (groupClass.branchName.isNotEmpty) groupClass.branchName,
              ?groupClass.room,
            ].join(' · '),
            style: textTheme.bodySmall,
          ),
          if (groupClass.description case final description?) ...[
            const SizedBox(height: 4),
            Text(
              description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall?.copyWith(color: AppColors.textTertiary),
            ),
          ],
          if (place != null) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(
                  booked ? Icons.check_circle_rounded : Icons.hourglass_top_rounded,
                  size: 18,
                  color: booked ? brand.primary : AppColors.ink,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    [
                      placeStatusLabel(l10n, place.status),
                      if (place.bookedWith.passName case final pass?) l10n.classUsesPass(pass),
                    ].join(' · '),
                    style: textTheme.labelLarge?.copyWith(
                      color: booked ? brand.primary : AppColors.ink,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            if (canCancel)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: _busy
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
                      )
                    : TextButton(
                        onPressed: () => unawaited(_cancel(place)),
                        child: Text(booked ? l10n.classGiveUp : l10n.classLeaveWaitlist),
                      ),
              ),
          ] else if (groupClass.canBook) ...[
            if (groupClass.booksWith?.passName case final pass?) ...[
              const SizedBox(height: 6),
              Text(l10n.classUsesPass(pass), style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
            ],
            const SizedBox(height: 12),
            PrimaryButton(
              label: groupClass.isFull ? l10n.classJoinWaitlist : l10n.classBook,
              isLoading: _busy,
              onPressed: _busy ? null : () => unawaited(_book()),
            ),
          ] else if (groupClass.whyNot case final reason?) ...[
            const SizedBox(height: 8),
            Text(reason, style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
            // A class the plan doesn't include can still be booked with a pass.
            if (ref.watch(classPassShopProvider).value case ClassPassShop(canBuy: true, :final types)
                when types.isNotEmpty)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(onPressed: () => context.go(AppRoutes.buyClassPass), child: Text(l10n.classPassBuy)),
              ),
          ],
        ],
      ),
    );
  }
}
