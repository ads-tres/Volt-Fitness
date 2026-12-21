import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/design/brand.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/controls.dart';
import '../../../core/design/widgets/surfaces.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/date_text.dart';
import '../../../l10n/app_localizations.dart';
import '../data/classes_repository.dart';
import '../domain/classes.dart';

/// "You're booked", "You're on the waiting list" and the like.
String placeStatusLabel(AppLocalizations l10n, ClassBookingStatus status) => switch (status) {
  ClassBookingStatus.booked => l10n.classYouAreBooked,
  ClassBookingStatus.waiting => l10n.classYouAreWaiting,
  ClassBookingStatus.attended => l10n.classYouCame,
  ClassBookingStatus.noShow => l10n.sessionNoShow,
  ClassBookingStatus.cancelled => l10n.statusCancelled,
  ClassBookingStatus.unknown => l10n.statusUnknown,
};

/// "Tue, Dec 3 · 6:00 PM · 60 min", at the gym's time.
String classWhen(AppLocalizations l10n, DateText dates, GroupClass groupClass) => l10n.sessionWhen(
  dates.weekdayDate(groupClass.startsAt.date),
  dates.time(groupClass.startsAt.wallClock),
  groupClass.minutes,
);

/// The Membership tab's group classes: the member's places still to come,
/// and the way to the timetable. Nothing while it loads, and nothing at all
/// at a gym with no classes where the member has no place.
class ClassesSection extends ConsumerWidget {
  const ClassesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final today = ref.watch(todayProvider);
    final hasClasses = ref.watch(timetableProvider).value?.isNotEmpty ?? false;
    final coming = [
      for (final booking in ref.watch(classBookingsProvider).value ?? const <ClassBooking>[])
        if (booking.isComing && booking.groupClass != null && booking.groupClass!.startsAt.date.compareTo(today) >= 0)
          booking,
    ]..sort((a, b) => a.groupClass!.startsAt.compareTo(b.groupClass!.startsAt));
    if (!hasClasses && coming.isEmpty) return const SizedBox.shrink();

    return Column(
      key: const Key('classes'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 28),
        SectionHeader(l10n.classesTitle),
        for (final booking in coming)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _PlaceCard(booking: booking),
          ),
        AppCard(
          padding: const EdgeInsets.all(14),
          onTap: () => context.go(AppRoutes.classes),
          child: Row(
            children: [
              ClassBadge(icon: Icons.calendar_month_rounded, color: context.brand.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.classesSeeTimetable, style: Theme.of(context).textTheme.titleSmall),
                    if (coming.isEmpty) Text(l10n.classesTimetableHint, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_rounded, color: context.brand.primary),
            ],
          ),
        ),
      ],
    );
  }
}

/// A place still to come: the class, when, and booked or waiting.
class _PlaceCard extends ConsumerWidget {
  const _PlaceCard({required this.booking});

  final ClassBooking booking;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final groupClass = booking.groupClass!;
    final booked = booking.status == ClassBookingStatus.booked;
    return AppCard(
      padding: const EdgeInsets.all(14),
      onTap: () => context.go(AppRoutes.classes),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClassBadge(
            icon: booked ? Icons.event_available_rounded : Icons.hourglass_top_rounded,
            color: booked ? context.brand.primary : AppColors.ink,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(groupClass.name, style: textTheme.titleSmall),
                Text(classWhen(l10n, dates, groupClass), style: textTheme.bodySmall),
                Text(
                  placeStatusLabel(l10n, booking.status),
                  style: textTheme.labelLarge?.copyWith(
                    color: booked ? context.brand.primary : AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ClassBadge extends StatelessWidget {
  const ClassBadge({super.key, required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: 44,
    height: 44,
    decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(AppRadii.tile)),
    child: Icon(icon, color: color, size: 22),
  );
}
