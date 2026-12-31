import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/env.dart';
import '../../../../core/design/volt_icons.dart';
import '../../../../core/design/widgets/controls.dart';
import '../../../../core/design/widgets/surfaces.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/localization/language.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/push/push_service.dart';
import '../../../../core/time/date_text.dart';
import '../../../app/staff_routes.dart';
import '../../../core/desk_session.dart';
import '../../../core/desk_settings.dart';
import '../../../fake_front_desk.dart';
import '../../auth/data/desk_auth_repository.dart';
import '../../desk/data/new_member_repository.dart';
import '../../pay/data/pay_repository.dart';
import '../../scan/presentation/desk_app_bar.dart';
import '../../shifts/data/requests_repository.dart';
import '../../shifts/data/shifts_repository.dart';
import '../../shifts/presentation/clock_sheet.dart';
import '../../shifts/presentation/shift_text.dart';
import '../../today/data/today_check_ins.dart';

/// Everything else the desk does: who is signed in, the work of the day as
/// round buttons, then the staff's own pages and the settings. Each shows
/// only to those who may use it, where the gym has it.
class MenuPage extends ConsumerWidget {
  const MenuPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final package = ref.watch(deskPackageProvider);
    final roles = ref.watch(deskRolesProvider);
    final pay = ref.watch(payRightsProvider);
    final session = ref.watch(deskSessionProvider);
    void open(String route) => unawaited(context.push(route));

    final work = [
      if (package.shows(DeskFeature.classes)) (VoltIcons.people, l10n.classesTitle, StaffRoutes.classes),
      if (package.shows(DeskFeature.training)) (VoltIcons.dumbbell, l10n.trainingTitle, StaffRoutes.training),
      if (roles.maySeePayments && package.shows(DeskFeature.shop)) (VoltIcons.bag, l10n.shopTitle, StaffRoutes.shop),
      if (roles.maySeePayments && package.shows(DeskFeature.invoices))
        (VoltIcons.receipt, l10n.invoicesTitle, StaffRoutes.invoices),
      if (roles.mayCloseCash) (VoltIcons.cash, l10n.cashMenu, StaffRoutes.cash),
      if (roles.mayWorkWithLeads && package.shows(DeskFeature.leads))
        (VoltIcons.lead, l10n.leadsTitle, StaffRoutes.leads),
    ];
    final shifts = package.shows(DeskFeature.shifts);
    final pages = [
      (VoltIcons.bars, l10n.numbersTitle, StaffRoutes.numbers),
      if (shifts) ...[
        (VoltIcons.calendar, l10n.shiftsMine, StaffRoutes.myShifts),
        (
          VoltIcons.swap,
          ref.watch(requestRightsProvider).seesSwaps ? l10n.requestsTitle : l10n.requestsTimeOff,
          StaffRoutes.requests,
        ),
        (VoltIcons.clock, l10n.shiftsStaffIn, StaffRoutes.staffInNow),
        if (roles.maySeeRota) ...[
          (VoltIcons.badge, l10n.rotaTitle, StaffRoutes.rota),
          (VoltIcons.waiting, l10n.hoursTitle, StaffRoutes.staffHours),
        ],
      ],
      if (pay.seesOwn) (VoltIcons.wallet, l10n.myPayTitle, StaffRoutes.myPay),
      if (pay.seesEveryones) (VoltIcons.cash, l10n.staffPayTitle, StaffRoutes.staffPay),
    ];

