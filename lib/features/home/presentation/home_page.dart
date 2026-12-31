import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/auth/session.dart';
import '../../../core/auth/session_controller.dart';
import '../../../core/design/brand.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/volt_icons.dart';
import '../../../core/design/widgets/controls.dart';
import '../../../core/design/widgets/dial.dart';
import '../../../core/design/widgets/feedback.dart';
import '../../../core/design/widgets/surfaces.dart';
import '../../../core/errors/failure_messages.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/tenant/organization.dart';
import '../../../core/tenant/selected_organization.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/date_text.dart';
import '../../../core/time/local_date.dart';
import '../../attendance/data/visits_controller.dart';
import '../../attendance/domain/visit.dart';
import '../../classes/data/classes_repository.dart';
import '../../classes/presentation/classes_section.dart';
import '../../membership/domain/membership.dart';
import '../../membership/presentation/end_freeze.dart';
import '../../membership/presentation/plan_dial.dart';
import '../../notifications/data/inbox_controller.dart';
import '../../notifications/presentation/notification_bell.dart';
import '../../notifications/presentation/push_permission_card.dart';
import '../../payments/presentation/payments_page.dart';
import '../../progress/presentation/progress_card.dart';
import '../data/dashboard_repository.dart';
import '../domain/dashboard.dart';

/// The member's start screen, in their gym's colour: how much of the plan is
/// left, the one thing to do about it, what comes next, and this week.
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final brand = context.brand;
    final session = ref.watch(sessionControllerProvider);
    if (session is! SignedIn) return const SizedBox.shrink();
    final firstName = session.profile.user.firstName;
    final loaded = ref.watch(dashboardProvider);
    final dashboard = loaded.value;

    return AppPage(
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () =>
              Future.wait([ref.read(dashboardProvider.notifier).refresh(), ref.read(inboxProvider.notifier).refresh()]),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
            children: [
              Row(
                children: [
                  GymAvatar(brand: brand, color: AppColors.ink),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            firstName == null ? l10n.greetingNoName : l10n.greeting(firstName),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.titleLarge?.copyWith(fontSize: 19, letterSpacing: 19 * -0.02),
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(brand.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: textTheme.bodySmall),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  const NotificationBell(),
                ],
              ),
              const SizedBox(height: 14),
              if (loaded.failure != null &&
                  dashboard != null &&
                  !isGymPaused(loaded.failure!) &&
                  !isGymClosed(loaded.failure!)) ...[
                const OfflineNotice(),
                const SizedBox(height: 14),
              ],
              if (loaded.failure case final failure? when isGymClosed(failure))
                const _GymPausedCard(closed: true)
              else if (loaded.failure case final failure? when isGymPaused(failure))
                const _GymPausedCard()
              else if (dashboard == null && loaded.failure != null)
                LoadFailedCard(failure: loaded.failure!, onRetry: () => ref.read(dashboardProvider.notifier).refresh())
              else if (dashboard == null)
                const _Loading()
              else ...[
                _Plan(membership: dashboard.membership),
                const SizedBox(height: 26),
                const Divider(),
                // Its parts say when the rest is due.
                if (dashboard.nextPart case final part?) NextPartCard(part: part),
                if (dashboard.outstanding case final outstanding? when outstanding.parts == null)
                  DueCard(outstanding: outstanding, compact: true),
                if (!ref.watch(pushOfferDismissedProvider))
                  PushPermissionCard(onNotNow: ref.read(pushOfferDismissedProvider.notifier).dismiss),
                if (dashboard.membership case final membership? when membership.status == MembershipStatus.frozen)
                  _FreezeRow(membership: membership),
                if (ref.watch(gymShowsProvider(GymFeature.classes))) const _NextClassRow(),
                // Measurements and goals; nothing until they load.
                if (ref.watch(gymShowsProvider(GymFeature.progress))) const ProgressCard(),
                const SizedBox(height: 22),
                _ThisWeek(recent: dashboard.recentVisits),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The dial with the plan's name and standing over it, and the main button:
/// renew when it runs out, come back early from a freeze, or show the QR.
class _Plan extends ConsumerWidget {
  const _Plan({required this.membership});

  final Membership? membership;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final today = ref.watch(todayProvider);
    final membership = this.membership;
    final canRenew =
        membership != null && (membership.endsSoon(today) || membership.status == MembershipStatus.expired);
    final freeze = membership?.status == MembershipStatus.frozen ? membership?.currentOrNextFreeze(today) : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (membership != null)
          _DialWithNames(
            name: membership.planName,
            standing: PlanStanding.of(l10n, ref.watch(dateTextProvider), today, membership),
            dial: PlanDial(membership: membership),
          )
        else
          const Padding(
            padding: EdgeInsets.only(top: 22),
            child: Center(child: PlanDial(membership: null)),
          ),
        const SizedBox(height: 28),
        if (canRenew)
          PrimaryButton(label: l10n.renewPlan, onPressed: () => context.go(AppRoutes.payments))
        else if (membership != null && freeze != null && freeze.hasStarted(today))
          EndFreezeButton(membership: membership, freeze: freeze)
        else
          PrimaryButton(label: l10n.showQrTitle, icon: VoltIcons.qr, onPressed: () => context.go(AppRoutes.qr)),
      ],
    );
  }
}

