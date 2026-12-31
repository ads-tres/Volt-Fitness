import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/volt_icons.dart';
import '../../../core/design/widgets/controls.dart';
import '../../../core/design/widgets/end_row.dart';
import '../../../core/design/widgets/feedback.dart';
import '../../../core/design/widgets/surfaces.dart';
import '../../../core/localization/l10n.dart';
import '../../../core/localization/locale_controller.dart';
import '../../../core/tenant/organization.dart';
import '../../../core/tenant/selected_organization.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/date_text.dart';
import '../../../l10n/app_localizations.dart';
import '../../home/data/dashboard_repository.dart';
import '../../classes/data/classes_repository.dart';
import '../../classes/presentation/classes_section.dart';
import '../../training/data/training_repository.dart';
import '../../training/presentation/training_widgets.dart';
import '../data/memberships_repository.dart';
import '../domain/membership.dart';
import 'end_freeze.dart';
import 'freeze_sheet.dart';
import 'plan_dial.dart';

/// The member's plan at the selected gym: status, dates, what is left and
/// where it works. Read from the same dashboard call as the home screen.
class MembershipPage extends ConsumerWidget {
  const MembershipPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final loaded = ref.watch(dashboardProvider);
    final dashboard = loaded.value;
    final controller = ref.read(dashboardProvider.notifier);

    return AppPage(
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () async {
            ref
              ..invalidate(membershipsProvider)
              ..invalidate(trainingsProvider)
              ..invalidate(trainingShopProvider)
              ..invalidate(timetableProvider)
              ..invalidate(classBookingsProvider)
              ..invalidate(classPassesProvider)
              ..invalidate(classPassShopProvider);
            await controller.refresh();
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
            children: [
              ScreenHeader(title: l10n.planTitle),
              const SizedBox(height: 24),
              if (loaded.failure != null && dashboard != null) ...[const OfflineNotice(), const SizedBox(height: 16)],
              if (dashboard == null && loaded.failure != null)
                LoadFailedCard(failure: loaded.failure!, onRetry: controller.refresh)
              else if (dashboard == null)
                const LoadingNote()
              else if (dashboard.membership case final membership?)
                _MembershipDetails(membership: membership)
              else
                PhotoMessageCard(
                  photo: 'assets/photos/onboarding_train.jpg',
                  title: l10n.noPlanTitle,
                  body: l10n.noPlanBody,
                ),
              // Training is bought apart from a plan, so it shows either way.
              if (dashboard != null && ref.watch(gymShowsProvider(GymFeature.training))) const TrainingSection(),
              // So are classes: a class pass is enough to book one.
              if (dashboard != null && ref.watch(gymShowsProvider(GymFeature.classes))) const ClassesSection(),
            ],
          ),
        ),
      ),
    );
  }
}

class _MembershipDetails extends ConsumerWidget {
  const _MembershipDetails({required this.membership});

  final Membership membership;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final dates = ref.watch(dateTextProvider);
    final today = ref.watch(todayProvider);
    final canRenew = membership.endsSoon(today) || membership.status == MembershipStatus.expired;
    final started = membership.startsOn.compareTo(today) <= 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _PlanHeader(membership: membership),
        const SizedBox(height: 22),
        if (membership.currentOrNextFreeze(today) case final freeze?) ...[
          _FreezeNote(membership: membership, freeze: freeze),
          const SizedBox(height: 14),
        ] else if (membership.status == MembershipStatus.frozen && membership.frozenUntil != null) ...[
          NoticeBlock(
            icon: VoltIcons.freeze,
            title: l10n.frozenNotice(dates.date(membership.frozenUntil!)),
            quiet: true,
          ),
          const SizedBox(height: 14),
        ],
        if (membership.graceEndsOn case final grace? when membership.status == MembershipStatus.expired) ...[
          NoticeBlock(icon: VoltIcons.clock, title: l10n.graceNotice(dates.date(grace))),
          const SizedBox(height: 14),
        ],
        DetailRow(label: started ? l10n.planStarted : l10n.planStarts, value: dates.date(membership.startsOn)),
        if (membership.allowedBranches.isNotEmpty)
          DetailRow(
            label: l10n.planBranches,
            value: membership.allowedBranches.map((branch) => branch.name).join(', '),
          ),
        if (membership.visitsRemaining case final visits?)
          DetailRow(
            label: l10n.planVisits,
            value: [
              l10n.visitsLeft(visits),
              if (membership.visitsHeld > 0) l10n.visitsHeld(membership.visitsHeld),
            ].join('\n'),
          ),
        if (membership.freezeDaysAllowed > 0)
          DetailRow(
            label: l10n.freezeDays,
            value: l10n.freezeDaysLeftOf(membership.freezeDaysLeft, membership.freezeDaysAllowed),
            action: membership.canFreeze
                ? Semantics(
                    label: l10n.freezeMembership,
                    excludeSemantics: true,
                    button: true,
                    child: PrimaryButton(
                      key: const Key('freeze-membership'),
                      label: l10n.freezeShort,
                      tone: ButtonTone.quiet,
                      compact: true,
                      onPressed: () => showFreezeSheet(context, membership),
                    ),
                  )
                : null,
          ),
        const Divider(),
        if (canRenew) ...[
          const SizedBox(height: 18),
          PrimaryButton(label: l10n.renewPlan, onPressed: () => context.go(AppRoutes.payments)),
          const SizedBox(height: 4),
        ],
        _OtherPlans(currentId: membership.id),
      ],
    );
  }
}