    return Scaffold(
      appBar: const DeskAppBar(),
      body: ListView(
        key: const Key('menu'),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        children: [
          if (session case DeskSignedIn(:final name, :final gym)) _WhoRow(name: name, role: gym?.role ?? ''),
          if (work.isNotEmpty) ...[
            const SizedBox(height: 10),
            _Grid(
              children: [
                for (final (icon, label, route) in work)
                  CircleAction(icon: icon, label: label, onTap: () => open(route)),
              ],
            ),
            const SizedBox(height: 6),
          ],
          for (final (index, (icon, label, route)) in pages.indexed)
            SettingRow(icon: icon, label: label, lineAbove: index == 0 && work.isNotEmpty, onTap: () => open(route)),
          SettingRow(
            icon: VoltIcons.pin,
            label: l10n.deskChangeBranch,
            value: session is DeskSignedIn ? session.branch?.name : null,
            onTap: () => unawaited(ref.read(deskSessionProvider.notifier).chooseAgain()),
          ),
          SettingRow(
            icon: VoltIcons.bell,
            label: l10n.deskNotificationSettings,
            onTap: () => open(StaffRoutes.notificationSettings),
          ),
          SettingRow(
            key: const Key('language'),
            icon: VoltIcons.globe,
            label: l10n.language,
            value: languageName(context, ref),
            onTap: () => showLanguageSheet(context),
          ),
          SettingRow(icon: VoltIcons.door, label: l10n.signOut, line: false, onTap: () => unawaited(_signOut(ref))),
          if (ref.watch(envProvider).usesFakeBackend) const _Demo(),
        ],
      ),
    );
  }

  Future<void> _signOut(WidgetRef ref) async {
    // Read first: signing out closes this page.
    final session = ref.read(deskSessionProvider.notifier);
    final push = ref.read(pushServiceProvider);
    // The token is revoked on the server when it can be; the desk signs out
    // either way.
    try {
      await ref.read(deskAuthRepositoryProvider).signOut();
    } on Failure {
      // Revoked at the next sign-in instead.
    }
    unawaited(push.deleteToken());
    unawaited(session.signOut());
  }
}

/// Whose phone it is now, since when they are in, and the way to clock in or
/// out.
class _WhoRow extends ConsumerWidget {
  const _WhoRow({required this.name, required this.role});

  final String name;
  final String role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final textTheme = Theme.of(context).textTheme;
    final clock = ref.watch(clockStatusProvider).value;
    return LineRow(
      padding: const EdgeInsets.only(top: 6, bottom: 16),
      child: Row(
        children: [
          Initials(name: name, size: 46),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: textTheme.titleMedium),
                Text(switch (clock?.clockedIn) {
                  final time? => l10n.clockSince(ref.watch(dateTextProvider).time(time.inAt)),
                  null => staffRoleName(l10n, role),
                }, style: textTheme.bodySmall),
              ],
            ),
          ),
          if (clock != null && clock.canClock) ...[
            const SizedBox(width: 12),
            PrimaryButton(
              key: const Key('menu-clock'),
              label: clock.isIn ? l10n.clockOut : l10n.clockIn,
              tone: ButtonTone.second,
              compact: true,
              onPressed: () => askToClock(context),
            ),
          ],
        ],
      ),
    );
  }
}

/// Three to a row, as tall as their names need.
class _Grid extends StatelessWidget {
  const _Grid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var row = 0; row < children.length; row += 3)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 10,
            children: [
              for (var at = row; at < row + 3; at++)
                Expanded(child: at < children.length ? children[at] : const SizedBox.shrink()),
            ],
          ),
        ),
    ],
  );
}

/// Dev builds only: tries the desk without internet, at a paused gym and at
/// one with a smaller package.
class _Demo extends ConsumerStatefulWidget {
  const _Demo();

  @override
  ConsumerState<_Demo> createState() => _DemoState();
}

class _DemoState extends ConsumerState<_Demo> {
  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final fake = ref.watch(fakeBackendProvider);
    if (fake is! FakeFrontDesk) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        children: [
          TileLine(
            child: SwitchListTile(
              title: Text(l10n.deskNoInternetDemo),
              value: fake.noInternet,
              onChanged: (value) => setState(() => fake.noInternet = value),
            ),
          ),
          TileLine(
            child: SwitchListTile(
              title: Text(l10n.deskPauseDemo),
              value: fake.paused,
              onChanged: (value) {
                setState(() => fake.paused = value);
                // As the next poll would find out.
                unawaited(ref.read(todayProvider.notifier).refresh());
              },
            ),
          ),
          TileLine(
            child: SwitchListTile(
              title: Text(l10n.deskFewerFeaturesDemo),
              value: fake.fewerFeatures,
              onChanged: (value) {
                setState(() => fake.fewerFeatures = value);
                ref.invalidate(deskPackageLoadProvider);
              },
            ),
          ),
        ],
      ),
    );
  }
}