/// The plan's name and standing in the top corners beside the dial, or on a
/// line of their own when they would run into it.
class _DialWithNames extends StatelessWidget {
  const _DialWithNames({required this.name, required this.standing, required this.dial});

  final String name;
  final PlanStanding standing;
  final Widget dial;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelLarge;
    final names = Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(child: Text(name, style: style)),
        const SizedBox(width: 12),
        Text(standing.status, style: style?.copyWith(color: standing.statusColor)),
      ],
    );
    double width(String text) => (TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    )..layout()).width;

    return LayoutBuilder(
      builder: (context, constraints) {
        // The dial is this far from the edge at the height of the names.
        final room = constraints.maxWidth / 2 - 66;
        final fits = width(name) <= room && width(standing.status) <= room;
        return fits
            ? Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 22),
                    child: Center(child: dial),
                  ),
                  Positioned(top: 14, left: 0, right: 0, child: names),
                ],
              )
            : Column(children: [const SizedBox(height: 8), names, const SizedBox(height: 16), dial]);
      },
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 22),
    child: Center(
      child: Dial(size: 236, total: Dial.most, left: 0, child: const CircularProgressIndicator(strokeWidth: 2.4)),
    ),
  );
}

/// A row of the home screen: a date or a picture on the left, and what it
/// is about beside it.
class HomeRow extends StatelessWidget {
  const HomeRow({
    super.key,
    required this.leading,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.subtitleColor,
  });

  /// "Fri" over "Jan 1".
  HomeRow.date({
    super.key,
    required String over,
    required String date,
    required this.title,
    required this.onTap,
    this.subtitle,
    this.subtitleColor,
  }) : leading = _DateColumn(over: over, date: date);

  final Widget leading;
  final String title;
  final String? subtitle;
  final Color? subtitleColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => OpenRow(
    leading: SizedBox(width: 60, child: leading),
    title: title,
    subtitle: subtitle,
    subtitleColor: subtitleColor,
    onTap: onTap,
  );
}

class _DateColumn extends StatelessWidget {
  const _DateColumn({required this.over, required this.date});

  final String over;
  final String date;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(over, style: textTheme.bodySmall),
        const SizedBox(height: 1),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(date, maxLines: 1, style: textTheme.titleMedium?.copyWith(letterSpacing: 16 * -0.02)),
        ),
      ],
    );
  }
}

/// When a frozen plan ends now, and the days it is frozen.
class _FreezeRow extends ConsumerWidget {
  const _FreezeRow({required this.membership});