/// The days left as a dial, with the plan's name, status and last day.
class _PlanHeader extends ConsumerWidget {
  const _PlanHeader({required this.membership});

  final Membership membership;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final standing = PlanStanding.of(l10n, dates, ref.watch(todayProvider), membership);
    final icon = switch (membership.status) {
      MembershipStatus.active when standing.statusColor == AppColors.success => VoltIcons.check,
      MembershipStatus.active || MembershipStatus.pending => VoltIcons.clock,
      MembershipStatus.frozen => VoltIcons.freeze,
      MembershipStatus.expired || MembershipStatus.cancelled => VoltIcons.close,
      MembershipStatus.unknown => null,
    };
    final grey = textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary);
    return Row(
      children: [
        PlanDial(membership: membership, small: true),
        const SizedBox(width: 22),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(header: true, child: Text(membership.planName, style: textTheme.headlineSmall)),
              const SizedBox(height: 6),
              Row(
                children: [
                  if (icon != null) ...[Icon(icon, size: 16, color: standing.statusColor), const SizedBox(width: 5)],
                  Flexible(
                    child: Text(standing.status, style: textTheme.labelLarge?.copyWith(color: standing.statusColor)),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                membership.status == MembershipStatus.expired
                    ? l10n.gaugeEnded(dates.date(membership.endsOn))
                    : l10n.gaugeEnds(dates.date(membership.endsOn)),
                style: grey,
              ),
              if (membership.changedFromPlan case final plan?) Text(l10n.planChangedFrom(plan), style: grey),
            ],
          ),
        ),
      ],
    );
  }
}

/// A freeze covering today or coming, with a way to end it.
class _FreezeNote extends ConsumerWidget {
  const _FreezeNote({required this.membership, required this.freeze});

  final Membership membership;
  final MembershipFreeze freeze;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final dates = ref.watch(dateTextProvider);
    final from = dates.date(freeze.startsOn);
    final to = dates.date(freeze.endsOn);
    return NoticeBlock(
      icon: VoltIcons.freeze,
      quiet: true,
      title: freeze.hasStarted(ref.watch(todayProvider)) ? l10n.freezeCurrent(from, to) : l10n.freezeComing(from, to),
      body: '${l10n.freezeLength(freeze.days)} · ${freeze.inApp ? l10n.freezeByYou : l10n.freezeByGym}',
      below: Align(
        alignment: AlignmentDirectional.centerStart,
        child: EndFreezeButton(membership: membership, freeze: freeze, compact: true),
      ),
    );
  }
}

/// The member's other memberships at this gym, coming and past, newest
/// first: plan, dates, status and what was paid. Nothing when there are none.
class _OtherPlans extends ConsumerWidget {
  const _OtherPlans({required this.currentId});

  final String currentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final dates = ref.watch(dateTextProvider);
    final languageCode = ref.watch(languageCodeProvider);
    final others = [
      for (final membership in ref.watch(membershipsProvider).value ?? const <Membership>[])
        if (membership.id != currentId) membership,
    ];
    if (others.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 28),
        SectionHeader(l10n.yourOtherPlans),
        for (final (index, membership) in others.indexed)
          LineRow(
            lineAbove: index == 0,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EndRow(
                  start: Text(membership.planName, style: textTheme.titleSmall),
                  end: StatusText(
                    // Changed partway through, it neither ran out nor was
                    // cancelled.
                    switch (membership.changedToPlan) {
                      final plan? => l10n.planChangedTo(plan),
                      null => membershipStatusLabel(l10n, membership.status),
                    },
                    textAlign: TextAlign.end,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.planDates(dates.date(membership.startsOn), dates.date(membership.endsOn)),
                  style: textTheme.bodySmall,
                ),
                if ((membership.amountPaid, membership.charged) case (final paid?, final charged?))
                  Text(
                    l10n.planPaidOf(paid.format(languageCode), charged.format(languageCode)),
                    style: textTheme.bodySmall,
                  ),
                if (membership.unusedValue case final unused? when unused.amountMinor > 0)
                  Text(l10n.planUnusedOff(unused.format(languageCode)), style: textTheme.bodySmall),
                if (membership.leftToRefund case final left? when left.amountMinor > 0) ...[
                  const SizedBox(height: 2),
                  Text(l10n.planGiveBack(left.format(languageCode)), style: textTheme.labelLarge),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

String membershipStatusLabel(AppLocalizations l10n, MembershipStatus status) => switch (status) {
  MembershipStatus.active => l10n.statusActive,
  MembershipStatus.frozen => l10n.statusFrozen,
  MembershipStatus.expired => l10n.statusExpired,
  MembershipStatus.pending => l10n.statusPending,
  MembershipStatus.cancelled => l10n.statusCancelled,
  MembershipStatus.unknown => l10n.statusUnknown,
};
