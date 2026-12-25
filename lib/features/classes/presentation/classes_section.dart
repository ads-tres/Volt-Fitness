import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/design/brand.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/controls.dart';
import '../../../core/design/widgets/surfaces.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/date_text.dart';
import '../../../l10n/app_localizations.dart';
import '../../payments/presentation/pay_button.dart';
import '../../payments/presentation/pay_owed.dart';
import '../data/classes_repository.dart';
import '../domain/classes.dart';
import 'buy_class_pass_page.dart';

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
    // Passes in use or still owed on; used-up and ended ones are history.
    final passes = [
      for (final pass in ref.watch(classPassesProvider).value ?? const <ClassPass>[])
        if (pass.isCurrent || pass.owes) pass,
    ];
    final sellsPasses = ref.watch(classPassShopProvider).value?.types.isNotEmpty ?? false;
    if (!hasClasses && coming.isEmpty && passes.isEmpty) return const SizedBox.shrink();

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
        for (final pass in passes)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ClassPassCard(pass: pass),
          ),
        if (hasClasses || coming.isNotEmpty)
          _LinkCard(
            icon: Icons.calendar_month_rounded,
            title: l10n.classesSeeTimetable,
            hint: coming.isEmpty ? l10n.classesTimetableHint : null,
            onTap: () => context.go(AppRoutes.classes),
          ),
        if (sellsPasses) ...[
          const SizedBox(height: 10),
          _LinkCard(
            key: const Key('buy-class-pass'),
            icon: Icons.add_rounded,
            title: l10n.classPassBuy,
            hint: passes.isEmpty ? l10n.classPassNoneBody : null,
            onTap: () => context.go(AppRoutes.buyClassPass),
          ),
        ],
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

/// A class pass at a glance: classes left to book, dates, what it covers,
/// and what is still owed, with **Pay now**.
class ClassPassCard extends ConsumerWidget {
  const ClassPassCard({super.key, required this.pass});

  final ClassPass pass;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final languageCode = ref.watch(languageCodeProvider);
    return AppCard(
      key: Key('class-pass-${pass.id}'),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClassBadge(
                icon: Icons.confirmation_number_rounded,
                color: pass.isCurrent ? context.brand.primary : AppColors.textTertiary,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: Text(pass.name, style: textTheme.titleSmall)),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            passStatusLabel(l10n, pass.status),
                            textAlign: TextAlign.end,
                            style: textTheme.labelLarge?.copyWith(color: AppColors.textSecondary),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      [
                        passCovers(l10n, everyClass: pass.coversEveryClass, classTypes: pass.classTypes),
                        ?pass.branchName,
                        l10n.planDates(dates.date(pass.startsOn), dates.date(pass.endsOn)),
                      ].join(' · '),
                      style: textTheme.bodySmall,
                    ),
                    if (pass.isCurrent) ...[
                      const SizedBox(height: 6),
                      Text(
                        [
                          l10n.classPassLeftToBook(pass.leftToBook, pass.classesCount),
                          if (pass.classesBooked > 0) l10n.classPassBooked(pass.classesBooked),
                        ].join(' · '),
                        style: textTheme.bodyMedium,
                      ),
                    ],
                    // Paid in parts, the amounts are below.
                    if (pass.owes && pass.parts == null)
                      Text(
                        l10n.trainingOwes(pass.balanceDue!.format(languageCode)),
                        style: textTheme.bodySmall?.copyWith(color: AppColors.danger),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (pass.owes) ...[
            const SizedBox(height: 12),
            if (pass.parts == null)
              PayButton(label: l10n.payNow, start: (ref) => ref.read(classesRepositoryProvider).payPass(pass.id))
            else
              PayOwed(
                owed: pass.balanceDue!,
                parts: pass.parts,
                start: (ref, pay) => ref.read(classesRepositoryProvider).payPass(pass.id, pay: pay),
              ),
          ],
        ],
      ),
    );
  }
}

String passStatusLabel(AppLocalizations l10n, ClassPassStatus status) => switch (status) {
  ClassPassStatus.active => l10n.trainingStatusActive,
  ClassPassStatus.usedUp => l10n.trainingStatusUsedUp,
  ClassPassStatus.expired => l10n.trainingStatusExpired,
  ClassPassStatus.cancelled => l10n.statusCancelled,
  ClassPassStatus.unknown => l10n.statusUnknown,
};

class _LinkCard extends StatelessWidget {
  const _LinkCard({super.key, required this.icon, required this.title, required this.onTap, this.hint});

  final IconData icon;
  final String title;
  final String? hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(14),
    onTap: onTap,
    child: Row(
      children: [
        ClassBadge(icon: icon, color: context.brand.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleSmall),
              if (hint case final hint?) Text(hint, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        Icon(Icons.arrow_forward_rounded, color: context.brand.primary),
      ],
    ),
  );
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
