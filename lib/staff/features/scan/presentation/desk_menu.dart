import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/env.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/localization/l10n.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/push/push_service.dart';
import '../../../app/staff_routes.dart';
import '../../../core/desk_session.dart';
import '../../../core/desk_settings.dart';
import '../../../fake_front_desk.dart';
import '../../auth/data/desk_auth_repository.dart';
import '../../desk/data/new_member_repository.dart';
import '../../pay/data/pay_repository.dart';
import '../../shifts/data/requests_repository.dart';
import '../../today/data/today_check_ins.dart';

/// The branch this desk is at, and the menu to change it or sign out.
class DeskMenu extends ConsumerWidget {
  const DeskMenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final package = ref.watch(deskPackageProvider);
    return PopupMenuButton<String>(
      tooltip: l10n.deskMenu,
      onSelected: (choice) async {
        switch (choice) {
          case 'branch':
            await ref.read(deskSessionProvider.notifier).chooseAgain();
          case 'no-internet':
            if (ref.read(fakeBackendProvider) case final FakeFrontDesk fake) fake.noInternet = !fake.noInternet;
          case 'pause':
            if (ref.read(fakeBackendProvider) case final FakeFrontDesk fake) {
              fake.paused = !fake.paused;
              // As the next poll would find out.
              unawaited(ref.read(todayProvider.notifier).refresh());
            }
          case 'fewer-features':
            if (ref.read(fakeBackendProvider) case final FakeFrontDesk fake) {
              fake.fewerFeatures = !fake.fewerFeatures;
              ref.invalidate(deskPackageLoadProvider);
            }
          case 'numbers':
            unawaited(context.push(StaffRoutes.numbers));
          case 'classes':
            unawaited(context.push(StaffRoutes.classes));
          case 'training':
            unawaited(context.push(StaffRoutes.training));
          case 'shop':
            unawaited(context.push(StaffRoutes.shop));
          case 'leads':
            unawaited(context.push(StaffRoutes.leads));
          case 'invoices':
            unawaited(context.push(StaffRoutes.invoices));
          case 'cash':
            unawaited(context.push(StaffRoutes.cash));
          case 'my-shifts':
            unawaited(context.push(StaffRoutes.myShifts));
          case 'requests':
            unawaited(context.push(StaffRoutes.requests));
          case 'staff-in-now':
            unawaited(context.push(StaffRoutes.staffInNow));
          case 'rota':
            unawaited(context.push(StaffRoutes.rota));
          case 'staff-hours':
            unawaited(context.push(StaffRoutes.staffHours));
          case 'my-pay':
            unawaited(context.push(StaffRoutes.myPay));
          case 'staff-pay':
            unawaited(context.push(StaffRoutes.staffPay));
          case 'notifications':
            unawaited(context.push(StaffRoutes.notificationSettings));
          case 'sign-out':
            // The token is revoked on the server when it can be; the desk
            // signs out either way.
            try {
              await ref.read(deskAuthRepositoryProvider).signOut();
            } on Failure {
              // Revoked at the next sign-in instead.
            }
            unawaited(ref.read(pushServiceProvider).deleteToken());
            unawaited(ref.read(deskSessionProvider.notifier).signOut());
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(value: 'branch', child: Text(l10n.deskChangeBranch)),
        PopupMenuItem(value: 'numbers', child: Text(l10n.numbersTitle)),
        if (package.shows(DeskFeature.classes)) PopupMenuItem(value: 'classes', child: Text(l10n.classesTitle)),
        if (package.shows(DeskFeature.training)) PopupMenuItem(value: 'training', child: Text(l10n.trainingTitle)),
        if (ref.read(deskRolesProvider).maySeePayments && package.shows(DeskFeature.shop))
          PopupMenuItem(value: 'shop', child: Text(l10n.shopTitle)),
        if (ref.read(deskRolesProvider).mayWorkWithLeads && package.shows(DeskFeature.leads))
          PopupMenuItem(value: 'leads', child: Text(l10n.leadsTitle)),
        if (ref.read(deskRolesProvider).maySeePayments && package.shows(DeskFeature.invoices))
          PopupMenuItem(value: 'invoices', child: Text(l10n.invoicesTitle)),
        if (ref.read(deskRolesProvider).mayCloseCash) PopupMenuItem(value: 'cash', child: Text(l10n.cashMenu)),
        if (package.shows(DeskFeature.shifts)) ...[
          PopupMenuItem(value: 'my-shifts', child: Text(l10n.shiftsMine)),
          PopupMenuItem(
            value: 'requests',
            child: Text(ref.read(requestRightsProvider).seesSwaps ? l10n.requestsTitle : l10n.requestsTimeOff),
          ),
          PopupMenuItem(value: 'staff-in-now', child: Text(l10n.shiftsStaffIn)),
          if (ref.read(deskRolesProvider).maySeeRota) ...[
            PopupMenuItem(value: 'rota', child: Text(l10n.rotaTitle)),
            PopupMenuItem(value: 'staff-hours', child: Text(l10n.hoursTitle)),
          ],
        ],
        if (ref.read(payRightsProvider).seesOwn) PopupMenuItem(value: 'my-pay', child: Text(l10n.myPayTitle)),
        if (ref.read(payRightsProvider).seesEveryones)
          PopupMenuItem(value: 'staff-pay', child: Text(l10n.staffPayTitle)),
        // Dev builds only: try the door list without turning the Wi-Fi off.
        if (ref.read(fakeBackendProvider) case final FakeFrontDesk fake when ref.read(envProvider).usesFakeBackend)
          CheckedPopupMenuItem(value: 'no-internet', checked: fake.noInternet, child: Text(l10n.deskNoInternetDemo)),
        if (ref.read(fakeBackendProvider) case final FakeFrontDesk fake when ref.read(envProvider).usesFakeBackend)
          CheckedPopupMenuItem(value: 'pause', checked: fake.paused, child: Text(l10n.deskPauseDemo)),
        if (ref.read(fakeBackendProvider) case final FakeFrontDesk fake when ref.read(envProvider).usesFakeBackend)
          CheckedPopupMenuItem(
            value: 'fewer-features',
            checked: fake.fewerFeatures,
            child: Text(l10n.deskFewerFeaturesDemo),
          ),
        PopupMenuItem(value: 'notifications', child: Text(l10n.deskNotificationSettings)),
        PopupMenuItem(value: 'sign-out', child: Text(l10n.signOut)),
      ],
    );
  }
}

/// "Bole Branch · Demo Gym", for the top bar.
String deskPlace(DeskSession session) => switch (session) {
  DeskSignedIn(gym: final gym?, branch: final branch?) => '${branch.name} · ${gym.name}',
  _ => '',
};
