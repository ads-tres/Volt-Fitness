import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/design/widgets/controls.dart';
import '../../../core/design/widgets/dial.dart';
import '../../../core/design/widgets/surfaces.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/date_text.dart';
import '../../../core/time/local_date.dart';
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

/// The member's places still to come, soonest first.
List<ClassBooking> comingPlaces(List<ClassBooking> bookings, LocalDate today) => [
  for (final booking in bookings)
    if (booking.isComing && booking.groupClass != null && booking.groupClass!.startsAt.date.compareTo(today) >= 0)
      booking,
]..sort((a, b) => a.groupClass!.startsAt.compareTo(b.groupClass!.startsAt));

/// The Plan tab's group classes: the next place, the way to the timetable
/// and the class passes. Nothing while it loads, and nothing at all at a gym
/// with no classes where the member has no place.
class ClassesSection extends ConsumerWidget {
  const ClassesSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final dates = ref.watch(dateTextProvider);
    final hasClasses = ref.watch(timetableProvider).value?.isNotEmpty ?? false;
    final coming = comingPlaces(ref.watch(classBookingsProvider).value ?? const [], ref.watch(todayProvider));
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
        if (hasClasses || coming.isNotEmpty)
          OpenRow(
            title: l10n.classesTitle,
            subtitle: coming.isEmpty ? l10n.classesTimetableHint : null,
            below: coming.isEmpty ? null : _Places(coming: coming, dates: dates),
            onTap: () => context.go(AppRoutes.classes),
          ),
        for (final pass in passes) ClassPassCard(pass: pass),
        if (sellsPasses)
          OpenRow(
            key: const Key('buy-class-pass'),
            title: l10n.classPassBuy,
            subtitle: passes.isEmpty ? l10n.classPassNoneBody : null,
            onTap: () => context.go(AppRoutes.buyClassPass),
          ),
      ],
    );
  }
}

/// "Next: Yoga, Fri, Jan 1, 7:00 AM", and the places after it.
class _Places extends StatelessWidget {
  const _Places({required this.coming, required this.dates});

  final List<ClassBooking> coming;
  final DateText dates;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    String when(GroupClass groupClass) =>
        l10n.fromTogether(dates.weekdayDate(groupClass.startsAt.date), dates.time(groupClass.startsAt.wallClock));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, booking) in coming.indexed)
          Text(
            [
              if (index == 0)
                l10n.classesNext(booking.groupClass!.name, when(booking.groupClass!))
              else
                l10n.fromTogether(booking.groupClass!.name, when(booking.groupClass!)),
              if (booking.status == ClassBookingStatus.waiting) placeStatusLabel(l10n, booking.status),
            ].join(' · '),
            style: Theme.of(context).textTheme.bodySmall,
          ),
      ],
    );
  }
}

/// A class pass at a glance: classes left to book as a dial, dates, what it
/// covers, and what is still owed, with **Pay now**.
class ClassPassCard extends ConsumerWidget {
  const ClassPassCard({super.key, required this.pass});

  final ClassPass pass;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    return LineRow(
      key: Key('class-pass-${pass.id}'),
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Dial(
                size: 60,
                total: pass.classesCount,
                left: pass.isCurrent ? pass.leftToBook : 0,
                child: ExcludeSemantics(child: DialNumber('${pass.isCurrent ? pass.leftToBook : 0}', size: 20)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(pass.name, style: textTheme.titleMedium),
                    const SizedBox(height: 2),
                    if (pass.isCurrent)
                      Text(
                        [
                          l10n.classPassLeftToBook(pass.leftToBook, pass.classesCount),
                          if (pass.classesBooked > 0) l10n.classPassBooked(pass.classesBooked),
                        ].join(' · '),
                        style: textTheme.bodySmall,
                      )
                    else
                      Text(passStatusLabel(l10n, pass.status), style: textTheme.bodySmall),
                    Text(
                      [
                        passCovers(l10n, everyClass: pass.coversEveryClass, classTypes: pass.classTypes),
                        ?pass.branchName,
                        l10n.planDates(dates.date(pass.startsOn), dates.date(pass.endsOn)),
                      ].join(' · '),
                      style: textTheme.bodySmall,
                    ),
                    // Paid in parts, the amounts are below.
                    if (pass.owes && pass.parts == null)
                      StatusText.attention(l10n.trainingOwes(pass.balanceDue!.format(ref.watch(languageCodeProvider)))),
                  ],
                ),
              ),
            ],
          ),
          if (pass.owes) ...[
            const SizedBox(height: 14),
            if (pass.parts == null)
              PayButton(
                label: l10n.payNow,
                tone: ButtonTone.second,
                start: (ref) => ref.read(classesRepositoryProvider).payPass(pass.id),
              )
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
