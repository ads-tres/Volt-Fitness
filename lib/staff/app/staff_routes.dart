abstract final class StaffRoutes {
  static const signIn = '/sign-in';
  static const chooseGym = '/gym';
  static const chooseBranch = '/branch';
  static const scan = '/scan';
  static const desk = '/desk';
  static const today = '/today';
  static const inbox = '/inbox';
  static const numbers = '/numbers';
  static const insights = '/insights';
  static const cash = '/cash';
  static const cashHandovers = '/cash/handovers';
  static const cashSpent = '/cash/spent';
  static const invoices = '/invoices';
  static const classes = '/classes';
  static const training = '/training';
  static const trainerHours = '/trainer-hours';
  static const leads = '/leads';
  static const myShifts = '/my-shifts';
  static const staffInNow = '/staff-in-now';
  static const requests = '/requests';
  static const leave = '/leave';
  static const shop = '/shop';
  static const notificationSettings = '/notification-settings';

  /// Cash handed over or banked: `/cash/handovers/{id}`.
  static String cashHandover(int id) => '/cash/handovers/$id';

  /// One group class: `/classes/{id}`.
  static String groupClass(int id) => '/classes/$id';

  /// One member's training: `/training/{id}`.
  static String memberTraining(int id) => '/training/$id';

  /// Someone who asked about joining: `/leads/{id}`.
  static String lead(int id) => '/leads/$id';

  /// Their own shifts from a day on: `/my-shifts?from={YYYY-MM-DD}`.
  static String myShiftsFrom(String day) => '/my-shifts?from=$day';

  /// Time off someone asked for: `/requests/time-off/{id}`.
  static String timeOffRequest(int id) => '/requests/time-off/$id';

  /// The swaps of shifts, the one a message is about first:
  /// `/requests?swap={id}`.
  static String swaps([int? id]) => '/requests?swap=${id ?? ''}';

  /// One sale at the desk shop: `/shop/sales/{id}`.
  static String shopSale(int id) => '/shop/sales/$id';

  /// One member's page: `/member/{id}`.
  static String member(int id) => '/member/$id';

  /// Their body measurements and goals: `/member/{id}/progress`.
  static String memberProgress(int id) => '/member/$id/progress';
}
