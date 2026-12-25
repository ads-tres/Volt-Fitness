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
  static const invoices = '/invoices';
  static const classes = '/classes';
  static const training = '/training';
  static const trainerHours = '/trainer-hours';
  static const leads = '/leads';
  static const notificationSettings = '/notification-settings';

  /// One group class: `/classes/{id}`.
  static String groupClass(int id) => '/classes/$id';

  /// One member's training: `/training/{id}`.
  static String memberTraining(int id) => '/training/$id';

  /// Someone who asked about joining: `/leads/{id}`.
  static String lead(int id) => '/leads/$id';

  /// One member's page: `/member/{id}`.
  static String member(int id) => '/member/$id';
}
