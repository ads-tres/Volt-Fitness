import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/volt_icons.dart';
import '../../../core/design/widgets/controls.dart';
import '../../../core/design/widgets/day_strip.dart';
import '../../../core/design/widgets/dial.dart';
import '../../../core/design/widgets/end_row.dart';
import '../../../core/design/widgets/feedback.dart';
import '../../../core/design/widgets/surfaces.dart';
import '../../../core/errors/failure.dart';
import '../../../core/errors/failure_messages.dart';
import '../../../core/fees/cancel_terms.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/money/money.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/date_text.dart';
import '../../../core/time/local_date.dart';
import '../../../l10n/app_localizations.dart';
import '../../home/data/dashboard_repository.dart';
import '../../payments/data/billing_repository.dart';
import '../data/classes_repository.dart';
import '../domain/classes.dart';
import 'classes_section.dart';

/// The gym's classes for the next two weeks, a day at a time: places left as
/// a dial, the member's own place, and the way to book one, join the waiting
/// list or give a place up.
class TimetablePage extends ConsumerStatefulWidget {
  const TimetablePage({super.key});

  @override
  ConsumerState<TimetablePage> createState() => _TimetablePageState();
}

class _TimetablePageState extends ConsumerState<TimetablePage> {
  LocalDate? _day;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final timetable = ref.watch(timetableProvider);

