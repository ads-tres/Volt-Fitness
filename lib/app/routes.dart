abstract final class AppRoutes {
  /// The welcome pages, shown once before the first sign-in.
  static const welcome = '/welcome';
  static const login = '/login';
  static const verify = '/login/verify';
  static const selectGym = '/select-gym';
  static const noGym = '/no-gym';

  // The five bottom navigation tabs.
  static const home = '/home';
  static const membership = '/membership';
  static const qr = '/qr';
  static const payments = '/payments';
  static const profile = '/profile';

  // Pages inside a tab, with the navigation bar still showing.
  static const visits = '/home/visits';
  static const notifications = '/home/notifications';

  /// Measurements and goals (the gym platform's ADR 0074).
  static const progress = '/home/progress';

  /// Refer a friend (ADR 0076).
  static const refer = '/profile/refer';
  static const devices = '/profile/devices';
  static const branches = '/profile/branches';
  static const notificationSettings = '/profile/notifications';

  /// A receipt: a payment the member made.
  static String receipt(String id) => '/payments/receipts/$id';

  /// An invoice the gym raised to the member, to pay.
  static String invoice(String id) => '/payments/invoices/$id';

  /// Personal training: one the member has, and what the gym sells.
  static String training(String id) => '/membership/training/$id';
  static const buyTraining = '/membership/training-packages';

  /// The group class timetable, two weeks ahead.
  static const classes = '/membership/classes';

  /// The class passes on sale; with [typeId], that one's sheet opens, as
  /// when a pass runs low and the member may buy it again.
  static const buyClassPass = '/membership/class-pass-types';
  static String buyClassPassAgain(String typeId) => '$buyClassPass?type=$typeId';

  // Full-screen, above the tabs.
  static String checkout(String attemptId) => '/checkout/$attemptId';

  /// [left] when the member closed the checkout before Chapa sent them back.
  static String paymentResult(String attemptId, {bool left = false}) =>
      '/payment-result/$attemptId${left ? '?left=1' : ''}';
}
