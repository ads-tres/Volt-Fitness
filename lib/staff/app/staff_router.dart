import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/time/local_date.dart';
import '../core/desk_session.dart';
import '../features/auth/presentation/desk_sign_in_page.dart';
import '../features/gym/presentation/choose_branch_page.dart';
import '../features/gym/presentation/choose_gym_page.dart';
import '../features/messages/presentation/desk_notification_settings_page.dart';
import '../features/messages/presentation/inbox_page.dart';
import '../features/cash/presentation/cash_page.dart';
import '../features/cash/presentation/cash_spent_page.dart';
import '../features/cash/presentation/handover_page.dart';
import '../features/cash/presentation/handovers_page.dart';
import '../features/classes/presentation/class_page.dart';
import '../features/classes/presentation/classes_page.dart';
import '../features/invoices/presentation/invoices_page.dart';
import '../features/leads/presentation/lead_page.dart';
import '../features/leads/presentation/leads_page.dart';
import '../features/member/presentation/member_page.dart';
import '../features/numbers/presentation/insights_page.dart';
import '../features/numbers/presentation/numbers_page.dart';
import '../features/desk/presentation/desk_page.dart';
import '../features/progress/presentation/member_progress_page.dart';
import '../features/scan/presentation/scan_page.dart';
import '../features/shifts/domain/rota.dart';
import '../features/shifts/presentation/leave_page.dart';
import '../features/shifts/presentation/my_shifts_page.dart';
import '../features/shifts/presentation/person_week_page.dart';
import '../features/shifts/presentation/requests_page.dart';
import '../features/shifts/presentation/rota_page.dart';
import '../features/shifts/presentation/staff_hours_page.dart';
import '../features/shifts/presentation/staff_in_now_page.dart';
import '../features/shifts/presentation/staff_times_page.dart';
import '../features/shifts/presentation/time_off_request_page.dart';
import '../features/shop/presentation/sale_page.dart';
import '../features/shop/presentation/shop_page.dart';
import '../features/today/presentation/today_page.dart';
import '../features/training/presentation/member_training_page.dart';
import '../features/training/presentation/trainer_hours_page.dart';
import '../features/training/presentation/training_page.dart';
import 'desk_shell.dart';
import 'staff_routes.dart';

export 'staff_routes.dart';

/// Where the desk belongs, given its session: signed in, then a gym, then a
/// branch, then the scanner. The API authorizes every request on its own.
String? deskRedirect(DeskSession session, String location) {
  final target = switch (session) {
    DeskSignedOut() => StaffRoutes.signIn,
    DeskSignedIn(gym: null) => StaffRoutes.chooseGym,
    DeskSignedIn(branch: null) => StaffRoutes.chooseBranch,
    DeskSignedIn() => null,
  };
  if (target != null) return location == target ? null : target;
  const setUp = [StaffRoutes.signIn, StaffRoutes.chooseGym, StaffRoutes.chooseBranch];
  return setUp.contains(location) ? StaffRoutes.scan : null;
}