    return AppPage(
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
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
            children: [
              ScreenHeader(
                // Opened from a notification there may be nothing to go back to.
                onBack: () => context.canPop() ? context.pop() : context.go(AppRoutes.membership),
                title: l10n.classesTitle,
              ),
              const SizedBox(height: 14),
              ...switch (timetable) {
                AsyncData(:final value) when value.isEmpty => [EmptyNote(l10n.classesNone)],
                AsyncData(:final value) => _days(value),
                AsyncError(:final error) => [
                  LoadFailedCard(
                    failure: error is Failure ? error : const UnexpectedFailure(),
                    onRetry: () => ref.invalidate(timetableProvider),
                  ),
                ],
                _ => [const LoadingNote()],
              },
            ],
          ),
        ),
      ),
    );
  }

  /// The days there are classes on, from today, with the first one with
  /// classes chosen, and that day's classes.
  List<Widget> _days(List<GroupClass> classes) {
    final sorted = [...classes]..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    final today = ref.watch(todayProvider);
    final first = sorted.first.startsAt.date.compareTo(today) < 0 ? sorted.first.startsAt.date : today;
    final count = max(7, first.daysUntil(sorted.last.startsAt.date) + 1);
    final day = _day ?? sorted.first.startsAt.date;
    final onDay = [
      for (final groupClass in sorted)
        if (groupClass.startsAt.date == day) groupClass,
    ];
    return [
      DayStrip(
        days: [for (var i = 0; i < count; i++) first.addDays(i)],
        selected: day,
        isQuiet: (day) => !sorted.any((groupClass) => groupClass.startsAt.date == day),
        onSelected: (day) => setState(() => _day = day),
      ),
      const SizedBox(height: 8),
      if (onDay.isEmpty) EmptyNote(context.l10n.classesNoneOnDay),
      for (final groupClass in onDay) ClassCard(key: Key('class-${groupClass.id}'), groupClass: groupClass),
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

  /// Runs [action] and says what it answers, or why it failed. A fee to
  /// agree to first is left to the caller.
  Future<Failure?> _run(Future<String> Function(AppLocalizations l10n) action) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final message = await action(l10n);
      _refresh();
      messenger.showSnackBar(SnackBar(content: Text(message)));
      return null;
    } on Failure catch (failure) {
      if (asksForFee(failure)) return failure;
      // What the rules refuse comes in the API's own words, such as "This
      // member has another class then." or "Call the gym."
      final message = switch (failure) {
        ValidationFailure(:final fieldErrors) when fieldErrors.isNotEmpty => fieldErrors.values.first.first,
        ValidationFailure(message: final message?) => message,
        _ => failureMessage(l10n, failure),
      };
      messenger.showSnackBar(SnackBar(content: Text(message)));
      if (failure is ValidationFailure) _refresh();
      return failure;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _book() => _run((l10n) async {
    final booking = await ref.read(classesRepositoryProvider).book(widget.groupClass.id);
    return booking.status == ClassBookingStatus.waiting ? l10n.classWaiting : l10n.classBooked;
  });

  /// Gives the place up, for [fee] when it is too late to be free. When it
  /// got too late, or the fee changed, while the member looked, they are
  /// asked again with what it costs now.
  Future<void> _cancel(MyPlace place, Money? fee) async {
    final l10n = context.l10n;
    final waiting = place.status == ClassBookingStatus.waiting;
    final confirmed = await askToCancelBooked(
      context,
      title: waiting ? l10n.classLeaveTitle : l10n.classGiveUpTitle,
      what: '${widget.groupClass.name}\n${classWhen(l10n, ref.read(dateTextProvider), widget.groupClass)}',
      confirmLabel: waiting ? l10n.classLeaveWaitlist : l10n.classGiveUp,
      fee: fee,
    );
    if (!confirmed || !mounted) return;
    final failure = await _run((l10n) async {
      await ref.read(classesRepositoryProvider).cancel(place.bookingId, fee: fee);
      if (fee == null) return waiting ? l10n.classLeftWaitlist : l10n.classGivenUp;
      // The fee is an invoice, in Payments.
      ref.invalidate(memberInvoicesProvider);
      return l10n.cancelledForFee(fee.format(ref.read(dateTextProvider).languageCode));
    });
    if (!asksForFee(failure) || !mounted) return;
    final now = await _loadBooking(place);
    if (!mounted) return;
    if (now?.cancelFeeNow case final fee?) return _cancel(place, fee);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(refusalMessage(l10n, failure!))));
  }

  /// The place as it is by now, or null when it can't be loaded.
  Future<ClassBooking?> _loadBooking(MyPlace place) async {
    setState(() => _busy = true);
    _refresh();
    try {
      final bookings = await ref.read(classBookingsProvider.future);
      return bookings.where((booking) => booking.id == place.bookingId).firstOrNull;
    } on Failure {
      return null;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Until when it can be given up free, and what it costs later; null when
  /// there is nothing to say.
  String? _terms(AppLocalizations l10n, DateText dates, ClassBooking? booking) {
    final groupClass = widget.groupClass;
    final now = ref.read(serverClockProvider).now();
    if (groupClass.hasStarted(now)) return null;
    if (groupClass.myPlace?.status == ClassBookingStatus.booked) {
      if (booking == null) return null;
      final terms = CancelTerms(l10n, dates, booking.fees);
      if (!booking.canCancel) return terms.tooLate(booking.cancelFeeNow);
      return switch (groupClass.cancelUntil) {
        final until? => terms.freeUntil(until),
        null => null,
      };
    }
    final waits = groupClass.myPlace != null;
    if (groupClass.cancelUntil == null || !(waits || groupClass.canBook)) return null;
    final terms = CancelTerms(l10n, dates, groupClass.fees);
    if (groupClass.isFreeToCancel(now)) return terms.freeUntil(groupClass.cancelUntil!);
    // A place that comes from the waiting list this late costs nothing.
    return waits || groupClass.isFull ? null : terms.onceBooked();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final groupClass = widget.groupClass;
    final place = groupClass.myPlace;
    // The timetable doesn't say whether a place can still be given up, or
    // for how much; the member's bookings do.
    final booking = place == null
        ? null
        : ref.watch(classBookingsProvider).value?.where((booking) => booking.id == place.bookingId).firstOrNull;
    final canCancel = booking != null && (booking.canCancel || booking.cancelFeeNow != null);
    final terms = switch (_terms(l10n, dates, booking)) {
      final text? => Text(text, key: const Key('cancel-terms'), style: textTheme.bodySmall),
      null => null,
    };
    final booked = place?.status == ClassBookingStatus.booked;
    final about = [
      ?groupClass.trainer,
      ?groupClass.room,
      if (groupClass.branchName.isNotEmpty) groupClass.branchName,
    ].join(' · ');

    return LineRow(
      padding: const EdgeInsets.symmetric(vertical: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Row(
            children: [
              Dial(
                size: 58,
                total: groupClass.capacity,
                left: groupClass.placesLeft,
                child: ExcludeSemantics(
                  child: DialNumber(
                    '${groupClass.placesLeft}',
                    size: 18,
                    color: groupClass.isFull ? AppColors.textSecondary : null,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    EndRow(
                      start: Text(groupClass.name, style: textTheme.titleMedium),
                      end: Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: StatusText(
                          switch (groupClass) {
                            GroupClass(isFull: false, :final placesLeft) => l10n.classPlacesLeft(placesLeft),
                            GroupClass(waiting: 0) => l10n.classFull,
                            GroupClass(:final waiting) => l10n.fromTogether(
                              l10n.classFull,
                              l10n.classWaitingCount(waiting),
                            ),
                          },
                          color: groupClass.isFull ? AppColors.attention : AppColors.textSecondary,
                          textAlign: TextAlign.end,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${dates.time(groupClass.startsAt.wallClock)} · ${l10n.trainingMinutes(groupClass.minutes)}',
                      style: textTheme.bodyMedium,
                    ),
                    if (about.isNotEmpty) ...[const SizedBox(height: 2), Text(about, style: textTheme.bodySmall)],
                  ],
                ),
              ),
            ],
          ),
          if (groupClass.description case final description?)
            Text(description, maxLines: 2, overflow: TextOverflow.ellipsis, style: textTheme.bodySmall),
          if (place != null) ...[
            _MyPlaceBar(
              label: placeStatusLabel(l10n, place.status),
              booked: booked,
              action: !canCancel
                  ? null
                  : _busy
                  ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : TextButton(
                      onPressed: () => unawaited(_cancel(place, booking.cancelFeeNow)),
                      style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 8)),
                      child: Text(booked ? l10n.classGiveUpShort : l10n.classLeaveShort),
                    ),
            ),
            if (place.bookedWith.passName case final pass?) Text(l10n.classUsesPass(pass), style: textTheme.bodySmall),
            ?terms,
          ] else if (groupClass.canBook) ...[
            PrimaryButton(
              label: groupClass.isFull ? l10n.classJoinWaitlist : l10n.classBook,
              tone: groupClass.isFull ? ButtonTone.quiet : ButtonTone.second,
              compact: true,
              isLoading: _busy,
              onPressed: _busy ? null : () => unawaited(_book()),
            ),
            if (groupClass.booksWith?.passName case final pass?)
              Text(l10n.classUsesPass(pass), style: textTheme.bodySmall),
            ?terms,
          ] else if (groupClass.whyNot case final reason?) ...[
            Text(reason, style: textTheme.bodySmall),
            // A class the plan doesn't include can still be booked with a pass.
            if (ref.watch(classPassShopProvider).value case ClassPassShop(canBuy: true, :final types)
                when types.isNotEmpty)
              PrimaryButton(
                label: l10n.classPassBuy,
                tone: ButtonTone.quiet,
                compact: true,
                onPressed: () => context.go(AppRoutes.buyClassPass),
              ),
          ],
        ],
      ),
    );
  }
}

/// "You're booked" on soft green, or on grey while waiting, with the way to
/// give it up at the end.
class _MyPlaceBar extends StatelessWidget {
  const _MyPlaceBar({required this.label, required this.booked, required this.action});

  final String label;
  final bool booked;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final color = booked ? AppColors.onSuccessTint : AppColors.ink;
    return Container(
      constraints: const BoxConstraints(minHeight: 46),
      padding: const EdgeInsetsDirectional.only(start: 16, end: 10),
      decoration: BoxDecoration(
        color: booked ? AppColors.successTint : AppColors.press,
        borderRadius: BorderRadius.circular(23),
      ),
      child: Row(
        children: [
          Icon(booked ? VoltIcons.check : VoltIcons.waiting, size: 17, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(label, style: Theme.of(context).textTheme.titleSmall?.copyWith(color: color)),
            ),
          ),
          if (action case final action?) ...[const SizedBox(width: 8), action],
        ],
      ),
    );
  }
}
