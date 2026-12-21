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

  // Full-screen, above the tabs.
  static String checkout(String attemptId) => '/checkout/$attemptId';

  /// [left] when the member closed the checkout before Chapa sent them back.
  static String paymentResult(String attemptId, {bool left = false}) =>
      '/payment-result/$attemptId${left ? '?left=1' : ''}';
}