  final Membership membership;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final freeze = membership.currentOrNextFreeze(ref.watch(todayProvider));
    if (freeze == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final dates = ref.watch(dateTextProvider);
    return HomeRow.date(
      over: l10n.endsWord,
      date: dates.dayMonth(membership.endsOn),
      title: l10n.frozenForDays(freeze.days),
      subtitle: l10n.fromTo(dates.dayMonth(freeze.startsOn), dates.dayMonth(freeze.endsOn)),
      onTap: () => context.go(AppRoutes.membership),
    );
  }
}

/// The member's next place in a class; nothing without one.
class _NextClassRow extends ConsumerWidget {
  const _NextClassRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final booking = comingPlaces(
      ref.watch(classBookingsProvider).value ?? const [],
      ref.watch(todayProvider),
    ).firstOrNull;
    if (booking == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    final dates = ref.watch(dateTextProvider);
    final groupClass = booking.groupClass!;
    final where = groupClass.room ?? groupClass.branchName;
    return HomeRow.date(
      key: const Key('next-class'),
      over: dates.weekday(groupClass.startsAt.date),
      date: dates.dayMonth(groupClass.startsAt.date),
      title: l10n.nextClassTitle(groupClass.name, dates.time(groupClass.startsAt.wallClock)),
      subtitle: [placeStatusLabel(l10n, booking.status), if (where.isNotEmpty) where].join(' · '),
      onTap: () => context.go(AppRoutes.classes),
    );
  }
}

/// The days the member came since Monday, and the way to every visit.
class _ThisWeek extends ConsumerWidget {
  const _ThisWeek({required this.recent});

  /// The latest few, as the dashboard has them.
  final List<Visit> recent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final today = ref.watch(todayProvider);
    final monday = today.addDays(1 - today.toDateTime().weekday);
    LocalDate dayOf(Visit visit) => LocalDate.of(visit.checkedInAt.toLocal());
    // The dashboard has only the latest few; when all of them are from this
    // week there may be more.
    final mayHaveMore = recent.length >= Dashboard.recentVisitsSent && dayOf(recent.last).compareTo(monday) >= 0;
    final all = mayHaveMore ? ref.watch(visitsProvider).visits : const <Visit>[];
    final visits = [
      for (final visit in all.isEmpty ? recent : all)
        if (visit.result == VisitResult.allowed && dayOf(visit).compareTo(monday) >= 0) visit,
    ];
    final days = visits.map(dayOf).toSet();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(l10n.visitsThisWeek(visits.length), style: textTheme.titleSmall)),
            TextButton(
              onPressed: () => context.go(AppRoutes.visits),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.textSecondary,
                padding: const EdgeInsetsDirectional.only(start: 12),
              ),
              child: Text(l10n.seeAll),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: _WeekDay(
                  label: dates.weekday(monday.addDays(i)),
                  came: days.contains(monday.addDays(i)),
                  isToday: monday.addDays(i) == today,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _WeekDay extends StatelessWidget {
  const _WeekDay({required this.label, required this.came, required this.isToday});

  final String label;
  final bool came;
  final bool isToday;

  @override
  Widget build(BuildContext context) => Semantics(
    checked: came,
    child: Column(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(color: came ? AppColors.ink : AppColors.press, shape: BoxShape.circle),
          child: came ? const Icon(VoltIcons.check, size: 16, color: Colors.white) : null,
        ),
        const SizedBox(height: 5),
        Text(
          label,
          maxLines: 1,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: isToday ? AppColors.ink : AppColors.textSecondary,
            fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ],
    ),
  );
}

/// The platform paused the gym: nothing here works until it is back, so the
/// member is told to ask at the gym.
class _GymPausedCard extends StatelessWidget {
  const _GymPausedCard({this.closed = false});

  /// Left the platform for good, rather than paused for a while.
  final bool closed;

  @override
  Widget build(BuildContext context) => NoticeBlock(
    key: Key(closed ? 'gym-closed' : 'gym-paused'),
    icon: closed ? VoltIcons.door : VoltIcons.pause,
    title: closed ? context.l10n.gymClosedMember : context.l10n.gymPausedMember,
  );
}