final staffRouterProvider = Provider<GoRouter>((ref) {
  final gate = ValueNotifier(ref.read(deskSessionProvider));
  ref.listen(deskSessionProvider, (_, next) => gate.value = next);

  final router = GoRouter(
    initialLocation: StaffRoutes.scan,
    refreshListenable: gate,
    redirect: (context, state) => deskRedirect(gate.value, state.matchedLocation),
    routes: [
      GoRoute(path: '/', redirect: (context, state) => StaffRoutes.scan),
      GoRoute(path: StaffRoutes.signIn, builder: (context, state) => const DeskSignInPage()),
      GoRoute(path: StaffRoutes.chooseGym, builder: (context, state) => const ChooseGymPage()),
      GoRoute(path: StaffRoutes.chooseBranch, builder: (context, state) => const ChooseBranchPage()),
      GoRoute(path: StaffRoutes.inbox, builder: (context, state) => const InboxPage()),
      GoRoute(path: StaffRoutes.numbers, builder: (context, state) => const NumbersPage()),
      GoRoute(path: StaffRoutes.insights, builder: (context, state) => const InsightsPage()),
      GoRoute(path: StaffRoutes.cash, builder: (context, state) => const CashPage()),
      GoRoute(path: StaffRoutes.cashSpent, builder: (context, state) => const CashSpentPage()),
      GoRoute(path: StaffRoutes.cashHandovers, builder: (context, state) => const HandoversPage()),
      GoRoute(
        path: '/cash/handovers/:id',
        builder: (context, state) => HandoverPage(handoverId: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(path: StaffRoutes.invoices, builder: (context, state) => const InvoicesPage()),
      GoRoute(path: StaffRoutes.classes, builder: (context, state) => const ClassesPage()),
      GoRoute(
        path: '/classes/:id',
        builder: (context, state) => ClassPage(classId: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(path: StaffRoutes.training, builder: (context, state) => const TrainingPage()),
      GoRoute(
        path: StaffRoutes.trainerHours,
        builder: (context, state) =>
            TrainerHoursPage(trainerId: int.tryParse(state.uri.queryParameters['trainer'] ?? '')),
      ),
      GoRoute(
        path: '/training/:id',
        builder: (context, state) => MemberTrainingPage(trainingId: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(path: StaffRoutes.shop, builder: (context, state) => const ShopPage()),
      GoRoute(
        path: '/shop/sales/:id',
        builder: (context, state) => SalePage(saleId: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(
        path: StaffRoutes.myShifts,
        builder: (context, state) => MyShiftsPage(
          from: switch (state.uri.queryParameters['from']) {
            final day? => LocalDate.parse(day),
            null => null,
          },
        ),
      ),
      GoRoute(path: StaffRoutes.staffInNow, builder: (context, state) => const StaffInNowPage()),
      GoRoute(
        path: StaffRoutes.requests,
        builder: (context, state) => RequestsPage(
          showsSwaps: state.uri.queryParameters.containsKey('swap'),
          swapId: int.tryParse(state.uri.queryParameters['swap'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/requests/time-off/:id',
        builder: (context, state) => TimeOffRequestPage(requestId: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(path: StaffRoutes.leave, builder: (context, state) => const LeavePage()),
      GoRoute(path: StaffRoutes.rota, builder: (context, state) => const RotaPage()),
      GoRoute(
        path: '/rota/:id',
        builder: (context, state) => PersonWeekPage(
          staffId: int.parse(state.pathParameters['id']!),
          day: switch (state.uri.queryParameters['day']) {
            final day? => LocalDate.parse(day),
            null => null,
          },
        ),
      ),
      GoRoute(path: StaffRoutes.staffHours, builder: (context, state) => const StaffHoursPage()),
      GoRoute(
        path: '/clock-ins',
        builder: (context, state) {
          final query = state.uri.queryParameters;
          return StaffTimesPage(
            person: switch (int.tryParse(query['staff'] ?? '')) {
              final id? => (id: id, name: query['name'] ?? ''),
              null => null,
            },
            month: switch (query['month']) {
              final month? => LocalDate.parse(month),
              null => null,
            },
            filter:
                TimesFilter.values.where((filter) => filter.apiName == query['status']).firstOrNull ?? TimesFilter.all,
          );
        },
      ),
      GoRoute(path: StaffRoutes.leads, builder: (context, state) => const LeadsPage()),
      GoRoute(
        path: '/leads/:id',
        builder: (context, state) => LeadPage(leadId: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/member/:id',
        builder: (context, state) => MemberPage(memberId: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(
        path: '/member/:id/progress',
        builder: (context, state) => MemberProgressPage(memberId: int.parse(state.pathParameters['id']!)),
      ),
      GoRoute(
        path: StaffRoutes.notificationSettings,
        builder: (context, state) => const DeskNotificationSettingsPage(),
      ),
      ShellRoute(
        builder: (context, state, child) => DeskShell(location: state.matchedLocation, child: child),
        routes: [
          GoRoute(path: StaffRoutes.scan, builder: (context, state) => const ScanPage()),
          GoRoute(path: StaffRoutes.desk, builder: (context, state) => const DeskPage()),
          GoRoute(path: StaffRoutes.today, builder: (context, state) => const TodayPage()),
        ],
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    gate.dispose();
  });
  return router;
});
