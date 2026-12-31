// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Volt';

  @override
  String get back => 'Back';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'Use phone setting';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageAmharic => 'አማርኛ';

  @override
  String get welcomeTitle => 'Welcome to Volt';

  @override
  String get welcomeSubtitle =>
      'Sign in with the phone number your gym has on file.';

  @override
  String get phoneLabel => 'Phone number';

  @override
  String get continueButton => 'Continue';

  @override
  String get smsNotice => 'We\'ll text you a 6-digit code.';

  @override
  String testModeNotice(String code) {
    return 'Test mode · code $code';
  }

  @override
  String get phoneInvalid =>
      'Enter an Ethiopian mobile number, like 0911 23 45 67.';

  @override
  String get otpTitle => 'Enter the code';

  @override
  String otpSubtitle(String phone) {
    return 'We sent a 6-digit code to $phone.';
  }

  @override
  String get verifyButton => 'Verify';

  @override
  String resendIn(String time) {
    return 'Resend code in $time';
  }

  @override
  String get resendCode => 'Resend code';

  @override
  String get codeResent => 'We sent you a new code.';

  @override
  String get otpInvalid =>
      'That code isn\'t right. Check the SMS and try again.';

  @override
  String get otpExpired => 'That code has expired. Ask for a new one.';

  @override
  String get otpTooManyAttempts =>
      'Too many wrong codes. Wait a minute, then ask for a new one.';

  @override
  String get selectGymTitle => 'Choose your gym';

  @override
  String get selectGymSubtitle =>
      'Your number is registered at more than one gym. You can switch later in your profile.';

  @override
  String get noGymTitle => 'No gym found';

  @override
  String noGymMessage(String phone) {
    return 'We couldn\'t find a membership for $phone. Ask your gym\'s front desk to register this number.';
  }

  @override
  String get useAnotherNumber => 'Use another number';

  @override
  String get onboardingTrainTitle => 'Your gym,\nin your pocket';

  @override
  String get onboardingTrainBody =>
      'Your membership, check-ins and payments in one app.';

  @override
  String get onboardingCheckInTitle => 'Check in with\none scan';

  @override
  String get onboardingCheckInBody =>
      'Show your QR code at the front desk. No card to forget.';

  @override
  String get onboardingRenewTitle => 'Renew without\nthe queue';

  @override
  String get onboardingRenewBody =>
      'See what you owe, pay from your phone and get a reminder before your plan ends.';

  @override
  String get next => 'Next';

  @override
  String get getStarted => 'Get started';

  @override
  String get skip => 'Skip';

  @override
  String get navHome => 'Home';

  @override
  String get navMembership => 'Plan';

  @override
  String get navQr => 'My QR';

  @override
  String get navPayments => 'Payments';

  @override
  String get navProfile => 'Profile';

  @override
  String greeting(String name) {
    return 'Hello, $name';
  }

  @override
  String get greetingNoName => 'Hello';

  @override
  String get showQrTitle => 'Show my QR';

  @override
  String get showQrSubtitle => 'Scan it at the front desk to check in.';

  @override
  String get quickAccess => 'Quick access';

  @override
  String get frontDesk => 'Front desk';

  @override
  String get switchGym => 'Switch';

  @override
  String get signOut => 'Sign out';

  @override
  String appVersion(String version, String build) {
    return 'Volt $version ($build)';
  }

  @override
  String gaugeDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String gaugeEnds(String date) {
    return 'Ends $date';
  }

  @override
  String gaugeEnded(String date) {
    return 'Ended $date';
  }

  @override
  String gaugeStarts(String date) {
    return 'Starts $date';
  }

  @override
  String get gaugeLastDay => 'Last day';

  @override
  String get gaugeEndsToday => 'Ends today';

  @override
  String get gaugeCancelled => 'Cancelled';

  @override
  String get gaugeNoPlan => 'No plan';

  @override
  String get gaugeNoPlanHint => 'Ask your gym to start one';

  @override
  String get renew => 'Renew';

  @override
  String get recentVisits => 'Recent visits';

  @override
  String get seeAll => 'See all';

  @override
  String get today => 'Today';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get visitCheckedIn => 'Checked in';

  @override
  String get visitDenied => 'Not let in';

  @override
  String get noVisitsYet => 'No visits yet. Your check-ins will show here.';

  @override
  String get offlineNotice => 'You\'re offline. This is what we saw last.';

  @override
  String get loadFailed => 'We couldn\'t load this.';

  @override
  String get reasonMembershipExpired => 'Membership expired';

  @override
  String get reasonMembershipFrozen => 'Membership frozen';

  @override
  String get reasonOutsideHours => 'Outside your plan\'s hours';

  @override
  String get reasonBranchNotAllowed => 'This branch isn\'t in your plan';

  @override
  String get reasonNoVisitsRemaining => 'No visits left';

  @override
  String get reasonAlreadyCheckedIn => 'Already checked in';

  @override
  String get reasonOther => 'Not allowed in';

  @override
  String get visitsTitle => 'Visits';

  @override
  String get statusActive => 'Active';

  @override
  String get statusFrozen => 'Frozen';

  @override
  String get statusExpired => 'Expired';

  @override
  String get statusPending => 'Starts soon';

  @override
  String get statusCancelled => 'Cancelled';

  @override
  String get statusUnknown => 'Unknown';

  @override
  String daysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days left',
      one: '1 day left',
    );
    return '$_temp0';
  }

  @override
  String visitsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count visits left',
      one: '1 visit left',
    );
    return '$_temp0';
  }

  @override
  String get allowedBranches => 'Branches you can use';

  @override
  String frozenNotice(String date) {
    return 'Your membership is frozen until $date.';
  }

  @override
  String graceNotice(String date) {
    return 'Your plan has ended, but the gym lets you in until $date.';
  }

  @override
  String get noPlanTitle => 'No active plan';

  @override
  String get noPlanBody =>
      'Ask your gym\'s front desk to start a plan for you.';

  @override
  String get renewPlan => 'Renew plan';

  @override
  String qrNewCodeIn(int seconds) {
    return 'New code in $seconds s';
  }

  @override
  String get qrWorksOffline => 'It works without internet.';

  @override
  String get qrImageLabel => 'QR code for check-in';

  @override
  String get qrSetupTitle => 'Connect to set up your QR';

  @override
  String get qrSetupBody =>
      'Your QR is created online the first time. After that it works without internet.';

  @override
  String get qrReplacedTitle => 'Your QR is on another phone';

  @override
  String get qrReplacedBody =>
      'You set it up on another phone, so the code here stopped working. Move it back to this phone?';

  @override
  String get qrUseThisPhone => 'Use this phone';

  @override
  String get qrRevokedTitle => 'Your QR was turned off';

  @override
  String get qrRevokedBody => 'Ask your gym\'s front desk to turn it back on.';

  @override
  String get settings => 'Settings';

  @override
  String get calendar => 'Calendar';

  @override
  String get calendarAuto => 'Same as language';

  @override
  String get calendarGregorian => 'Gregorian';

  @override
  String get calendarEthiopian => 'Ethiopian';

  @override
  String get calendarBoth => 'Both';

  @override
  String get devices => 'Signed-in devices';

  @override
  String get thisPhone => 'This phone';

  @override
  String lastActive(String date) {
    return 'Last active $date';
  }

  @override
  String signOutDeviceTitle(String device) {
    return 'Sign out $device?';
  }

  @override
  String get signOutDeviceBody =>
      'It will need a new SMS code to sign in, and its QR code stops working.';

  @override
  String get cancel => 'Cancel';

  @override
  String get amountDue => 'Amount due';

  @override
  String dueOn(String date) {
    return 'Due $date';
  }

  @override
  String get dueDate => 'Due date';

  @override
  String get paymentDue => 'Payment due';

  @override
  String get payNow => 'Pay now';

  @override
  String get pay => 'Pay';

  @override
  String payAmount(String amount) {
    return 'Pay $amount';
  }

  @override
  String get plansTitle => 'Renew or change your plan';

  @override
  String get choosePlan => 'Choose';

  @override
  String get historyTitle => 'History';

  @override
  String get noInvoices => 'No payments yet.';

  @override
  String get invoiceStatusOpen => 'Unpaid';

  @override
  String get invoiceStatusPaid => 'Paid';

  @override
  String get invoiceStatusVoid => 'Cancelled';

  @override
  String invoiceTitle(String number) {
    return 'Invoice $number';
  }

  @override
  String get issuedOn => 'Issued';

  @override
  String get total => 'Total';

  @override
  String get receiptTitle => 'Receipt';

  @override
  String get paidOn => 'Paid';

  @override
  String get paymentMethod => 'Method';

  @override
  String get paymentReference => 'Reference';

  @override
  String get openReceipt => 'Open receipt';

  @override
  String get invoicesTitle => 'Invoices';

  @override
  String get invoicesSubtitle =>
      'What your gym charged you for, such as a locker';

  @override
  String get invoiceStatusPartPaid => 'Part paid';

  @override
  String get invoiceOverdue => 'Overdue';

  @override
  String get invoiceRepeating => 'A repeating invoice';

  @override
  String get invoicePaidSoFar => 'Paid so far';

  @override
  String get invoiceBalanceDue => 'Still owed';

  @override
  String get invoiceBranch => 'Branch';

  @override
  String get invoiceNote => 'Note';

  @override
  String invoiceLineQuantity(int quantity, String price) {
    return '$quantity × $price';
  }

  @override
  String get invoicePayHint => 'Pay here with Chapa, or at the front desk.';

  @override
  String receiptNumberTitle(String number) {
    return 'Receipt $number';
  }

  @override
  String get securedByChapa =>
      'Secure checkout by Chapa: telebirr, CBE Birr, cards';

  @override
  String get checkoutTitle => 'Pay with Chapa';

  @override
  String get leaveCheckoutTitle => 'Leave the payment?';

  @override
  String get leaveCheckoutBody =>
      'If you already paid, we\'ll still confirm it.';

  @override
  String get leave => 'Leave';

  @override
  String get stay => 'Stay';

  @override
  String get resultConfirming => 'Confirming your payment';

  @override
  String get resultConfirmingBody => 'This usually takes a few seconds.';

  @override
  String get resultSucceeded => 'Payment received';

  @override
  String resultSucceededUntil(String date) {
    return 'Your membership is active until $date.';
  }

  @override
  String get resultSucceededBody => 'Thank you. Your receipt is ready.';

  @override
  String get resultFailed => 'Payment didn\'t go through';

  @override
  String get resultFailedBody =>
      'Chapa couldn\'t complete the payment. You can try again.';

  @override
  String get resultNotFinished => 'Payment not finished';

  @override
  String get resultNotFinishedBody =>
      'You left before paying, so your plan hasn\'t changed.';

  @override
  String get resultStillConfirming => 'Still confirming';

  @override
  String get resultStillConfirmingBody =>
      'Chapa hasn\'t confirmed the payment yet. You can leave this screen: your membership updates as soon as it does.';

  @override
  String get viewReceipt => 'View receipt';

  @override
  String get backToPayments => 'Back to payments';

  @override
  String get done => 'Done';

  @override
  String get notificationsTitle => 'Notifications';

  @override
  String get markAllRead => 'Mark all as read';

  @override
  String get unread => 'Unread';

  @override
  String get noNotifications => 'Nothing here yet';

  @override
  String get noNotificationsBody =>
      'We\'ll let you know here when your plan is ending, a payment is due, or your gym has news.';

  @override
  String get pushPromptTitle => 'Turn on notifications';

  @override
  String get pushPromptBody =>
      'Get a reminder before your plan ends, and know when a payment goes through.';

  @override
  String get turnOn => 'Turn on';

  @override
  String get notNow => 'Not now';

  @override
  String get pushBlockedTitle => 'Notifications are off';

  @override
  String get pushBlockedBody =>
      'To get reminders, allow notifications for Volt in your phone\'s settings.';

  @override
  String get openSettings => 'Open settings';

  @override
  String get pushUnavailable =>
      'This version of the app can\'t send notifications to your phone yet. You can still read them from the bell on the home screen.';

  @override
  String get notifyMeAbout => 'Notify me about';

  @override
  String get topicMembership => 'My plan';

  @override
  String get topicMembershipHint => 'Ending soon, ended or renewed';

  @override
  String get topicPayments => 'Payments';

  @override
  String get topicPaymentsHint => 'New invoices, due dates and receipts';

  @override
  String get topicVisits => 'Check-ins';

  @override
  String get topicVisitsHint => 'When a check-in is turned away';

  @override
  String get topicAnnouncements => 'News from your gym';

  @override
  String get topicAnnouncementsHint => 'Opening hours, closures and events';

  @override
  String get inboxKeepsAll =>
      'Turning a topic off only stops the alerts on your phone. You can still read everything from the bell on the home screen.';

  @override
  String get retry => 'Try again';

  @override
  String get errorNetwork =>
      'No internet connection. Check your connection and try again.';

  @override
  String get errorSessionExpired =>
      'Your session has ended. Please sign in again.';

  @override
  String get errorForbidden => 'You don\'t have access to this.';

  @override
  String get errorNotFound => 'We couldn\'t find what you were looking for.';

  @override
  String get errorConflict =>
      'This changed in the meantime. Refresh and try again.';

  @override
  String get errorValidation =>
      'Some details need fixing. Check them and try again.';

  @override
  String get errorRateLimited =>
      'Too many attempts. Please wait a moment and try again.';

  @override
  String get errorUpdateRequired =>
      'This version of the app is no longer supported. Please update to continue.';

  @override
  String get errorServer =>
      'Something went wrong on our side. Please try again later.';

  @override
  String get errorUnexpected => 'Something went wrong. Please try again.';

  @override
  String get deskTitle => 'Volt Desk';

  @override
  String get deskSignInTitle => 'Sign in to the front desk';

  @override
  String get deskSignInBody =>
      'Use the phone number and the password you chose from the gym\'s SMS.';

  @override
  String get deskPassword => 'Password';

  @override
  String get deskSignIn => 'Sign in';

  @override
  String get deskNoGym => 'This number isn\'t staff at any gym.';

  @override
  String get deskChooseGym => 'Choose the gym';

  @override
  String get deskChooseBranch => 'Which branch is this desk at?';

  @override
  String get deskNoBranches =>
      'You don\'t work at any branch of this gym yet. Ask the gym\'s owner.';

  @override
  String get deskChangeBranch => 'Change branch';

  @override
  String get deskMenu => 'Menu';

  @override
  String get deskPointCamera => 'Point the camera at the member\'s QR code';

  @override
  String get deskCameraDenied =>
      'The camera is off for Volt Desk. Allow it in the phone\'s settings to scan.';

  @override
  String get deskCameraFailed =>
      'The camera couldn\'t start. Close other apps using it, then try again.';

  @override
  String get deskLetIn => 'Let in';

  @override
  String get deskTurnedAway => 'Turned away';

  @override
  String deskPlanUntil(String plan, String date) {
    return '$plan · until $date';
  }

  @override
  String deskOwes(String amount) {
    return 'Owes $amount';
  }

  @override
  String get deskTapToContinue => 'Tap to scan the next member';

  @override
  String get deskReasonCredentialInvalid =>
      'Not a member\'s code, or a code for another gym';

  @override
  String get deskReasonCredentialRevoked =>
      'This phone\'s code was replaced. Ask the member to open the app.';

  @override
  String get deskReasonCodeExpired =>
      'The code has expired. The member\'s phone clock may be wrong.';

  @override
  String get deskReasonCodeAlreadyUsed =>
      'This code was already scanned. Ask for the code the app shows now.';

  @override
  String get deskReasonOutsideHours => 'The branch is closed now';

  @override
  String get deskReasonMembershipNone => 'No membership for today';

  @override
  String get deskReasonMembershipExpired => 'The membership has ended';

  @override
  String get deskReasonMembershipFrozen => 'The membership is frozen today';

  @override
  String get deskReasonBranchNotAllowed =>
      'The membership isn\'t valid at this branch';

  @override
  String get deskReasonVisitsUsedUp =>
      'Every visit of the pack is used or held for booked classes';

  @override
  String get deskReasonAlreadyCheckedIn => 'Let in a short while ago';

  @override
  String get deskReasonOther => 'Not let in';

  @override
  String get deskTabScan => 'Scan';

  @override
  String get deskTabDesk => 'Desk';

  @override
  String get deskTabToday => 'Today';

  @override
  String get deskSearchMembers => 'Name or phone number';

  @override
  String get deskSearchHint =>
      'Find a member who came without their phone, then check them in.';

  @override
  String get deskNoMembersFound => 'No member of this gym matches.';

  @override
  String get deskCheckIn => 'Check in';

  @override
  String get deskTodayTitle => 'Today at this branch';

  @override
  String get deskTodayEmpty => 'No one has checked in here yet today.';

  @override
  String get deskUnknownMember => 'Unknown code';

  @override
  String get freezeDays => 'Freeze days';

  @override
  String freezeDaysLeftOf(int left, int allowed) {
    return '$left of $allowed left';
  }

  @override
  String get freezeMembership => 'Freeze my membership';

  @override
  String get freezeSheetTitle => 'Freeze your membership';

  @override
  String get freezeSheetBody =>
      'Your plan pauses on these days, and its end date moves later by as many days.';

  @override
  String get freezeFirstDay => 'First day';

  @override
  String get freezeLastDay => 'Last day';

  @override
  String freezeSummary(int days, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0 · your plan will end on $date';
  }

  @override
  String freezeTooManyDays(int left) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: 'Only $left freeze days are left.',
      one: 'Only 1 freeze day is left.',
    );
    return '$_temp0';
  }

  @override
  String get freezeReason => 'Reason (optional)';

  @override
  String get freezeReasonHint => 'Travel, illness…';

  @override
  String get freezeConfirm => 'Freeze';

  @override
  String freezeDone(String from, String to) {
    return 'Frozen from $from to $to.';
  }

  @override
  String freezeCurrent(String from, String to) {
    return 'Frozen from $from to $to';
  }

  @override
  String freezeComing(String from, String to) {
    return 'Freeze from $from to $to';
  }

  @override
  String freezeLength(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get freezeBack => 'I\'m back';

  @override
  String get freezeCancel => 'Cancel freeze';

  @override
  String get freezeBackTitle => 'End your freeze today?';

  @override
  String get freezeBackBody =>
      'You can use the gym again from today. The unused freeze days come back to you, and your plan ends earlier.';

  @override
  String get freezeCancelTitle => 'Cancel this freeze?';

  @override
  String get freezeCancelBody =>
      'The freeze days come back to you, and your plan\'s end date moves back.';

  @override
  String get freezeKeep => 'Keep it';

  @override
  String get freezeEnded => 'Welcome back! Your freeze has ended.';

  @override
  String get freezeCancelled => 'Your freeze is cancelled.';

  @override
  String get deskSavedOffline => 'Saved, will check when back online';

  @override
  String get deskSavedOfflineBody =>
      'No internet right now. Let them in if you\'re sure; the answer shows in Today once the scan is sent.';

  @override
  String deskWaitingBadge(int count) {
    return '$count waiting';
  }

  @override
  String get deskWaitingBody =>
      'Scanned without internet. They are sent as soon as the desk is back online.';

  @override
  String deskWaitingRow(String time) {
    return 'Scanned at $time';
  }

  @override
  String get deskSendNow => 'Send now';

  @override
  String get deskOfflineChip => 'Scanned offline';

  @override
  String deskDroppedNotice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count scans couldn\'t be sent, as they were more than a day old.',
      one: '1 scan couldn\'t be sent, as it was more than a day old.',
    );
    return '$_temp0';
  }

  @override
  String get deskDismiss => 'Dismiss';

  @override
  String get deskInboxTitle => 'Messages';

  @override
  String get deskMarkAllRead => 'Mark all read';

  @override
  String get deskInboxEmpty =>
      'No messages yet. Online payments, refunds to make, freezes made in the app and the members to call show here.';

  @override
  String get deskOpenPanel => 'Open in the staff panel';

  @override
  String get deskViewMessage => 'View';

  @override
  String get deskNotificationSettings => 'Notifications';

  @override
  String get deskTopicOnlinePayments => 'Online payments';

  @override
  String get deskTopicRefunds => 'Refunds to make';

  @override
  String get deskTopicAppFreezes => 'Freezes in the app';

  @override
  String get deskTopicMembersToCall => 'Members to call';

  @override
  String get deskChannelPush => 'Push';

  @override
  String get deskChannelSms => 'SMS';

  @override
  String get deskQuietHours => 'No SMS goes out between 21:00 and 07:00.';

  @override
  String get promoCodeAsk => 'Have a promo code?';

  @override
  String get promoCodeHint => 'Promo code';

  @override
  String get promoCodeApply => 'Apply';

  @override
  String promoCodeApplied(String code) {
    return '$code applied';
  }

  @override
  String get promoCodeRemove => 'Remove the code';

  @override
  String get branchesTitle => 'Branches and hours';

  @override
  String get branchAlwaysOpen => 'Always open';

  @override
  String branchOpenUntil(String time) {
    return 'Open now · until $time';
  }

  @override
  String branchClosedOpensAt(String time) {
    return 'Closed · opens $time';
  }

  @override
  String get branchClosed => 'Closed';

  @override
  String get branchOnYourPlan => 'Your plan';

  @override
  String get yourOtherPlans => 'Your other plans';

  @override
  String planDates(String from, String to) {
    return '$from – $to';
  }

  @override
  String planPaidOf(String paid, String price) {
    return 'Paid $paid of $price';
  }

  @override
  String get freezeByYou => 'you froze it in the app';

  @override
  String get freezeByGym => 'frozen by the gym';

  @override
  String get numbersTitle => 'Numbers';

  @override
  String get numbersToday => 'Today';

  @override
  String get numbersWeek => '7 days';

  @override
  String get numbersMonth => '30 days';

  @override
  String get numbersAllBranches => 'All my branches';

  @override
  String get numbersCheckIns => 'Check-ins';

  @override
  String get numbersMoney => 'Money';

  @override
  String get numbersTaken => 'Taken';

  @override
  String get numbersReceived => 'Received';

  @override
  String get numbersRefunded => 'Refunded';

  @override
  String numbersOpenLinks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count payment links open',
      one: '1 payment link open',
    );
    return '$_temp0';
  }

  @override
  String numbersRefundsNeeded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count refunds to make',
      one: '1 refund to make',
    );
    return '$_temp0';
  }

  @override
  String get numbersOwed => 'Owed';

  @override
  String numbersOwedMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'by $count members',
      one: 'by 1 member',
    );
    return '$_temp0';
  }

  @override
  String get numbersMembers => 'Members';

  @override
  String get numbersActive => 'Active';

  @override
  String get numbersNew => 'New';

  @override
  String get numbersSoldAtDesk => 'Plans sold at the desk';

  @override
  String get numbersSoldInApp => 'Plans sold in the app';

  @override
  String get numbersBusyHours => 'Busy hours';

  @override
  String get numbersToCall => 'Members to call';

  @override
  String get numbersNoOneToCall =>
      'No one to call: no plan ends in the next days.';

  @override
  String numbersEnds(String date) {
    return 'ends $date';
  }

  @override
  String numbersCall(String phone) {
    return 'Call $phone';
  }

  @override
  String get deskDecidedOffline => 'Decided offline';

  @override
  String get deskReasonNoDoorList =>
      'No internet, and no door list to check with';

  @override
  String deskOfflineRefused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'The server didn\'t record $count offline scans.',
      one: 'The server didn\'t record 1 offline scan.',
    );
    return '$_temp0';
  }

  @override
  String deskOfflineToReview(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count offline check-ins to review in the panel.',
      one: '1 offline check-in to review in the panel.',
    );
    return '$_temp0';
  }

  @override
  String get deskNoInternetDemo => 'No internet (demo)';

  @override
  String deskServerDisagrees(String reason) {
    return 'Server: $reason, review in the panel';
  }

  @override
  String branchClosedToday(String reason) {
    return 'Closed today: $reason';
  }

  @override
  String branchOtherHoursToday(String hours, String reason) {
    return 'Other hours today: $hours · $reason';
  }

  @override
  String branchHoursNextDay(String hours) {
    return '$hours (next day)';
  }

  @override
  String get branchClosuresComing => 'Closures and other hours';

  @override
  String get branchEveryYear => 'Every year';

  @override
  String get photoChange => 'Change your photo';

  @override
  String get photoTitle => 'Your photo';

  @override
  String get photoBody =>
      'The desk sees it when you check in, at every gym where your number is registered.';

  @override
  String get photoTake => 'Take a photo';

  @override
  String get photoChoose => 'Choose from gallery';

  @override
  String get photoRemove => 'Remove photo';

  @override
  String get photoSaved => 'Your photo is saved.';

  @override
  String get photoRemoved => 'Your photo is removed.';

  @override
  String deskMemberPhoto(String name) {
    return '$name\'s photo';
  }

  @override
  String deskPhotoSaved(String name) {
    return '$name\'s photo is saved.';
  }

  @override
  String deskPhotoRemoved(String name) {
    return '$name\'s photo is removed.';
  }

  @override
  String get deskTakePayment => 'Take payment';

  @override
  String payTitle(String name) {
    return 'Payment from $name';
  }

  @override
  String get payBody =>
      'Record money the member paid at the desk, or text them a link to pay online.';

  @override
  String get payWhat => 'What they are paying for';

  @override
  String get payAmountLabel => 'Amount';

  @override
  String payAmountHelp(String due) {
    return 'Up to $due is due';
  }

  @override
  String get payAmountInvalid => 'Enter an amount like 500 or 500.50.';

  @override
  String get payMethod => 'How they paid';

  @override
  String get payCash => 'Cash';

  @override
  String get payTelebirr => 'telebirr';

  @override
  String get payCbeBirr => 'CBE Birr';

  @override
  String get payBankTransfer => 'Bank transfer';

  @override
  String get payReference => 'Transaction number';

  @override
  String get payReferenceHelp => 'From the payment confirmation';

  @override
  String get payPaidOn => 'Paid on';

  @override
  String get payToday => 'Today';

  @override
  String paySummary(String amount, String method, String name, String left) {
    return '$amount by $method from $name · $left left';
  }

  @override
  String paySummaryPaidOff(String amount, String method, String name) {
    return '$amount by $method from $name · paid in full';
  }

  @override
  String get payRecord => 'Record payment';

  @override
  String payRecorded(String receipt, String amount) {
    return 'Receipt $receipt · $amount';
  }

  @override
  String get payTextLink => 'Text a pay link instead';

  @override
  String get payTextAgain => 'Text the pay link again';

  @override
  String get payLinkOpen => 'A pay link for this is already open.';

  @override
  String payLinkTexted(String phone) {
    return 'Pay link texted to $phone';
  }

  @override
  String payNothingDue(String name) {
    return 'Nothing is due for $name here. What they owe may be at another branch.';
  }

  @override
  String get deskSellPlan => 'Sell a plan';

  @override
  String get deskRenew => 'Renew';

  @override
  String sellTitle(String name) {
    return 'A plan for $name';
  }

  @override
  String get sellBody =>
      'Renew the member or sell them another plan. Payment comes next.';

  @override
  String get sellPlan => 'Plan';

  @override
  String get sellCurrentPlan => 'Current plan';

  @override
  String get sellNoPlans =>
      'This gym has no plans on sale. Add one in the staff panel.';

  @override
  String sellLengthDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String sellLengthWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count weeks',
      one: '1 week',
    );
    return '$_temp0';
  }

  @override
  String sellLengthMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count months',
      one: '1 month',
    );
    return '$_temp0';
  }

  @override
  String sellLengthYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count years',
      one: '1 year',
    );
    return '$_temp0';
  }

  @override
  String sellVisits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count visits',
      one: '1 visit',
    );
    return '$_temp0';
  }

  @override
  String get sellStarts => 'Starts';

  @override
  String get sellFirstFreeDay => 'The first free day';

  @override
  String get sellStartsHelp =>
      'Today, or the day after their current plan ends.';

  @override
  String get sellPrice => 'Price';

  @override
  String get sellPromoCode => 'Promo code';

  @override
  String get sellPromoCodeHint => 'If they have one';

  @override
  String get sellDiscount => 'Discount';

  @override
  String get sellDiscountHint => '500 or 10%';

  @override
  String get sellDiscountHelp =>
      'Instead of a promo code; owners and managers only.';

  @override
  String get sellDiscountReason => 'Why the discount';

  @override
  String sellSummary(String plan, String name, String price) {
    return '$plan for $name · $price, or less with their discount group or promo code';
  }

  @override
  String sellSummaryDiscount(String plan, String name, String price) {
    return '$plan for $name · $price, less your discount';
  }

  @override
  String get sellConfirm => 'Sell plan';

  @override
  String sellDone(
    String plan,
    String name,
    String from,
    String to,
    String price,
  ) {
    return '$plan sold to $name · $from – $to · $price';
  }

  @override
  String get deskAddMember => 'Add member';

  @override
  String get newMemberTitle => 'New member';

  @override
  String newMemberBody(String branch) {
    return 'Their home branch will be $branch. A plan and payment come next.';
  }

  @override
  String get newMemberWho => 'Who they are';

  @override
  String get newMemberWhoHelp =>
      'Their name and phone are needed; they sign in to the app with this phone.';

  @override
  String get newMemberName => 'Full name';

  @override
  String get newMemberPhone => 'Phone';

  @override
  String get newMemberPhoneHelp => 'Like 0911 234 567';

  @override
  String get newMemberFindThem => 'Find them instead';

  @override
  String get newMemberFemale => 'Female';

  @override
  String get newMemberMale => 'Male';

  @override
  String get newMemberBirthday => 'Date of birth';

  @override
  String get newMemberOptional => 'Optional';

  @override
  String get newMemberMessages => 'Messages';

  @override
  String get newMemberMessagesHelp =>
      'The language of their texts and app notifications.';

  @override
  String get newMemberEmail => 'Email';

  @override
  String get newMemberEmergency => 'Emergency contact';

  @override
  String get newMemberEmergencyHelp => 'Optional; fill both or neither.';

  @override
  String get newMemberContactName => 'Contact\'s name';

  @override
  String get newMemberContactPhone => 'Contact\'s phone';

  @override
  String get newMemberAdd => 'Add member';

  @override
  String newMemberAdded(String name) {
    return '$name is a member now.';
  }

  @override
  String get welcomeBody =>
      'Next: their photo, so the desk knows them, and a plan to get in.';

  @override
  String get welcomePhotoHelp => 'Shown when they check in.';

  @override
  String get welcomePhotoTaken => 'Photo taken';

  @override
  String get welcomePlanHelp => 'Then take the payment.';

  @override
  String get welcomeLater => 'Later';

  @override
  String get deskMembershipAction => 'Membership';

  @override
  String deskMembershipTitle(String name) {
    return '$name\'s membership';
  }

  @override
  String get deskMembershipBody =>
      'Change the plan, freeze it while they\'re away, end a freeze, or cancel it.';

  @override
  String get deskNoRunningMembership =>
      'No membership running or to come. Sell them a plan.';

  @override
  String get deskStatusActive => 'Active';

  @override
  String get deskStatusFrozen => 'Frozen';

  @override
  String get deskStatusUpcoming => 'Starts later';

  @override
  String deskFreezeDaysUsed(int used, int allowed) {
    return 'Freeze days: $used of $allowed used';
  }

  @override
  String deskFrozenFrom(String from, String to) {
    return 'Frozen $from – $to';
  }

  @override
  String get deskEndFreeze => 'End freeze';

  @override
  String get deskRemoveFreeze => 'Remove freeze';

  @override
  String get deskKeepFreeze => 'Keep it';

  @override
  String get deskEndFreezeTitle => 'End the freeze today?';

  @override
  String deskEndFreezeBody(String to) {
    return 'They can come in from today, and the plan ends sooner by the days left until $to.';
  }

  @override
  String get deskRemoveFreezeTitle => 'Remove this freeze?';

  @override
  String deskRemoveFreezeBody(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'The plan ends $days days sooner.',
      one: 'The plan ends 1 day sooner.',
    );
    return '$_temp0';
  }

  @override
  String get deskFreezeEnded => 'The freeze is ended.';

  @override
  String get deskFreezeRemoved => 'The freeze is removed.';

  @override
  String deskFreezeTitle(String plan) {
    return 'Freeze $plan';
  }

  @override
  String get deskFreezeBody =>
      'They can\'t come in on these days, and the plan ends that many days later.';

  @override
  String deskFreezeSummary(int days, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0 · the plan will now end on $date';
  }

  @override
  String deskFreezeDaysLeft(int left) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: '$left freeze days left on this plan.',
      one: '1 freeze day left on this plan.',
      zero: 'No freeze days left on this plan.',
    );
    return '$_temp0';
  }

  @override
  String deskFreezeOverAllowanceOwner(int left) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other:
          'More than the $left freeze days left; as an owner or manager you can still freeze it.',
      one: 'More than the 1 freeze day left; as an owner or manager you can still freeze it.',
    );
    return '$_temp0';
  }

  @override
  String get deskFreezeReason => 'Why';

  @override
  String get deskFrozen => 'The membership is frozen.';

  @override
  String get deskCancelMembership => 'Cancel membership';

  @override
  String get deskKeepMembership => 'Keep it';

  @override
  String deskCancelTitle(String plan) {
    return 'Cancel $plan?';
  }

  @override
  String get deskCancelBody =>
      'They won\'t be let in on it any more. Any refund is made in the staff panel.';

  @override
  String get deskCancelReason => 'Why it is cancelled';

  @override
  String get deskCancelled => 'The membership is cancelled.';

  @override
  String get deskEndFreezeAction => 'End freeze';

  @override
  String get errorGymPaused => 'This gym is paused for now.';

  @override
  String get gymPausedTag => 'Paused';

  @override
  String get gymPausedMember => 'This gym is paused for now. Ask at the gym.';

  @override
  String get gymPausedStaff =>
      'This gym is paused. Contact the platform to switch it back on. Scans made now are kept and sent once it is back.';

  @override
  String get paymentMethodCash => 'Cash';

  @override
  String get paymentMethodTelebirr => 'telebirr';

  @override
  String get paymentMethodCbeBirr => 'CBE Birr';

  @override
  String get paymentMethodBankTransfer => 'Bank transfer';

  @override
  String get paymentMethodChapa => 'Chapa';

  @override
  String get paymentMethodBroughtIn => 'Paid before';

  @override
  String get deskPauseDemo => 'Pause the gym (demo)';

  @override
  String get memberPageTitle => 'Member';

  @override
  String get memberStatusEnded => 'Ended';

  @override
  String get memberStatusCancelled => 'Cancelled';

  @override
  String get memberStatusNoPlan => 'No plan';

  @override
  String get memberMemberships => 'Memberships';

  @override
  String get memberNoMemberships => 'No membership yet.';

  @override
  String get memberPayments => 'Payments';

  @override
  String get memberNoPayments => 'No payments yet.';

  @override
  String get memberRefund => 'Refund';

  @override
  String get memberVoided => 'Voided';

  @override
  String get memberVisits => 'Visits';

  @override
  String get memberNoVisits => 'No visits yet.';

  @override
  String get memberLoadMore => 'Load more';

  @override
  String get memberDetails => 'Details';

  @override
  String get memberGender => 'Gender';

  @override
  String get memberLanguage => 'Messages in';

  @override
  String get memberOpenPage => 'Member page';

  @override
  String get editMember => 'Edit';

  @override
  String editMemberTitle(String name) {
    return 'Edit $name';
  }

  @override
  String get editMemberBody => 'Fix their details. An empty field is cleared.';

  @override
  String get editMemberSave => 'Save changes';

  @override
  String get editMemberSaved => 'Saved.';

  @override
  String get editMemberPhoneNote =>
      'They sign in to the app with this number, so it changes for them too.';

  @override
  String get editMemberHomeBranch => 'Home branch';

  @override
  String get editMemberHomeBranchHelp => 'Where they usually come.';

  @override
  String editMemberPhoneTaken(String phone) {
    return '$phone is another member\'s number. Find them in Desk search.';
  }

  @override
  String get numbersMonthByMonth => 'Month by month';

  @override
  String get insightsTitle => 'Month by month';

  @override
  String get insightsTabMoney => 'Money';

  @override
  String get insightsTabRenewals => 'Renewals';

  @override
  String get insightsTabBusyHours => 'Busy hours';

  @override
  String get insightsTabMembers => 'Members';

  @override
  String insightsMonths(int count) {
    return '$count months';
  }

  @override
  String insightsMoneyTotal(int count) {
    return 'Taken in the last $count months, net of refunds';
  }

  @override
  String get insightsByPlan => 'By plan';

  @override
  String get insightsByMethod => 'By how they paid';

  @override
  String get insightsRenewalRate => 'Renewal rate';

  @override
  String get insightsRenewedMeans =>
      'Renewed: a new plan within 14 days of the old one ending.';

  @override
  String get insightsRenewed => 'Renewed';

  @override
  String get insightsLapsed => 'Didn\'t renew';

  @override
  String get insightsWaiting => 'Not decided yet';

  @override
  String insightsCheckIns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count check-ins let in',
      one: '1 check-in let in',
    );
    return '$_temp0';
  }

  @override
  String insightsBusiest(String day, String hour) {
    return 'Busiest: $day $hour';
  }

  @override
  String get insightsActive => 'Members at the month\'s end';

  @override
  String get insightsNew => 'New members';

  @override
  String get insightsNewUnder => 'Under each bar: new members that month.';

  @override
  String get insightsPacks => 'Visit packs that ended';

  @override
  String get insightsPacksEnded => 'Packs ended';

  @override
  String get insightsVisitsUsed => 'Visits used of those bought';

  @override
  String get insightsPacksLeft => 'Ended with visits left';

  @override
  String get insightsNone => 'Nothing in these months yet.';

  @override
  String get insightsCsvInPanel =>
      'To download these figures, open Reports › Insights in the staff panel.';

  @override
  String get errorGymClosed => 'This gym has left the app.';

  @override
  String get deviceStaffApp => 'Staff app';

  @override
  String get gymClosedMember =>
      'This gym has left the app. Your history there is kept by the gym.';

  @override
  String get gymClosedTag => 'Closed';

  @override
  String get myData => 'Download my data';

  @override
  String get myDataHint =>
      'Everything this gym holds about you, as a ZIP file to save or share.';

  @override
  String get myDataReady => 'Your data is ready to save or share.';

  @override
  String get gymClosedStaff =>
      'This gym has left the platform. Its owners can download its data from the staff panel. Scans made now aren\'t kept.';

  @override
  String get numbersInsideNow => 'Inside now';

  @override
  String numbersInsideNowHint(int minutes) {
    return 'let in during the last $minutes minutes';
  }

  @override
  String get deskTopicTurnedAway => 'Members turned away at the door';

  @override
  String get memberData => 'Member\'s data';

  @override
  String get memberDataPreparing => 'Getting the member\'s data…';

  @override
  String memberDataReady(String name) {
    return '$name\'s data is ready to hand over.';
  }

  @override
  String get cashMenu => 'Cash';

  @override
  String get cashTitle => 'Cash';

  @override
  String get cashCloseTitle => 'Close my cash';

  @override
  String get cashCloseBody =>
      'Count the cash you took at each branch since your last count. Telebirr, CBE Birr and bank transfers aren\'t counted.';

  @override
  String get cashCounted => 'Counted';

  @override
  String get cashMatches => 'Matches';

  @override
  String cashShort(String amount) {
    return '$amount short';
  }

  @override
  String cashOver(String amount) {
    return '$amount over';
  }

  @override
  String get cashNote => 'Note';

  @override
  String get cashNoteNeeded => 'Why it\'s off (needed)';

  @override
  String get cashClose => 'Close my cash';

  @override
  String cashClosed(String counted, String difference) {
    return 'Closed: $counted counted · $difference';
  }

  @override
  String get cashCountsTitle => 'Counts';

  @override
  String get cashAll => 'All';

  @override
  String get cashToCheck => 'To check';

  @override
  String get cashNoCounts => 'No counts yet.';

  @override
  String cashCountedOf(String counted, String expected) {
    return '$counted counted of $expected';
  }

  @override
  String get cashChecked => 'Checked';

  @override
  String cashCheckTitle(String name) {
    return 'Check $name\'s count?';
  }

  @override
  String get cashCheckNote => 'Note (optional)';

  @override
  String get cashCheck => 'Mark checked';

  @override
  String get trainingTitle => 'Personal training';

  @override
  String get trainingNoneBody => 'Train one to one with a trainer of the gym.';

  @override
  String get trainingBuy => 'Buy personal training';

  @override
  String get trainingShopSubtitle =>
      'Sessions with the trainer you choose, at the branch you choose.';

  @override
  String trainingWith(String trainer) {
    return 'With $trainer';
  }

  @override
  String trainingLeftToBook(int left, int count) {
    return '$left of $count sessions left to book';
  }

  @override
  String trainingUsedBooked(int used, int booked) {
    return '$used used · $booked booked';
  }

  @override
  String get trainingStatusUpcoming => 'Starts soon';

  @override
  String get trainingStatusActive => 'Active';

  @override
  String get trainingStatusUsedUp => 'Used up';

  @override
  String get trainingStatusExpired => 'Ended';

  @override
  String trainingOwes(String amount) {
    return '$amount still owed';
  }

  @override
  String get trainingAsk => 'Ask for a session';

  @override
  String trainingAskTitle(String trainer) {
    return 'Ask $trainer for a session';
  }

  @override
  String get trainingAskLength => 'How long';

  @override
  String trainingMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get trainingAskDay => 'Day';

  @override
  String get trainingAskTime => 'Time';

  @override
  String trainingNoFreeTime(String trainer) {
    return '$trainer has no free time that day. Try another day.';
  }

  @override
  String get trainingPickTime => 'Choose a time';

  @override
  String trainingAskSend(String day, String time) {
    return 'Ask for $day, $time';
  }

  @override
  String trainingAsked(String trainer) {
    return 'Asked. $trainer will confirm or decline it.';
  }

  @override
  String get trainingSessionsTitle => 'Sessions';

  @override
  String get trainingNoSessions => 'No sessions yet.';

  @override
  String get sessionRequested => 'Waiting for the trainer';

  @override
  String get sessionBooked => 'Booked';

  @override
  String get sessionDone => 'Done';

  @override
  String get sessionNoShow => 'Missed';

  @override
  String get sessionDeclined => 'Declined';

  @override
  String sessionWhen(String day, String time, int minutes) {
    return '$day · $time · $minutes min';
  }

  @override
  String get sessionCancelTitle => 'Cancel this session?';

  @override
  String get sessionCancelConfirm => 'Cancel session';

  @override
  String get sessionKeep => 'Keep it';

  @override
  String get sessionCancelled => 'Session cancelled.';

  @override
  String trainingPackageSummary(int sessions, int days) {
    return '$sessions sessions · use within $days days';
  }

  @override
  String trainingPerSession(String price) {
    return '$price a session';
  }

  @override
  String get trainingPickBranch => 'Branch';

  @override
  String get trainingPickTrainer => 'Trainer';

  @override
  String get trainingNoTrainers => 'No trainer at this branch yet.';

  @override
  String get trainingBuyAtDesk =>
      'This gym doesn\'t take payments in the app yet. Buy training at the front desk.';

  @override
  String get trainingStartsWhenPaid => 'Your training starts the day you pay.';

  @override
  String get topicTraining => 'Personal training';

  @override
  String get topicTrainingHint =>
      'Sessions booked, declined or cancelled, reminders, and goals reached';

  @override
  String get classesTitle => 'Group classes';

  @override
  String get classesTimetableHint =>
      'Book a place in a class in the next two weeks.';

  @override
  String get classesNone => 'No classes in the next two weeks.';

  @override
  String classPlacesLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places left',
      one: '1 place left',
    );
    return '$_temp0';
  }

  @override
  String get classFull => 'Full';

  @override
  String classWaitingCount(int count) {
    return '$count waiting';
  }

  @override
  String get classBook => 'Book a place';

  @override
  String get classJoinWaitlist => 'Join the waiting list';

  @override
  String classUsesPass(String pass) {
    return 'Uses your $pass pass';
  }

  @override
  String get classYouAreBooked => 'You\'re booked';

  @override
  String get classYouAreWaiting => 'You\'re on the waiting list';

  @override
  String get classYouCame => 'You came';

  @override
  String get classGiveUp => 'Give up your place';

  @override
  String get classLeaveWaitlist => 'Leave the waiting list';

  @override
  String get classGiveUpTitle => 'Give up your place?';

  @override
  String get classLeaveTitle => 'Leave the waiting list?';

  @override
  String get classBooked => 'Your place is booked.';

  @override
  String get classWaiting =>
      'You\'re on the waiting list. We\'ll let you know if a place frees up.';

  @override
  String get classGivenUp => 'Your place is given up.';

  @override
  String get classLeftWaitlist => 'You left the waiting list.';

  @override
  String visitsHeld(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count held for booked classes',
      one: '1 held for a booked class',
    );
    return '$_temp0';
  }

  @override
  String get topicClasses => 'Group classes';

  @override
  String get topicClassesHint =>
      'A place from the waiting list, classes moved or cancelled, reminders and class passes';

  @override
  String get classPassesTitle => 'Class passes';

  @override
  String get classPassBuy => 'Buy a class pass';

  @override
  String get classPassNoneBody => 'Book classes your plan doesn\'t include.';

  @override
  String get classPassShopSubtitle =>
      'Classes to book within so many days, at the branch you choose.';

  @override
  String classPassSummary(int classes, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      classes,
      locale: localeName,
      other: '$classes classes',
      one: '1 class',
    );
    return '$_temp0 · use within $days days';
  }

  @override
  String classPassPerClass(String price) {
    return '$price a class';
  }

  @override
  String classPassOnly(String classes) {
    return 'Only $classes';
  }

  @override
  String get classPassEveryClass => 'Every class';

  @override
  String get classPassBuyAtDesk =>
      'This gym doesn\'t take payments in the app yet. Buy a class pass at the front desk.';

  @override
  String get classPassStartsWhenPaid => 'Your pass starts the day you pay.';

  @override
  String classPassLeftToBook(int left, int count) {
    return '$left of $count classes left to book';
  }

  @override
  String classPassBooked(int count) {
    return '$count booked';
  }

  @override
  String get promoYourCodes => 'Your codes';

  @override
  String promoOff(String discount) {
    return '$discount off';
  }

  @override
  String promoUntil(String date) {
    return 'until $date';
  }

  @override
  String get progressTitle => 'Progress';

  @override
  String get progressCardEmpty =>
      'Track your weight, waist and more, and set goals.';

  @override
  String get progressRecord => 'Record measurements';

  @override
  String get progressDay => 'Day';

  @override
  String get progressNote => 'Note (optional)';

  @override
  String get progressSave => 'Save';

  @override
  String get progressSaved => 'Measurements recorded.';

  @override
  String get progressMore => 'More measures';

  @override
  String get progressGoals => 'Goals';

  @override
  String get progressSetGoal => 'Set a goal';

  @override
  String get progressStopGoal => 'Stop the goal';

  @override
  String get progressStopGoalTitle => 'Stop following this goal?';

  @override
  String get progressGoalStopped => 'Goal stopped.';

  @override
  String get progressGoalSet => 'Goal set.';

  @override
  String progressGoalBy(String date) {
    return 'by $date';
  }

  @override
  String progressGoalSetBy(String name) {
    return 'Set by $name';
  }

  @override
  String get progressGoalActive => 'On the way';

  @override
  String get progressGoalReached => 'Goal reached';

  @override
  String get progressGoalMissed => 'Missed';

  @override
  String get progressGoalStatusStopped => 'Stopped';

  @override
  String get progressGoalMeasure => 'Measure';

  @override
  String get progressGoalTarget => 'Target';

  @override
  String get progressGoalByOptional => 'By a day (optional)';

  @override
  String get progressGoalNoDay => 'No day';

  @override
  String get progressGoalNeedsMeasurement =>
      'Record a measurement first: a goal starts from it.';

  @override
  String get progressMeasurements => 'Measurements';

  @override
  String get progressNoMeasurements => 'No measurements yet.';

  @override
  String progressRecordedBy(String name) {
    return 'Recorded by $name';
  }

  @override
  String get progressDelete => 'Delete';

  @override
  String get progressDeleteTitle => 'Delete this measurement?';

  @override
  String get progressDeleted => 'Measurement deleted.';

  @override
  String get deskRaiseInvoice => 'Raise invoice';

  @override
  String deskInvoiceFor(String name) {
    return 'Invoice to $name';
  }

  @override
  String get deskInvoiceBody =>
      'For anything besides plans: a locker, a towel, a lost key. The member is told, and pays here or in the app.';

  @override
  String get deskInvoicePriceList => 'From the price list';

  @override
  String get deskInvoiceSomethingElse => 'Something else';

  @override
  String get deskInvoiceLineFor => 'What it is for';

  @override
  String get deskInvoiceLinePrice => 'Price each';

  @override
  String get deskInvoiceMore => 'One more';

  @override
  String get deskInvoiceFewer => 'One fewer';

  @override
  String get deskInvoiceRemoveLine => 'Remove';

  @override
  String get deskInvoiceNoDueDate => 'No due date';

  @override
  String get deskInvoiceNoteHelp => 'Shown to the member with the invoice';

  @override
  String deskInvoiceRaised(String number, String total) {
    return 'Invoice $number raised for $total.';
  }

  @override
  String get deskInvoiceLineMissing =>
      'Say what each line is for, and its price.';

  @override
  String get deskInvoiceNone => 'No invoices yet.';

  @override
  String get deskInvoicesNoneHere => 'No invoices here.';

  @override
  String get deskCancelInvoice => 'Cancel invoice';

  @override
  String deskCancelInvoiceTitle(String number) {
    return 'Cancel invoice $number?';
  }

  @override
  String get deskCancelInvoiceBody =>
      'Nothing more is owed on it, and the member no longer sees it as due.';

  @override
  String get deskInvoiceCancelled => 'The invoice is cancelled.';

  @override
  String numbersOverdueInvoices(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count overdue invoices',
      one: '1 overdue invoice',
    );
    return '$_temp0';
  }

  @override
  String get numbersSeeInvoices => 'See invoices';

  @override
  String receiptShopSale(String number) {
    return 'Shop sale $number';
  }

  @override
  String deskClassPlaces(int booked, int capacity) {
    return '$booked of $capacity booked';
  }

  @override
  String deskClassCameCount(int came, int booked) {
    return '$came of $booked came';
  }

  @override
  String get deskClassNoTrainer => 'No trainer yet';

  @override
  String get deskClassesNoneThisDay => 'No classes at this branch this day.';

  @override
  String get deskClassTitle => 'Group class';

  @override
  String get deskClassMembers => 'Members booked';

  @override
  String get deskClassNobody => 'Nobody booked yet.';

  @override
  String get deskClassWaitingList => 'Waiting list';

  @override
  String get deskClassInTheApp => 'Booked in the app';

  @override
  String get deskClassMarkHint =>
      'Who came can be marked once the class has started.';

  @override
  String get deskClassCame => 'Came';

  @override
  String get deskClassNoShow => 'No-show';

  @override
  String get deskClassNotMarked => 'Not marked';

  @override
  String get deskClassMarkRest => 'Mark the rest no-show';

  @override
  String get deskClassBookMember => 'Book a member';

  @override
  String deskClassBookTitle(String name) {
    return 'Book a member: $name';
  }

  @override
  String get deskClassBookBody =>
      'Their plan or a class pass has to include it.';

  @override
  String get deskClassBookFull =>
      'It is full. They join the waiting list, and get a place if one frees up.';

  @override
  String get deskClassBook => 'Book';

  @override
  String get deskClassAlreadyIn => 'Already in this class';

  @override
  String deskClassMemberBooked(String name) {
    return '$name is booked.';
  }

  @override
  String deskClassMemberWaiting(String name) {
    return '$name is on the waiting list.';
  }

  @override
  String get deskClassGiveUp => 'Give up the place';

  @override
  String deskClassGiveUpTitle(String name) {
    return 'Give up $name\'s place?';
  }

  @override
  String get deskClassGiveUpBody =>
      'It opens for another member. The first one waiting gets it.';

  @override
  String get deskClassTakeOffList => 'Take off the list';

  @override
  String deskClassTakeOffTitle(String name) {
    return 'Take $name off the waiting list?';
  }

  @override
  String get deskClassTakeOffBody =>
      'They no longer get a place if one frees up.';

  @override
  String deskClassGivenUp(String name) {
    return '$name\'s place is given up.';
  }

  @override
  String deskClassPassedOn(String name, String next) {
    return '$name\'s place goes to $next.';
  }

  @override
  String deskClassTakenOff(String name) {
    return '$name is off the waiting list.';
  }

  @override
  String get deskCancelClass => 'Cancel class';

  @override
  String get deskCancelClassTitle => 'Cancel this class?';

  @override
  String get deskCancelClassBody =>
      'Everyone booked or waiting is told. A cancelled class can\'t be put back.';

  @override
  String get deskClassCancelled => 'The class is cancelled.';

  @override
  String deskClassCancelledBecause(String reason) {
    return 'Cancelled: $reason';
  }

  @override
  String get deskOpenClass => 'Open the class';

  @override
  String get deskTopicClasses => 'Classes left without a trainer';

  @override
  String get deskSellClassPass => 'Sell class pass';

  @override
  String deskSellClassPassTitle(String name) {
    return 'A class pass for $name';
  }

  @override
  String get deskSellClassPassBody =>
      'Group classes their plan doesn\'t include. Payment comes next.';

  @override
  String get deskNoClassPasses =>
      'No class passes are on sale at this branch. Add one in the staff panel.';

  @override
  String get deskClassPass => 'Class pass';

  @override
  String get deskClassPassCovers => 'Covers';

  @override
  String get deskClassPassLeft => 'Classes left to book';

  @override
  String get deskClassPassUse => 'Used and booked';

  @override
  String get deskClassPassRuns => 'Runs';

  @override
  String get deskCancelClassPass => 'Cancel class pass';

  @override
  String get deskCancelClassPassBody =>
      'It books no more classes and owes nothing. Places already booked stay. Any refund is made in the staff panel.';

  @override
  String get deskClassPassCancelled => 'The class pass is cancelled.';

  @override
  String get deskMembersTraining => 'Members\' training';

  @override
  String get deskMembersTrainingNone =>
      'Nobody has training running. Sell it from a member\'s page.';

  @override
  String get deskSessionsAsked => 'Asked for in the app';

  @override
  String get deskSessionsToMark => 'Still to mark, from the last two weeks';

  @override
  String get deskSessionsNoneThisDay => 'No sessions this day.';

  @override
  String get deskSessionMarkDone => 'Mark done';

  @override
  String get deskSessionMarkNoShow => 'Mark no-show';

  @override
  String deskSessionDoneTitle(String name) {
    return 'Mark $name\'s session done?';
  }

  @override
  String deskSessionNoShowTitle(String name) {
    return 'Mark $name a no-show?';
  }

  @override
  String get deskSessionMarkBody =>
      'It uses one of their sessions, and can\'t be changed afterwards.';

  @override
  String get deskSessionMarkedDone => 'Marked done.';

  @override
  String get deskSessionMarkedNoShow => 'Marked no-show.';

  @override
  String get deskSessionConfirm => 'Confirm';

  @override
  String get deskSessionConfirmed => 'Session confirmed. The member is told.';

  @override
  String get deskSessionDecline => 'Decline';

  @override
  String deskSessionDeclineTitle(String name) {
    return 'Decline $name\'s session?';
  }

  @override
  String deskSessionDeclineBody(String trainer) {
    return 'The member is told $trainer can\'t take it, and asks for another time.';
  }

  @override
  String get deskSessionWasDeclined => 'Session declined. The member is told.';

  @override
  String get deskSessionCancelBody =>
      'The session goes back to their training, and the member is told.';

  @override
  String deskWithTrainer(String trainer) {
    return 'with $trainer';
  }

  @override
  String get deskSessionsLeft => 'Sessions left to book';

  @override
  String get deskBookSession => 'Book a session';

  @override
  String deskBookSessionTitle(String name, String trainer) {
    return 'A session for $name with $trainer';
  }

  @override
  String get deskBookOtherDay => 'Another day';

  @override
  String get deskSessionNote =>
      'A note for the trainer, such as what to work on';

  @override
  String deskBookSessionAt(String day, String time) {
    return 'Book $day, $time';
  }

  @override
  String deskSessionBookedFor(String day, String time) {
    return 'Session booked for $day, $time. The member is told.';
  }

  @override
  String get deskSellTraining => 'Sell training';

  @override
  String deskSellTrainingTitle(String name) {
    return 'Personal training for $name';
  }

  @override
  String get deskSellTrainingBody =>
      'Sessions with a trainer of this branch. Payment comes next.';

  @override
  String get deskNoTrainingPackages =>
      'No training is on sale at this branch. Add a package in the staff panel.';

  @override
  String get deskTrainingPackage => 'Package';

  @override
  String get deskPickTrainer => 'Pick a trainer';

  @override
  String get deskTrainersKnownHere =>
      'Trainers who have training or classes at this branch. An owner or manager sees the others too.';

  @override
  String get deskCancelTraining => 'Cancel training';

  @override
  String get deskCancelTrainingBody =>
      'Nothing more is owed on it and no more sessions are booked. Sessions already booked stay. Any refund is made in the staff panel.';

  @override
  String get deskTrainingCancelled => 'Training cancelled.';

  @override
  String get deskOpenTraining => 'Open the training';

  @override
  String get deskTopicOffers => 'Scheduled offers given';

  @override
  String get deskTrainerHours => 'Trainer hours';

  @override
  String get deskMyHours => 'My hours';

  @override
  String get deskMyHoursNone =>
      'Your hours show here once you have training or a class at this branch.';

  @override
  String get deskHoursWeek => 'Every week';

  @override
  String get deskHoursAlways => 'Whenever the branch is open';

  @override
  String get deskHoursOff => 'Off';

  @override
  String get deskSetHours => 'Set hours';

  @override
  String deskSetHoursTitle(String name) {
    return '$name\'s hours';
  }

  @override
  String get deskSetHoursBody =>
      'Sessions are booked only in these hours. Leave every day empty to let them be booked whenever the branch is open.';

  @override
  String get deskHoursAdd => 'Add hours';

  @override
  String get deskHoursRemove => 'Remove these hours';

  @override
  String get deskHoursFrom => 'From';

  @override
  String get deskHoursTo => 'To';

  @override
  String get deskHoursSave => 'Save hours';

  @override
  String deskHoursSaved(String name) {
    return 'Hours saved for $name.';
  }

  @override
  String get deskTimeOffAhead => 'Time off ahead';

  @override
  String get deskTimeOffNone => 'No time off ahead.';

  @override
  String get deskTimeOffAdd => 'Add time off';

  @override
  String deskTimeOffTitle(String name) {
    return 'Time off for $name';
  }

  @override
  String get deskTimeOffBody =>
      'Sessions booked or asked for on these days are cancelled, and the members are told. Classes are left without a trainer.';

  @override
  String get deskTimeOffFirstDay => 'First day';

  @override
  String get deskTimeOffLastDay => 'Last day';

  @override
  String get deskTimeOffReason => 'Why, such as a holiday (if you like)';

  @override
  String deskTimeOffSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessions on those days will be cancelled.',
      one: '1 session on those days will be cancelled.',
      zero: 'No sessions are booked on those days.',
    );
    return '$_temp0';
  }

  @override
  String deskTimeOffAdded(String name) {
    return 'Time off added for $name.';
  }

  @override
  String deskTimeOffAddedCancelled(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Time off added for $name. $count sessions are cancelled.',
      one: 'Time off added for $name. 1 session is cancelled.',
    );
    return '$_temp0';
  }

  @override
  String get deskTimeOffRemove => 'Remove time off';

  @override
  String get deskTimeOffRemoveBody =>
      'The days become working days again. Sessions cancelled for them stay cancelled.';

  @override
  String get deskTimeOffRemoved => 'Time off removed.';

  @override
  String get leadsTitle => 'Leads';

  @override
  String get leadAdd => 'Add lead';

  @override
  String get leadAddBody =>
      'Someone who asked about joining. If their phone already has a lead, this is added to it.';

  @override
  String get leadAdded => 'Lead added.';

  @override
  String leadAskedAgain(String name) {
    return '$name already had a lead with this phone. It was added to their history.';
  }

  @override
  String leadAskedElsewhere(String name) {
    return '$name already has a lead at another branch. It was added to their history there.';
  }

  @override
  String get leadsDue => 'Today';

  @override
  String get leadsOpen => 'Open';

  @override
  String get leadsNone => 'No leads here.';

  @override
  String get leadsNoneDue => 'No leads to follow up today.';

  @override
  String get leadStatusNew => 'New';

  @override
  String get leadStatusContacted => 'Contacted';

  @override
  String get leadStatusTrial => 'On trial';

  @override
  String get leadStatusJoined => 'Joined';

  @override
  String get leadStatusLost => 'Lost';

  @override
  String get leadSource => 'Where they came from';

  @override
  String get leadSourceDesk => 'At the desk';

  @override
  String get leadSourcePhoneCall => 'Phone call';

  @override
  String get leadSourceSocialMedia => 'Social media';

  @override
  String get leadSourceReferral => 'Referred by someone';

  @override
  String get leadSourceOther => 'Other';

  @override
  String get leadSourceOnlineForm => 'Online sign-up';

  @override
  String get leadKindCall => 'Call';

  @override
  String get leadKindVisit => 'Visit';

  @override
  String get leadKindNote => 'Note';

  @override
  String get leadKindSms => 'Text message';

  @override
  String get leadKindSignedUp => 'Signed up online';

  @override
  String get leadKindTrial => 'Trial started';

  @override
  String get leadKindReopened => 'Reopened';

  @override
  String get leadBranchUnsure => 'Not sure yet';

  @override
  String get leadInterest => 'What they want';

  @override
  String get leadInterestHint =>
      'A monthly plan, mornings; asked about group classes.';

  @override
  String get leadFollowUp => 'Follow-up';

  @override
  String get leadFollowUpOn => 'Follow up on';

  @override
  String leadFollowUpDay(String day) {
    return 'Follow up on $day';
  }

  @override
  String get leadNoDay => 'No day set';

  @override
  String get leadAssignedTo => 'Assigned to';

  @override
  String leadAssignedToName(String name) {
    return 'Assigned to $name';
  }

  @override
  String get leadNobody => 'Nobody';

  @override
  String get leadAddedOn => 'Added';

  @override
  String leadDayBy(String day, String name) {
    return '$day by $name';
  }

  @override
  String get leadSentBy => 'Sent by';

  @override
  String get leadWhyLost => 'Why they were lost';

  @override
  String get leadLog => 'Log a call or note';

  @override
  String leadLogBody(String name) {
    return 'What $name said, and when to follow up next.';
  }

  @override
  String get leadLogWhat => 'What happened';

  @override
  String leadLogDayStays(String day) {
    return 'Leave it empty to keep $day.';
  }

  @override
  String get leadLogSave => 'Log it';

  @override
  String get leadLogged => 'Logged.';

  @override
  String get leadFollowUpBody =>
      'Who follows this lead up, and on which day. Leave the day empty for none.';

  @override
  String get leadFollowUpDayBody =>
      'The day to follow this lead up. Leave it empty for none.';

  @override
  String get leadFollowUpSave => 'Save follow-up';

  @override
  String get leadFollowUpSaved => 'Follow-up saved.';

  @override
  String get leadChange => 'Change details';

  @override
  String get leadChangeBody =>
      'The phone number stays: another number is another lead.';

  @override
  String get leadChanged => 'Lead changed.';

  @override
  String get leadStartTrial => 'Start trial';

  @override
  String leadStartTrialTitle(String name) {
    return 'A free trial for $name';
  }

  @override
  String leadStartTrialBody(String name) {
    return 'Registers $name as a member with a free membership from today, so the desk and the door let them in. One trial for each phone number.';
  }

  @override
  String leadOnTrialNow(String name, String branch) {
    return '$name is on trial from today at $branch.';
  }

  @override
  String get leadSellPlan => 'Register and sell a plan';

  @override
  String get leadMarkLost => 'Mark lost';

  @override
  String leadLostTitle(String name) {
    return 'Mark $name lost?';
  }

  @override
  String get leadLostBody =>
      'They won\'t join, so nobody follows them up. You can reopen the lead later.';

  @override
  String get leadLostReason => 'Why they won\'t join';

  @override
  String get leadKeep => 'Keep following up';

  @override
  String get leadMarkedLost => 'Lead marked lost.';

  @override
  String get leadReopen => 'Reopen';

  @override
  String get leadReopened => 'Lead reopened.';

  @override
  String get leadHistory => 'History';

  @override
  String get leadHistoryNone => 'Nothing logged yet.';

  @override
  String get leadOpen => 'Open the lead';

  @override
  String get deskTopicLeads => 'Online sign-ups';

  @override
  String get numbersTrials => 'Trials';

  @override
  String get numbersJoined => 'Joined';

  @override
  String get numbersShareJoined => 'Of the new ones, joined';

  @override
  String get numbersSeeLeads => 'See the leads';

  @override
  String get cashFloat => 'Opening float';

  @override
  String get cashTaken => 'Cash taken';

  @override
  String get cashPaidOut => 'Paid out';

  @override
  String get cashHandedOver => 'Handed over';

  @override
  String cashCountParts(String float, String paidOut, String handedOver) {
    return 'Float $float, paid out $paidOut, handed over $handedOver';
  }

  @override
  String cashDrawerHolds(String branch, String amount) {
    return 'Your drawer at $branch should hold $amount now.';
  }

  @override
  String get cashMoreThanHeld =>
      'This is more than that; the count will show it short.';

  @override
  String get cashPay => 'Pay from the drawer';

  @override
  String cashPayBody(String branch) {
    return 'Cash you paid today from your own drawer at $branch. It comes off your next cash count.';
  }

  @override
  String get cashPayFor => 'What it was for';

  @override
  String get cashNoCategories =>
      'The gym has no expense categories. An owner or accountant adds them in the staff panel.';

  @override
  String get cashPayee => 'Paid to (optional)';

  @override
  String get cashNoteOptional => 'Note (optional)';

  @override
  String get cashReceiptPhoto => 'Photo of the receipt (optional)';

  @override
  String get cashSlipPhoto => 'Photo of the deposit slip (optional)';

  @override
  String get cashPhotoAdded => 'Photo added';

  @override
  String get cashRecordExpense => 'Record expense';

  @override
  String cashExpenseRecorded(String amount) {
    return 'Expense recorded: $amount.';
  }

  @override
  String get cashHandOver => 'Hand over cash';

  @override
  String cashHandOverBody(String branch) {
    return 'Cash out of your drawer at $branch, handed to an owner, manager or accountant, or banked. It comes off your next cash count.';
  }

  @override
  String get cashHandOverTo => 'Where it goes';

  @override
  String get cashToAPerson => 'A person';

  @override
  String get cashToTheBank => 'The bank';

  @override
  String get cashHandedTo => 'Handed to';

  @override
  String get cashRecipientsKnown =>
      'People handed cash before show here. For someone new, make the first handover in the staff panel.';

  @override
  String get cashNobodyToHandTo =>
      'There is no other owner, manager or accountant to hand it to.';

  @override
  String get cashBankReference => 'Bank reference';

  @override
  String get cashHandOverSave => 'Hand over';

  @override
  String get cashBankSave => 'Record deposit';

  @override
  String cashHandOverDone(String amount, String name) {
    return 'Handed over: $amount. $name is asked to confirm.';
  }

  @override
  String cashBankDone(String amount) {
    return 'Banked: $amount.';
  }

  @override
  String get cashHandovers => 'Handovers';

  @override
  String get cashHandoversNone => 'No handovers here.';

  @override
  String cashToConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count handovers wait for you to confirm',
      one: '1 handover waits for you to confirm',
    );
    return '$_temp0';
  }

  @override
  String get cashWaiting => 'Not confirmed yet';

  @override
  String get cashLate => 'Not confirmed within a day';

  @override
  String get cashConfirmedStatus => 'Confirmed';

  @override
  String get cashBankedStatus => 'Banked';

  @override
  String get cashGivenBy => 'From';

  @override
  String get cashWhen => 'When';

  @override
  String get cashInACount => 'In a closed count';

  @override
  String get cashYes => 'Yes';

  @override
  String get cashConfirmGotIt => 'Confirm I got it';

  @override
  String cashConfirmTitle(String amount, String name) {
    return 'Got $amount from $name?';
  }

  @override
  String get cashConfirmBody => 'It can\'t be taken back once confirmed.';

  @override
  String get cashConfirmed => 'Confirmed.';

  @override
  String get cashCancelHandover => 'Cancel handover';

  @override
  String get cashCancelTitle => 'Cancel this handover?';

  @override
  String get cashCancelBody =>
      'It no longer comes off the cash count. The money log keeps it, flagged.';

  @override
  String get cashCancelled => 'Handover cancelled.';

  @override
  String get cashViewSlip => 'View slip';

  @override
  String get cashOpenHandover => 'Open the handover';

  @override
  String get cashSpent => 'Cash spent';

  @override
  String get cashSpentNone => 'No cash spent yet.';

  @override
  String get cashFromDrawer => 'From the drawer';

  @override
  String cashPaidTo(String name) {
    return 'Paid to $name';
  }

  @override
  String get cashViewReceipt => 'View receipt';

  @override
  String get cashVoid => 'Void';

  @override
  String get cashVoidTitle => 'Void this expense?';

  @override
  String get cashVoidBody => 'It stays listed, but no longer counts.';

  @override
  String get cashVoidReason => 'Why it is voided';

  @override
  String get cashVoidDone => 'Expense voided.';

  @override
  String cashVoided(String reason) {
    return 'Voided: $reason';
  }

  @override
  String get deskTopicCash => 'Cash handed to you';

  @override
  String get shopTitle => 'Shop';

  @override
  String get shopSales => 'Sales';

  @override
  String get shopStock => 'Stock';

  @override
  String get shopSell => 'Sell products';

  @override
  String shopSellBody(String branch) {
    return 'Products from the shop, to a member or a walk-in. The stock at $branch goes down.';
  }

  @override
  String shopSellToBody(String name, String branch) {
    return 'Products from the shop for $name. The stock at $branch goes down.';
  }

  @override
  String shopLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count left',
      zero: 'none left',
    );
    return '$_temp0';
  }

  @override
  String get shopNoProducts =>
      'No products yet. An owner adds what the desk sells in the staff panel.';

  @override
  String get shopBuyer => 'Who buys';

  @override
  String get shopWalkIn => 'Walk-in';

  @override
  String get shopChooseMember => 'Choose a member';

  @override
  String get shopHowPaid => 'How it is paid';

  @override
  String get shopPayLater => 'On an invoice, to pay later';

  @override
  String shopSold(String sale, String total) {
    return 'Sale $sale of $total recorded.';
  }

  @override
  String shopSoldLater(String sale, String total, String name) {
    return 'Sale $sale of $total recorded. It is on an invoice for $name to pay later.';
  }

  @override
  String shopSaleTitle(String sale) {
    return 'Sale $sale';
  }

  @override
  String get shopWalkIns => 'Walk-ins';

  @override
  String get shopVoided => 'Voided';

  @override
  String get shopSalesNone => 'No shop sales here.';

  @override
  String shopOnInvoice(String number) {
    return 'On invoice $number';
  }

  @override
  String get shopSoldTo => 'Sold to';

  @override
  String get shopSoldBy => 'Sold by';

  @override
  String get shopSoldOn => 'Sold on';

  @override
  String get shopVoid => 'Void sale';

  @override
  String shopVoidTitle(String sale) {
    return 'Void sale $sale?';
  }

  @override
  String get shopVoidPaidBody =>
      'Its payment is voided and the products go back into stock.';

  @override
  String get shopVoidLaterBody =>
      'Its invoice is cancelled and the products go back into stock. Only while nothing is paid on the invoice.';

  @override
  String get shopVoidDone => 'Sale voided. The products are back in stock.';

  @override
  String get shopRunningLow => 'Running low';

  @override
  String get shopNothingLow => 'No product is running low.';

  @override
  String get shopReceive => 'Receive delivery';

  @override
  String shopReceiveBody(String branch) {
    return 'How many came of each product at $branch. Its stock there goes up by that.';
  }

  @override
  String get shopReceiveNote => 'Supplier, invoice number (optional)';

  @override
  String get shopReceiveNothing =>
      'Add at least one product and how many came.';

  @override
  String shopReceived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delivery of $count products received.',
      one: 'Delivery of 1 product received.',
    );
    return '$_temp0';
  }

  @override
  String get shopCount => 'Count';

  @override
  String shopCountTitle(String product) {
    return 'Count $product';
  }

  @override
  String shopCountBody(String branch, String expected) {
    return 'How many are on the shelf at $branch. The difference from the $expected expected is recorded, and in the money log; a shortfall is flagged.';
  }

  @override
  String get shopCountInvalid => 'Enter how many there are, such as 12.';

  @override
  String shopCountShort(int count) {
    return '$count missing';
  }

  @override
  String shopCountOver(int count) {
    return '$count more than expected';
  }

  @override
  String shopCountDone(int count, String difference) {
    return 'Counted $count · $difference';
  }

  @override
  String get numbersShop => 'Of that, taken at the shop';

  @override
  String get numbersLowStock => 'Products running low';

  @override
  String get numbersSeeShop => 'See the shop';

  @override
  String get paymentMethodMoved => 'Moved between plans';

  @override
  String planChangedTo(String plan) {
    return 'Changed to $plan';
  }

  @override
  String planChangedFrom(String plan) {
    return 'Changed from $plan';
  }

  @override
  String planUnusedOff(String amount) {
    return 'You didn\'t use $amount of it, so that was taken off.';
  }

  @override
  String planGiveBack(String amount) {
    return 'The gym will give you back $amount.';
  }

  @override
  String receiptMovedOff(String plan) {
    return '$plan: moved to your new plan';
  }

  @override
  String receiptMovedOnto(String plan) {
    return '$plan: moved from your last plan';
  }

  @override
  String get deskChangePlan => 'Change plan';

  @override
  String deskChangePlanTitle(String name) {
    return 'Change $name\'s plan';
  }

  @override
  String deskChangePlanBody(String plan, String date) {
    return 'From $plan, until $date. What they paid and didn\'t use comes off the new plan\'s price.';
  }

  @override
  String get deskNewPlan => 'New plan';

  @override
  String get deskChangeNone => 'There is no other plan on sale to change to.';

  @override
  String get deskChangeComesTo => 'What it comes to';

  @override
  String deskChangeUnused(String plan) {
    return '$plan not used';
  }

  @override
  String deskChangeUnusedDays(int left, int days) {
    return '$left of $days days';
  }

  @override
  String deskChangeUnusedVisits(int left, int visits) {
    return '$left of $visits visits';
  }

  @override
  String get deskChangeCredit => 'Already paid, off the price';

  @override
  String get deskChangeToPay => 'To pay';

  @override
  String get deskChangeToGiveBack => 'To give back';

  @override
  String deskChangeStillOwed(String plan) {
    return 'Still owed on $plan, for the part used';
  }

  @override
  String deskChangeQueued(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Their $count next memberships move to start after it.',
      one: 'Their next membership moves to start after it.',
    );
    return '$_temp0';
  }

  @override
  String get deskChangePlacesLost =>
      'Not in the new plan, so these places are cancelled:';

  @override
  String get deskChangeNeedsManager =>
      'An owner or manager has to make this change, because it leaves money to give back.';

  @override
  String deskChangeDone(String plan, String date) {
    return 'Changed to $plan, until $date.';
  }

  @override
  String deskChangeUnusedValue(String amount) {
    return 'Not used: $amount';
  }

  @override
  String deskLeftToGiveBack(String amount) {
    return '$amount left to give back';
  }

  @override
  String get deskGiveBack => 'Give money back';

  @override
  String deskGiveBackTitle(String name) {
    return 'Give $name money back';
  }

  @override
  String deskGiveBackBody(String plan) {
    return 'Paid for $plan, not used, and more than the new plan costs. Record it here once you have given it. Cash comes off your drawer.';
  }

  @override
  String get deskGiveBackHow => 'How it is given';

  @override
  String get deskGiveBackSave => 'Record it';

  @override
  String deskGivenBack(String amount, String receipt) {
    return '$amount given back · receipt $receipt';
  }

  @override
  String get partsTitle => 'Paid in parts';

  @override
  String get partPaid => 'Paid';

  @override
  String get partLate => 'Late';

  @override
  String get partDueToday => 'Due today';

  @override
  String get partUpcoming => 'Not due yet';

  @override
  String partLeft(String amount) {
    return '$amount left';
  }

  @override
  String partNextFor(String name) {
    return 'Next part for $name';
  }

  @override
  String partLateFor(String name) {
    return 'Late part for $name';
  }

  @override
  String get partsDueNow => 'Due now';

  @override
  String partsInAll(String amount) {
    return '$amount in all';
  }

  @override
  String payDueNow(String amount) {
    return 'Pay $amount now';
  }

  @override
  String payAllOfIt(String amount) {
    return 'Pay all of it: $amount';
  }

  @override
  String get deskAgreeParts => 'Agree parts';

  @override
  String get deskChangeParts => 'Change parts';

  @override
  String deskAgreePartsTitle(String name) {
    return '$name pays in parts';
  }

  @override
  String deskAgreePartsBody(String sale, String owed) {
    return 'Still owed for $sale: $owed. The member is told, and reminded before and after each date.';
  }

  @override
  String deskPartsLimit(int count, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'You can agree $count parts at most, the last within $days days.',
      one: 'You can agree 1 part at most, within $days days.',
    );
    return '$_temp0';
  }

  @override
  String get deskPartsNotYours => 'Only owners and managers agree parts here.';

  @override
  String get deskPartsReplace => 'These parts replace the ones agreed before.';

  @override
  String get deskPartsHowMany => 'How many parts';

  @override
  String deskPartNumber(int number) {
    return 'Part $number';
  }

  @override
  String get deskPartsEven => 'The parts add up to what is owed.';

  @override
  String deskPartsUnder(String amount) {
    return '$amount still to share out.';
  }

  @override
  String deskPartsOver(String amount) {
    return '$amount more than is owed.';
  }

  @override
  String get deskPartsFill => 'Fill in every amount.';

  @override
  String get deskPartsNoteHelp =>
      'For staff; the member isn\'t shown it in the app.';

  @override
  String get deskPartsSave => 'Agree';

  @override
  String deskPartsAgreed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Agreed: $count parts. The member is told.',
      one: 'Agreed: 1 part. The member is told.',
    );
    return '$_temp0';
  }

  @override
  String deskPartsAgreedBy(String name, String date) {
    return 'Agreed by $name, $date';
  }

  @override
  String get deskEndParts => 'End agreement';

  @override
  String get deskEndPartsTitle => 'End paying in parts?';

  @override
  String get deskEndPartsBody =>
      'What is owed stays owed, with no dates, and the member isn\'t reminded any more.';

  @override
  String get deskEndPartsReason => 'Why it ends';

  @override
  String get deskPartsEnded => 'Agreement ended.';

  @override
  String deskLateWith(String amount, String sale, String date) {
    return 'Late with $amount for $sale, due $date';
  }

  @override
  String deskNextPart(String amount, String date) {
    return 'Next part $amount, due $date';
  }

  @override
  String numbersLateParts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sales with a late part',
      one: '1 sale with a late part',
    );
    return '$_temp0';
  }

  @override
  String get deskPartsLateOwners =>
      'A part is late, so only an owner or manager can agree new dates.';

  @override
  String get referTitle => 'Refer a friend';

  @override
  String get referYouGet => 'You get';

  @override
  String get referFriendGets => 'Your friend gets';

  @override
  String referYouGetWhen(int days) {
    return 'A code, once your friend\'s first plan is paid in full. It is for memberships, training and class passes, and lasts $days days.';
  }

  @override
  String referFriendGetsWhen(int days) {
    return 'A code, when the gym registers them. It is for a membership, and lasts $days days.';
  }

  @override
  String get referYourCode => 'Your invite code';

  @override
  String get referHow =>
      'Share your link, or have your friend give this code at the front desk.';

  @override
  String get referCopyCode => 'Copy the code';

  @override
  String get referCopyLink => 'Copy the link';

  @override
  String get referCopied => 'Copied';

  @override
  String get referShare => 'Share your link';

  @override
  String referShareText(String gym, String link, String code) {
    return 'I train at $gym. Come and join me: $link\nOr give my code at the front desk: $code';
  }

  @override
  String referShareTextOff(
    String gym,
    String discount,
    String link,
    String code,
  ) {
    return 'I train at $gym. Join with my link and get $discount off a membership: $link\nOr give my code at the front desk: $code';
  }

  @override
  String get referYourFriends => 'Your friends';

  @override
  String get referInvited => 'Invited';

  @override
  String get referJoined => 'Joined';

  @override
  String get referEarned => 'Codes earned';

  @override
  String get referSeeCodes => 'See your codes';

  @override
  String referOff(String gym) {
    return '$gym isn\'t giving anything for inviting friends right now.';
  }

  @override
  String get deskInviteCode => 'Invite code';

  @override
  String get deskSentByNobody => 'Nobody';

  @override
  String get deskSentByHelp =>
      'The member who sent them, if one did. Search by invite code, name or phone.';

  @override
  String get deskSentBySearch => 'Invite code, name or phone';

  @override
  String get deskSentByTitle => 'Who sent them?';

  @override
  String deskUseInviteCode(String code) {
    return 'Use the invite code $code';
  }

  @override
  String deskSentByCode(String code) {
    return 'The member with the code $code';
  }

  @override
  String get deskSentByClear => 'Nobody sent them';

  @override
  String get deskFriendsSent => 'Friends they sent';

  @override
  String deskFriendsCounts(int sent, int joined) {
    return '$sent sent, $joined joined';
  }

  @override
  String get deskSetSender => 'Set who sent them';

  @override
  String deskSetSenderBody(String name) {
    return 'The member who told $name about the gym. Set it before their first plan; it can\'t be changed afterwards.';
  }

  @override
  String deskSenderSet(String member, String friend) {
    return '$member sent $friend.';
  }

  @override
  String get deskReferHelp =>
      'They share the link or the code, or a friend names them at the desk.';

  @override
  String get deskProgressWho =>
      'Body measurements and goals, seen only by the member, their trainers, owners and managers.';

  @override
  String get deskProgressSee => 'See their progress';

  @override
  String get deskProgressEmpty =>
      'Nothing measured yet. Goals start from the first measurements.';

  @override
  String get deskProgressNoGoals => 'No goals yet.';

  @override
  String deskProgressRecordHelp(String name) {
    return 'Fill in what was measured for $name; leave the rest empty. A goal reached is marked and the member told.';
  }

  @override
  String get deskProgressGoalHelp =>
      'A target for one measure, from its latest value, by a day if you like. The member is told when a measurement reaches it.';

  @override
  String get deskProgressStopHelp =>
      'The goal is no longer followed. It stays in the member\'s history.';

  @override
  String get deskProgressByMember => 'Recorded by the member';

  @override
  String get deskProgressGoalByMember => 'Set by the member';

  @override
  String get payAtDesk => 'Please pay at the front desk.';

  @override
  String referShareCodeText(String gym, String code) {
    return 'I train at $gym. Come and join me, and give my code at the front desk: $code';
  }

  @override
  String referShareCodeTextOff(String gym, String discount, String code) {
    return 'I train at $gym. Join too and get $discount off a membership: give my code at the front desk: $code';
  }

  @override
  String get referHowCode =>
      'Have your friend give this code at the front desk when they join.';

  @override
  String get referShareCode => 'Share your code';

  @override
  String get numbersInsideNowLately => 'let in a short while ago';

  @override
  String get deskTimeOffAsk =>
      'This gym plans shifts, so an owner or manager approves your time off.';

  @override
  String get deskFewerFeaturesDemo => 'Fewer features (demo)';

  @override
  String cancelFreeUntil(String day, String time) {
    return 'Free to cancel until $day, $time.';
  }

  @override
  String cancelAfterThatCosts(String fee) {
    return 'After that it costs $fee.';
  }

  @override
  String cancelOnceBookedCosts(String fee) {
    return 'Once booked, cancelling costs $fee.';
  }

  @override
  String get cancelNotOnceBooked =>
      'Once booked, it can\'t be cancelled in the app.';

  @override
  String cancelNowCosts(String fee) {
    return 'Cancelling now costs $fee.';
  }

  @override
  String get cancelTooLate =>
      'It is too late to cancel in the app. Call the gym if you can\'t come.';

  @override
  String cancelLateCosts(String fee) {
    return 'Cancelling late costs $fee.';
  }

  @override
  String notComingCosts(String fee) {
    return 'Not coming costs $fee.';
  }

  @override
  String cancelAgreeToFee(String fee) {
    return 'It is too late to cancel free. Cancelling now costs $fee, on an invoice due in 7 days.';
  }

  @override
  String cancelForFee(String fee) {
    return 'Cancel for $fee';
  }

  @override
  String cancelledForFee(String fee) {
    return 'Cancelled. The invoice for $fee is in Payments.';
  }

  @override
  String deskChargeLateFee(String fee) {
    return 'Charge the late cancel fee: $fee';
  }

  @override
  String get deskChargeLateFeeHint =>
      'It is too late for the member to cancel free. They get an invoice for it. Leaving it off is written in the money log.';

  @override
  String deskLateFeeCharged(String fee) {
    return 'They get an invoice for $fee.';
  }

  @override
  String deskLateFeeLeftOff(String fee) {
    return 'The fee of $fee is left off.';
  }

  @override
  String deskClassNoShowFee(String fee) {
    return 'Members marked as not coming are charged up to $fee about an hour later, unless you mark that they came.';
  }

  @override
  String get deskSessionNoShowFee =>
      'They may also be charged a fee for not coming, about an hour later.';

  @override
  String get deskInvoiceByItself => 'by itself';

  @override
  String get shiftsMine => 'My shifts';

  @override
  String get shiftsStaffIn => 'Staff in now';

  @override
  String get clockIn => 'Clock in';

  @override
  String get clockOut => 'Clock out';

  @override
  String clockOutSince(String time) {
    return 'Clock out (in since $time)';
  }

  @override
  String clockInAtSince(String branch, String time) {
    return 'You are in at $branch since $time.';
  }

  @override
  String clockYourShift(String hours, String branch) {
    return 'Your shift: $hours at $branch.';
  }

  @override
  String get clockNoShift =>
      'You have no shift now. Your time still counts, as extra.';

  @override
  String get clockBranch => 'Branch';

  @override
  String get clockCode => 'Code';

  @override
  String get clockCodeHint =>
      'The 4 digits on the screen at the branch. They change every minute.';

  @override
  String clockCodeHintAt(String branch) {
    return 'The 4 digits on the screen at $branch. They change every minute.';
  }

  @override
  String clockedInAt(String time) {
    return 'Clocked in at $time.';
  }

  @override
  String clockedOutAt(String time, String duration) {
    return 'Clocked out at $time, after $duration.';
  }

  @override
  String get clockedOut => 'You are clocked out.';

  @override
  String durationHours(int hours) {
    return '$hours h';
  }

  @override
  String durationHoursMinutes(int hours, int minutes) {
    return '$hours h $minutes min';
  }

  @override
  String get shiftNotInYet => 'Not in yet';

  @override
  String get shiftMissed => 'Missed';

  @override
  String get shiftIn => 'In';

  @override
  String get shiftGoneOut => 'Gone out';

  @override
  String shiftLateBy(String time) {
    return '$time late';
  }

  @override
  String shiftEarlyBy(String time) {
    return 'Left $time early';
  }

  @override
  String shiftCame(String time) {
    return 'In $time';
  }

  @override
  String shiftWent(String time) {
    return 'Out $time';
  }

  @override
  String get shiftChanged => 'Changed for this day';

  @override
  String shiftSwapped(String name) {
    return 'Swapped with $name';
  }

  @override
  String get shiftsToCome => 'To come';

  @override
  String get shiftsPast => 'Past';

  @override
  String shiftsFrom(String day) {
    return 'From $day';
  }

  @override
  String get shiftsNone =>
      'No shifts. They show here once an owner or manager sets your week.';

  @override
  String get shiftsNonePast => 'You had no shifts in the last two months.';

  @override
  String get shiftsNoneFrom => 'No shifts from that day on.';

  @override
  String get hoursTitle => 'Hours worked';

  @override
  String get hoursMonthBefore => 'The month before';

  @override
  String get hoursMonthAfter => 'The month after';

  @override
  String get hoursWorked => 'Worked';

  @override
  String get hoursPlanned => 'Shifts so far';

  @override
  String get hoursExtra => 'Extra, outside shifts';

  @override
  String get hoursLate => 'Late';

  @override
  String get hoursLeftEarly => 'Left early';

  @override
  String get hoursMissed => 'Missed';

  @override
  String hoursShifts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count shifts',
      one: '1 shift',
    );
    return '$_temp0';
  }

  @override
  String hoursTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count times',
      one: '1 time',
    );
    return '$_temp0';
  }

  @override
  String hoursToCheck(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'You forgot to clock out $count times. Tell an owner or manager when you left.',
      one: 'You forgot to clock out once. Tell an owner or manager when you left.',
    );
    return '$_temp0';
  }

  @override
  String get staffInNobody => 'Nobody is clocked in.';

  @override
  String get staffInHeading => 'In now';

  @override
  String get staffInLate => 'Not in yet';

  @override
  String get staffInNobodyLate => 'Nobody is late for a shift.';

  @override
  String staffInSince(String time) {
    return 'Since $time';
  }

  @override
  String get roleOwner => 'Owner';

  @override
  String get roleManager => 'Manager';

  @override
  String get roleReceptionist => 'Receptionist';

  @override
  String get roleTrainer => 'Trainer';

  @override
  String get roleAccountant => 'Accountant';

  @override
  String get shiftsOpen => 'Open my shifts';

  @override
  String get staffInOpen => 'See who is in';

  @override
  String get deskTopicShifts => 'Shifts';

  @override
  String get requestsTitle => 'Time off and swaps';

  @override
  String get requestsTimeOff => 'Time off';

  @override
  String get requestsSwaps => 'Swaps';

  @override
  String get requestsOpen => 'See requests';

  @override
  String get requestAsk => 'Ask';

  @override
  String get requestAsked => 'Asked. You are told when it is answered.';

  @override
  String get requestWaiting => 'Waiting for an answer';

  @override
  String get requestApproved => 'Approved';

  @override
  String get requestRefused => 'Refused';

  @override
  String get requestTakenBack => 'Taken back';

  @override
  String get requestAnsweredBy => 'Answered by';

  @override
  String get requestTheirAnswer => 'Their answer';

  @override
  String get requestApprove => 'Approve';

  @override
  String get requestRefuse => 'Refuse';

  @override
  String get requestTakeBack => 'Take back';

  @override
  String get requestApproveTitle => 'Approve this?';

  @override
  String get requestRefuseTitle => 'Refuse this?';

  @override
  String get requestTakeBackTitle => 'Take this back?';

  @override
  String get requestRefuseBody =>
      'Their shifts stay as they are, and they are told.';

  @override
  String get requestWhy => 'Why (if you like)';

  @override
  String get requestWhySeen => 'They see it.';

  @override
  String get requestApprovedDone => 'Approved. They are told.';

  @override
  String get requestRefusedDone => 'Refused. They are told.';

  @override
  String get requestTakenBackDone => 'Taken back.';

  @override
  String get timeOffAsk => 'Ask for time off';

  @override
  String get timeOffAskBody =>
      'An owner or manager answers. Your shifts stay as they are until it is approved.';

  @override
  String get timeOffKind => 'Kind';

  @override
  String get timeOffKindHelp =>
      'Annual leave comes out of your days for the year. Only days you would have worked count.';

  @override
  String get timeOffReasonSeen => 'Only owners and managers see it.';

  @override
  String get leaveAnnual => 'Annual leave';

  @override
  String get leaveSick => 'Sick leave';

  @override
  String get leaveUnpaid => 'Unpaid leave';

  @override
  String get leaveOther => 'Other';

  @override
  String leaveMineLeft(String day, int left, int allowed) {
    return 'Annual leave left until $day: $left of $allowed days.';
  }

  @override
  String get timeOffNone => 'No time off asked for.';

  @override
  String get timeOffNoneToAnswer =>
      'No time off asked for. What the staff you manage ask for shows here.';

  @override
  String get timeOffDaysAsked => 'Days';

  @override
  String get timeOffReason => 'Reason';

  @override
  String get timeOffMeans => 'What it means';

  @override
  String timeOffTakes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'It takes $count working days.',
      one: 'It takes 1 working day.',
      zero: 'No working days are in it.',
    );
    return '$_temp0';
  }

  @override
  String timeOffShifts(String time) {
    return 'Shifts: $time.';
  }

  @override
  String timeOffLeftAfter(int left, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: '$left annual days left after it until $day.',
      one: '1 annual day left after it until $day.',
      zero: 'No annual days left after it until $day.',
    );
    return '$_temp0';
  }

  @override
  String timeOffOver(int count, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count annual days more than there are until $day.',
      one: '1 annual day more than there is until $day.',
    );
    return '$_temp0';
  }

  @override
  String timeOffSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count training sessions on those days are cancelled, and the members told.',
      one:
          '1 training session on those days is cancelled, and the member told.',
    );
    return '$_temp0';
  }

  @override
  String timeOffClasses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count classes on those days need another trainer.',
      one: '1 class on those days needs another trainer.',
    );
    return '$_temp0';
  }

  @override
  String get timeOffNobodyOff => 'Nobody else at their branches is off then.';

  @override
  String timeOffAlsoOff(String names) {
    return 'Also off then: $names.';
  }

  @override
  String get timeOffApproveBody =>
      'They are off on those days, and they are told.';

  @override
  String get timeOffTakeBackBody =>
      'Nobody answers it any more. You can ask again.';

  @override
  String get timeOffOpen => 'Open the request';

  @override
  String get leaveTitle => 'Days of leave';

  @override
  String leaveYear(String from, String to) {
    return 'Leave year from $from to $to.';
  }

  @override
  String get leaveYearBefore => 'The leave year before';

  @override
  String get leaveYearAfter => 'The leave year after';

  @override
  String get leaveNobody =>
      'Staff you manage show here, with their days of leave.';

  @override
  String leaveLeft(int left, int allowed) {
    return 'Annual leave left: $left of $allowed days';
  }

  @override
  String leaveTaken(String kinds) {
    return 'Taken: $kinds';
  }

  @override
  String leaveEveryYear(int count) {
    return '$count every year';
  }

  @override
  String leaveExtra(int count) {
    return '$count extra';
  }

  @override
  String get leaveSet => 'Set days';

  @override
  String leaveSetTitle(String name) {
    return 'Annual leave of $name';
  }

  @override
  String get leaveDaysAYear => 'Days every year';

  @override
  String get leaveDaysAYearHelp =>
      'Leave it empty to give them what everyone at the gym has.';

  @override
  String get leaveExtraDays => 'Extra days in this leave year';

  @override
  String get leaveExtraDaysHelp =>
      'Such as days they didn\'t use the year before. They don\'t carry over by themselves.';

  @override
  String get swapThis => 'Swap';

  @override
  String get swapTitle => 'Swap this shift';

  @override
  String swapBody(String shift) {
    return '$shift. It stays yours until your colleague agrees and an owner or manager approves.';
  }

  @override
  String get swapHow => 'How';

  @override
  String get swapTake => 'A colleague takes it';

  @override
  String get swapExchange => 'Exchange it for one of theirs';

  @override
  String get swapOffer => 'Offer it to everyone';

  @override
  String get swapOfferHelp => 'The first to agree gets it.';

  @override
  String get swapColleague => 'Colleague';

  @override
  String get swapColleagueHelp =>
      'Those with the same role at this branch who aren\'t off or working then.';

  @override
  String get swapForTheirs => 'For their shift';

  @override
  String get swapForTheirsHelp => 'Only shifts you both could work.';

  @override
  String get swapNobody =>
      'No colleague could take this shift: they are off or work then.';

  @override
  String get swapNoColleagues =>
      'Nobody else with your role works at this branch.';

  @override
  String get swapAsked => 'Waiting for a colleague';

  @override
  String get swapAccepted => 'Waiting for approval';

  @override
  String get swapDeclined => 'Declined';

  @override
  String get swapLapsed => 'Ended: the shift started or changed';

  @override
  String get swapShift => 'Shift';

  @override
  String get swapInReturn => 'In return';

  @override
  String get swapEveryone => 'Everyone';

  @override
  String get swapAgree => 'Agree';

  @override
  String get swapTakeIt => 'Take it';

  @override
  String get swapDecline => 'Decline';

  @override
  String get swapAgreeTitle => 'Agree to this swap?';

  @override
  String get swapTakeTitle => 'Take this shift?';

  @override
  String get swapDeclineTitle => 'Decline this swap?';

  @override
  String get swapAgreeBody =>
      'An owner or manager approves it next. Until then nothing changes.';

  @override
  String get swapDeclineBody =>
      'Your shifts stay as they are, and your colleague is told.';

  @override
  String get swapTakeBackBody => 'The shift stays yours. You can ask again.';

  @override
  String get swapApproveBody => 'The rota changes, and both are told.';

  @override
  String swapWorks(String name, String shift, String other) {
    return '$name works $shift instead of $other.';
  }

  @override
  String get swapAgreedDone => 'Agreed. It waits for approval now.';

  @override
  String get swapDeclinedDone => 'Declined.';

  @override
  String get swapWaitsApproval => 'Swap waits for approval';

  @override
  String swapWaitsFor(String name) {
    return 'Swap waits for $name';
  }

  @override
  String get swapWaitsForYou => 'Swap waits for your answer';

  @override
  String get swapOffered => 'Offered to everyone';

  @override
  String get swapsNone =>
      'No swaps. Ask from one of your shifts on My shifts. What colleagues ask you shows here too.';

  @override
  String get swapsNoneToApprove =>
      'No swaps. Those your staff agree on show here, to approve.';

  @override
  String get swapGone =>
      'This swap isn\'t open to you any more. Someone else may have taken it, or it was taken back.';

  @override
  String get swapOpen => 'Open the swap';

  @override
  String get rotaTitle => 'Rota';

  @override
  String get rotaOff => 'Off the rota';

  @override
  String get rotaThisWeek => 'This week';

  @override
  String get rotaWeekBefore => 'The week before';

  @override
  String get rotaWeekAfter => 'The week after';

  @override
  String get rotaWorking => 'Working';

  @override
  String get rotaNotWorking => 'Not working';

  @override
  String get rotaNobodyWorks => 'Nobody works that day.';

  @override
  String get rotaNobody =>
      'Staff at your branches show here, with the shifts of the week.';

  @override
  String get rotaGone =>
      'This person isn\'t on the staff at your branches any more.';

  @override
  String rotaInTheWeek(String time) {
    return '$time in the week';
  }

  @override
  String get rotaNoShift => 'No shift';

  @override
  String get rotaSetWeek => 'Set week';

  @override
  String rotaWeekOf(String name) {
    return 'The week of $name';
  }

  @override
  String get rotaWeekBody =>
      'The hours they usually work. Shifts are made from them four weeks ahead; days changed by hand stay as they are.';

  @override
  String get rotaWeekdays => 'Weekdays';

  @override
  String rotaAWeek(String time) {
    return '$time a week';
  }

  @override
  String get rotaWeekNone => 'No hours, so they have no shifts.';

  @override
  String rotaWeekSaved(String name) {
    return 'Week saved for $name.';
  }

  @override
  String get rotaNextMorning => 'Until the next morning';

  @override
  String get rotaChangeDay => 'Change this day';

  @override
  String rotaChangeDayOf(String name) {
    return 'Change a day of $name';
  }

  @override
  String rotaChangeDayBody(String day) {
    return 'What they work on $day alone. Remove the hours if they don\'t work. They are told.';
  }

  @override
  String rotaStarted(String shifts) {
    return 'Already started, so it stays: $shifts.';
  }

  @override
  String get rotaDayNone => 'They don\'t work that day.';

  @override
  String rotaDaySaved(String day, String name) {
    return '$day saved for $name.';
  }

  @override
  String get rotaNoteSeen => 'They see it with their shift.';

  @override
  String get rotaTakeOff => 'Take off the rota';

  @override
  String get rotaTakeOffTitle => 'Take this shift off the rota?';

  @override
  String get rotaTakeOffBody =>
      'For when they weren\'t needed after all: it no longer counts as missed or late.';

  @override
  String get rotaTakenOff => 'Shift taken off the rota.';

  @override
  String get rotaPutBack => 'Put back on the rota';

  @override
  String get rotaPutBackTitle => 'Put this shift back on the rota?';

  @override
  String get rotaPutBackBody =>
      'It counts again, as missed if they didn\'t come.';

  @override
  String get rotaPutBackDone => 'Shift put back on the rota.';

  @override
  String get rotaUndo => 'Undo the change';

  @override
  String get rotaUndoTitle => 'Undo the change?';

  @override
  String get rotaUndoBody =>
      'The day follows their week again, and they are told.';

  @override
  String rotaUndoSwapped(String name) {
    return 'It was swapped with $name, whose shifts stay as they are.';
  }

  @override
  String get rotaUndone => 'Change undone.';

  @override
  String rotaTimeOffBody(String name) {
    return 'Days $name doesn\'t work. Their shifts on them are taken off the rota, and one they missed no longer counts as missed.';
  }

  @override
  String get rotaTimeOffRemoveBody =>
      'They work on those days again, as their week says.';

  @override
  String get rotaTrainer =>
      'A trainer\'s shifts follow their hours and time off, which are set there.';

  @override
  String get hoursNobody =>
      'Staff at your branches show here, with what they worked in the month.';

  @override
  String get hoursArchived => 'No longer on the staff';

  @override
  String hoursTimesToCheck(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count times to check',
      one: '1 time to check',
    );
    return '$_temp0';
  }

  @override
  String get timesTitle => 'When staff came and went';

  @override
  String get timesAll => 'All but removed';

  @override
  String get timesToCheck => 'To check';

  @override
  String get timesStillIn => 'Still in';

  @override
  String get timesByHand => 'By hand';

  @override
  String get timesCorrected => 'Corrected';

  @override
  String get timesRemoved => 'Removed';

  @override
  String get timesExtra => 'Extra, for no shift';

  @override
  String timesForShift(String hours) {
    return 'For the shift $hours';
  }

  @override
  String get timesUnknown => 'not known';

  @override
  String get timesNone =>
      'No times to show. Staff clock in with the code on the screen at the branch.';

  @override
  String get timesRecord => 'Record a time';

  @override
  String get timesRecordBody =>
      'For someone who couldn\'t clock in themselves. It shows as recorded by you, with the reason.';

  @override
  String timesRecordedDone(String name) {
    return 'Time recorded for $name.';
  }

  @override
  String get timesCorrect => 'Correct';

  @override
  String timesCorrectTitle(String name) {
    return 'Correct the time of $name';
  }

  @override
  String get timesCorrectBody =>
      'The times before are kept, with your name and the reason.';

  @override
  String get timesCorrectedDone => 'Time corrected.';

  @override
  String get timesRemove => 'Remove';

  @override
  String get timesRemoveTitle => 'Remove this time?';

  @override
  String get timesRemoveBody =>
      'For one made by mistake. It counts nowhere, and stays under Removed.';

  @override
  String get timesRemovedDone => 'Time removed.';

  @override
  String get timesChanges => 'What changed';

  @override
  String timesChangeRecorded(String times) {
    return 'Recorded $times.';
  }

  @override
  String timesChangeRemoved(String times) {
    return 'Removed; it was $times.';
  }

  @override
  String timesChangeCorrected(String before, String after) {
    return 'Changed $before into $after.';
  }

  @override
  String get timesPerson => 'Staff member';

  @override
  String get timesDay => 'Day they came';

  @override
  String get timesCame => 'Came at';

  @override
  String get timesWent => 'Went at';

  @override
  String get timesChoose => 'Choose the time';

  @override
  String get timesWentHelp =>
      'Leave it out if they are still in. Earlier than when they came means the next morning.';

  @override
  String get timesReason => 'Reason';

  @override
  String get timesReasonHint => 'Forgot to clock out';

  @override
  String get timesOpen => 'When they came and went';

  @override
  String get timesStillInShort => 'still in';

  @override
  String get timesNoneSuch => 'No such times.';

  @override
  String get timesReasonKept => 'It is kept with the time.';

  @override
  String get timesCheckShift =>
      'They forgot to clock out, so it was closed at the end of their shift. Correct it if they left at another time.';

  @override
  String get timesCheckUnknown =>
      'They forgot to clock out, so it was closed without hours. Correct it with when they left.';

  @override
  String get hoursNone => 'No shifts or hours in this month';

  @override
  String get myPayTitle => 'My pay';

  @override
  String get myPayOpen => 'Open my pay';

  @override
  String get myPayMonths => 'Months you were paid for';

  @override
  String get myPayNone =>
      'Nothing paid yet. A month shows here once it is paid.';

  @override
  String myPayAdvanceLeft(String amount) {
    return 'You have $amount of an advance left to give back.';
  }

  @override
  String get payslipTitle => 'Payslip';

  @override
  String get payslipOpen => 'Open the payslip';

  @override
  String get payslipGone =>
      'This payslip isn\'t here. The month may no longer be marked paid.';

  @override
  String get payslipPrint => 'To print it, open My pay in the staff panel.';

  @override
  String get staffPayTitle => 'Staff pay';

  @override
  String get staffPayOpen => 'Open staff pay';

  @override
  String get staffPayTopic => 'Pay';

  @override
  String get staffPayNobody => 'Nobody\'s pay to show for this month.';

  @override
  String get staffPayNobodyWith => 'Nobody\'s pay stands so this month.';

  @override
  String get staffPayGone => 'They aren\'t paid here in this month.';

  @override
  String get staffPayPeople => 'People';

  @override
  String get staffPayEarned => 'Earned';

  @override
  String get staffPayDeductions => 'Deductions';

  @override
  String get staffPayToPay => 'To pay';

  @override
  String get staffPayPaid => 'Paid';

  @override
  String staffPayApprovedOf(int count, int all) {
    return '$count of $all';
  }

  @override
  String get staffPayIncomeTax => 'Income tax';

  @override
  String get staffPayPension => 'Pension';

  @override
  String get staffPayGymPension => 'The gym\'s part of the pension';

  @override
  String staffPayGymAdds(String amount) {
    return 'The gym adds $amount to their pension.';
  }

  @override
  String payslipGymAdds(String amount) {
    return 'The gym adds $amount to your pension.';
  }

  @override
  String get staffPayPreparing => 'Preparing';

  @override
  String get staffPayWaiting => 'Waiting for approval';

  @override
  String get staffPayApproved => 'Approved';

  @override
  String get staffPayNotSet => 'Pay not set';

  @override
  String get staffPayNotSetHelp =>
      'What someone is paid is set in the staff panel.';

  @override
  String staffPayToDecide(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count to decide',
      one: '1 to decide',
    );
    return '$_temp0';
  }

  @override
  String staffPayClockOuts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clock-outs to check',
      one: '1 clock-out to check',
    );
    return '$_temp0';
  }

  @override
  String get staffPayOverAThird => 'Over a third off';

  @override
  String staffPaySalaryExpense(String amount) {
    return 'Salary expense: $amount';
  }

  @override
  String staffPayToDecideLong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count suggestions aren\'t decided yet, so they don\'t count.',
      one: '1 suggestion isn\'t decided yet, so it doesn\'t count.',
    );
    return '$_temp0';
  }

  @override
  String staffPayClockOutsLong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count clock-outs still need checking, so the hours may change.',
      one: '1 clock-out still needs checking, so the hours may change.',
    );
    return '$_temp0';
  }

  @override
  String get staffPayOverAThirdLong =>
      'The gym takes more than a third of the pay off. That needs the person\'s agreement in writing.';

  @override
  String staffPaySalaryExpenseLong(String amount) {
    return 'Salary expenses this month already name them, for $amount. Check they aren\'t paid twice.';
  }

  @override
  String get staffPayNothing => 'There is nothing to pay for this month.';

  @override
  String get staffPayTooMuchOff =>
      'More is taken off than the pay comes to. Leave some of it for next month, in the staff panel.';

  @override
  String get staffPaySuggested => 'Suggested, not counted';

  @override
  String get staffPaySuggestedHelp =>
      'Decide on them in the staff panel, before the pay is approved.';

  @override
  String get staffPayLeftOut => 'Left out';

  @override
  String get staffPayDecideAgain => 'Changed: decide again';

  @override
  String staffPaySentBy(String name, String when) {
    return 'Sent by $name, $when';
  }

  @override
  String staffPayApprovedBy(String name, String when) {
    return 'Approved by $name, $when';
  }

  @override
  String staffPayPaidOn(String date) {
    return 'Paid on $date';
  }

  @override
  String get staffPayAgreed => 'They agreed to it in writing';

  @override
  String staffPayApproveTitle(String name, String month) {
    return 'Approve the pay of $name for $month';
  }

  @override
  String get staffPayApproveBody =>
      'This fixes the amounts, and they can be paid. What changes in the month afterwards is suggested in the next one.';

  @override
  String get staffPayApproveEarly =>
      'This month isn\'t over. Approving fixes the amounts now; what still changes is suggested in the next month.';

  @override
  String staffPayApproveDone(String amount, String name) {
    return 'Approved: $amount for $name.';
  }

  @override
  String get staffPayMarkPaid => 'Mark paid';

  @override
  String staffPayMarkTitle(String name, String month) {
    return 'Pay $name for $month';
  }

  @override
  String staffPayMarkBody(String amount) {
    return '$amount to pay. It is recorded as a Salaries expense of the whole gym, without their name. No money is sent from here.';
  }

  @override
  String get staffPayMarkNothing =>
      'Nothing is left to pay out: an advance took it all. It is only marked paid, with no expense.';

  @override
  String staffPayMarkDone(String amount, String name) {
    return 'Marked paid: $amount to $name.';
  }

  @override
  String get staffPayHow => 'How you paid';

  @override
  String staffPayPerMonth(String amount) {
    return '$amount a month';
  }

  @override
  String staffPayPerHour(String amount) {
    return '$amount an hour';
  }

  @override
  String get staffPaySessionsOnly => 'Sessions only';

  @override
  String get staffPayNotPaidHere => 'Not paid here';

  @override
  String get payLineSalary => 'Salary';

  @override
  String get payLineHours => 'Hours worked';

  @override
  String get payLineSessions => 'Training sessions';

  @override
  String get payLineExtraHours => 'Extra hours';

  @override
  String get payLineCarried => 'Changes to the month before';

  @override
  String get payLineAllowance => 'Allowance';

  @override
  String get payLineAddition => 'Addition';

  @override
  String get payLineMissed => 'Missed shifts';

  @override
  String get payLineLate => 'Late or gone early';

  @override
  String get payLineUnpaid => 'Unpaid leave';

  @override
  String get payLineRepeatingDeduction => 'Repeating deduction';

  @override
  String get payLineDeduction => 'Deduction';

  @override
  String get payLineAdvance => 'Advance taken back';

  @override
  String payFromDays(int days, int all) {
    return '$days of the month\'s $all days';
  }

  @override
  String payFromHours(String time, String amount) {
    return '$time at $amount an hour';
  }

  @override
  String payFromSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count sessions',
      one: '1 session',
      zero: 'None marked yet',
    );
    return '$_temp0';
  }

  @override
  String payFromExtra(String time, int percent) {
    return '$time past their shifts, at $percent% of an hour\'s pay';
  }

  @override
  String payFromMissed(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count shifts, $time',
      one: '1 shift, $time',
    );
    return '$_temp0';
  }

  @override
  String payFromLate(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count times, $time in all',
      one: '1 time, $time',
    );
    return '$_temp0';
  }

  @override
  String payFromUnpaid(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days, $time',
      one: '1 day, $time',
    );
    return '$_temp0';
  }

  @override
  String payFromAdvance(String amount) {
    return '$amount was left to take back';
  }

  @override
  String payFromTax(String amount) {
    return 'On $amount';
  }

  @override
  String payFromPension(int percent, String amount) {
    return '$percent% of $amount';
  }

  @override
  String payFromUntaxed(String amount) {
    return '$amount untaxed';
  }

  @override
  String payChangeSessions(String change) {
    return 'sessions $change';
  }

  @override
  String payChangeWorked(String change) {
    return 'hours worked $change';
  }

  @override
  String payChangeExtra(String change) {
    return 'extra hours $change';
  }

  @override
  String payChangeMissed(String change) {
    return 'missed shifts $change';
  }

  @override
  String payChangeLate(String change) {
    return 'late or gone early $change';
  }

  @override
  String payChangeUnpaid(String change) {
    return 'unpaid leave $change';
  }

  @override
  String get payAccountTitle => 'Bank account';

  @override
  String get payAccountBody =>
      'Where your pay is sent, when the gym pays by bank transfer.';

  @override
  String get payAccountInUse => 'Pay goes to';

  @override
  String get payAccountNone => 'None yet';

  @override
  String get payAccountWaiting => 'Waiting for an owner to confirm';

  @override
  String payAccountRefusedFor(String reason) {
    return 'Refused: $reason';
  }

  @override
  String get payAccountEnter => 'Enter account';

  @override
  String get payAccountChange => 'Change account';

  @override
  String get payAccountRemove => 'Remove account';

  @override
  String get payAccountRemoveTitle => 'Remove this account?';

  @override
  String get payAccountRemoveBody =>
      'Your pay isn\'t sent to it any more. You can enter another one.';

  @override
  String get payAccountRemoved => 'Removed.';

  @override
  String get payAccountSheetTitle => 'The account you are paid to';

  @override
  String get payAccountSheetBody =>
      'An owner confirms it before pay goes to it. Until then the one before is used.';

  @override
  String get payAccountSheetOwner =>
      'It is used from now on, instead of the one before.';

  @override
  String get payAccountBank => 'Bank';

  @override
  String get payAccountOtherBank => 'Name of the bank';

  @override
  String get payAccountHolder => 'Name on the account';

  @override
  String get payAccountHolderHelp =>
      'As the bank has it, or the transfer may come back.';

  @override
  String get payAccountNumber => 'Account number';

  @override
  String get payAccountNumberAgain => 'Account number again';

  @override
  String get payAccountNotTheSame => 'The two numbers aren\'t the same.';

  @override
  String get payAccountSaved => 'Saved. It waits for an owner to confirm it.';

  @override
  String get payAccountsTitle => 'Bank accounts to confirm';

  @override
  String get payAccountsOpen => 'Open the bank accounts';

  @override
  String payAccountsWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bank accounts to confirm',
      one: '1 bank account to confirm',
    );
    return '$_temp0';
  }

  @override
  String get payAccountsNone => 'No bank account waits for you to confirm it.';

  @override
  String payAccountEnteredBy(String name, String when) {
    return 'Entered by $name, $when';
  }

  @override
  String get payAccountNow => 'Now it goes to';

  @override
  String payAccountConfirmTitle(String name) {
    return 'Pay $name to this account?';
  }

  @override
  String payAccountAt(String number, String bank, String holder) {
    return '$number at $bank, in the name of $holder.';
  }

  @override
  String payAccountInstead(String account) {
    return 'Now it goes to: $account';
  }

  @override
  String get payAccountAsk =>
      'Ask them yourself if you are not sure they entered it.';

  @override
  String payAccountConfirmed(String name) {
    return 'Confirmed. $name\'s pay goes to it from now on.';
  }

  @override
  String payAccountRefuseTitle(String name) {
    return 'Refuse $name\'s account?';
  }

  @override
  String get payAccountRefuseBody =>
      'They are told, and read why under My pay. The account in use stays.';

  @override
  String get payAccountRefuseHelp => 'Such as: the name isn\'t theirs';

  @override
  String get payAccountRefusedDone => 'Refused.';

  @override
  String get payAccountChanged =>
      'This account no longer waits: it was changed or answered since. Look again.';

  @override
  String get close => 'Close';

  @override
  String get planTitle => 'Your plan';

  @override
  String daysLeftWord(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'days left',
      one: 'day left',
    );
    return '$_temp0';
  }

  @override
  String daysLeftPausedWord(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'days left, paused',
      one: 'day left, paused',
    );
    return '$_temp0';
  }

  @override
  String daysToGoWord(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'days to go',
      one: 'day to go',
    );
    return '$_temp0';
  }

  @override
  String daysLeftOf(int left, int total) {
    return '$left of $total days left';
  }

  @override
  String get statusEndsSoon => 'Ends soon';

  @override
  String backOnDay(String date) {
    return 'Back on $date';
  }

  @override
  String get backEarly => 'I\'m back early';

  @override
  String frozenForDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Frozen for $days days',
      one: 'Frozen for 1 day',
    );
    return '$_temp0';
  }

  @override
  String get endsWord => 'Ends';

  @override
  String fromTo(String from, String to) {
    return '$from to $to';
  }

  @override
  String visitsThisWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count visits this week',
      one: '1 visit this week',
      zero: 'No visits this week yet',
    );
    return '$_temp0';
  }

  @override
  String visitsInMonth(int count, String month) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'visits in\n$month',
      one: 'visit in\n$month',
    );
    return '$_temp0';
  }

  @override
  String get visitsDialHint => 'One mark a day, coloured when you came.';

  @override
  String visitsInMonthLabel(int count, String month) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count visits in $month',
      one: '1 visit in $month',
    );
    return '$_temp0';
  }

  @override
  String visitDeniedFor(String reason) {
    return 'Not let in. $reason';
  }

  @override
  String get qrShowAtDesk => 'Show this at the front desk';

  @override
  String get qrSecondsLeft => 'Seconds to a new code';

  @override
  String get qrNoScreenshots => 'Screenshots won\'t work';

  @override
  String nextClassTitle(String name, String time) {
    return '$name, $time';
  }

  @override
  String measureNow(String measure, String value) {
    return '$measure, $value';
  }

  @override
  String goalToGo(String amount) {
    return '$amount to your goal';
  }

  @override
  String classesNext(String name, String when) {
    return 'Next: $name, $when';
  }

  @override
  String get planStarted => 'Started';

  @override
  String get planStarts => 'Starts';

  @override
  String get planVisits => 'Visits';

  @override
  String get freezeShort => 'Freeze';

  @override
  String notificationsNew(int count) {
    return 'Notifications, $count new';
  }

  @override
  String get planBranches => 'Branches';

  @override
  String fromTogether(String first, String second) {
    return '$first, $second';
  }

  @override
  String get invoiceWord => 'Invoice';

  @override
  String perDay(String price) {
    return '$price a day';
  }

  @override
  String get classGiveUpShort => 'Give up';

  @override
  String get classesNoneOnDay => 'No classes this day.';

  @override
  String get plansNone => 'No plans to buy in the app. Ask at the front desk.';

  @override
  String get classLeaveShort => 'Leave';

  @override
  String get trainingLeftWord => 'left to book';

  @override
  String get trainingDates => 'Dates';

  @override
  String get languageSwitchTo => 'Switch to Amharic';

  @override
  String get resendSeconds => 'Seconds to resend';

  @override
  String get resendHint => 'The SMS can take a moment';

  @override
  String onboardingPage(int page, int count) {
    return 'Page $page of $count';
  }

  @override
  String progressLess(String amount, String date) {
    return '$amount less since $date';
  }

  @override
  String progressMoreSince(String amount, String date) {
    return '$amount more since $date';
  }

  @override
  String progressSame(String date) {
    return 'No change since $date';
  }

  @override
  String progressGoalLine(String target) {
    return 'Goal $target';
  }

  @override
  String progressGoalLineBy(String target, String date) {
    return 'Goal $target by $date';
  }

  @override
  String get progressBmiWord => 'BMI';

  @override
  String progressAtHeight(String height) {
    return 'At $height';
  }

  @override
  String clockSince(String time) {
    return 'Since $time';
  }

  @override
  String get deskOtherDay => 'Another day';

  @override
  String numbersTurnedAway(int count) {
    return '$count turned away';
  }

  @override
  String numbersNewCount(int count) {
    return '$count new';
  }

  @override
  String get leadsToFollowUp => 'To follow up today';

  @override
  String get requestsYours => 'Your requests';

  @override
  String get leaveLeftTitle => 'Annual leave left';

  @override
  String leaveLeftUntil(int left, int allowed, String day) {
    return '$left of $allowed days, until $day';
  }

  @override
  String clockLeftToday(String time) {
    return '$time left of today\'s shift';
  }

  @override
  String memberUntil(String plan, String day) {
    return '$plan · until $day';
  }

  @override
  String get memberJoined => 'Member since';

  @override
  String get memberHomeBranch => 'Home branch';

  @override
  String get cashShouldHold => 'Your drawer should hold';

  @override
  String whatDueOn(String what, String date) {
    return '$what, due $date';
  }

  @override
  String whatOverdue(String what) {
    return '$what, overdue';
  }

  @override
  String whatWasDue(String what, String date) {
    return '$what, was due $date';
  }

  @override
  String whatDueToday(String what) {
    return '$what, due today';
  }

  @override
  String paymentDueOn(String date) {
    return 'Payment due $date';
  }
}
