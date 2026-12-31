import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_am.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('am'),
  ];

  /// App name in the task switcher. A brand name: not translated.
  ///
  /// In en, this message translates to:
  /// **'Volt'**
  String get appTitle;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// Language menu option that follows the phone's language.
  ///
  /// In en, this message translates to:
  /// **'Use phone setting'**
  String get languageSystem;

  /// Always written in English, whatever the current language.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// Always written in Amharic, whatever the current language.
  ///
  /// In en, this message translates to:
  /// **'አማርኛ'**
  String get languageAmharic;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Volt'**
  String get welcomeTitle;

  /// No description provided for @welcomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in with the phone number your gym has on file.'**
  String get welcomeSubtitle;

  /// No description provided for @phoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get phoneLabel;

  /// No description provided for @continueButton.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueButton;

  /// No description provided for @smsNotice.
  ///
  /// In en, this message translates to:
  /// **'We\'ll text you a 6-digit code.'**
  String get smsNotice;

  /// Shown only in development builds that use the built-in fake backend.
  ///
  /// In en, this message translates to:
  /// **'Test mode · code {code}'**
  String testModeNotice(String code);

  /// No description provided for @phoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter an Ethiopian mobile number, like 0911 23 45 67.'**
  String get phoneInvalid;

  /// No description provided for @otpTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the code'**
  String get otpTitle;

  /// No description provided for @otpSubtitle.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit code to {phone}.'**
  String otpSubtitle(String phone);

  /// No description provided for @verifyButton.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get verifyButton;

  /// No description provided for @resendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend code in {time}'**
  String resendIn(String time);

  /// No description provided for @resendCode.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get resendCode;

  /// No description provided for @codeResent.
  ///
  /// In en, this message translates to:
  /// **'We sent you a new code.'**
  String get codeResent;

  /// No description provided for @otpInvalid.
  ///
  /// In en, this message translates to:
  /// **'That code isn\'t right. Check the SMS and try again.'**
  String get otpInvalid;

  /// No description provided for @otpExpired.
  ///
  /// In en, this message translates to:
  /// **'That code has expired. Ask for a new one.'**
  String get otpExpired;

  /// No description provided for @otpTooManyAttempts.
  ///
  /// In en, this message translates to:
  /// **'Too many wrong codes. Wait a minute, then ask for a new one.'**
  String get otpTooManyAttempts;

  /// No description provided for @selectGymTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your gym'**
  String get selectGymTitle;

  /// No description provided for @selectGymSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your number is registered at more than one gym. You can switch later in your profile.'**
  String get selectGymSubtitle;

  /// No description provided for @noGymTitle.
  ///
  /// In en, this message translates to:
  /// **'No gym found'**
  String get noGymTitle;

  /// No description provided for @noGymMessage.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find a membership for {phone}. Ask your gym\'s front desk to register this number.'**
  String noGymMessage(String phone);

  /// No description provided for @useAnotherNumber.
  ///
  /// In en, this message translates to:
  /// **'Use another number'**
  String get useAnotherNumber;

  /// No description provided for @onboardingTrainTitle.
  ///
  /// In en, this message translates to:
  /// **'Your gym,\nin your pocket'**
  String get onboardingTrainTitle;

  /// No description provided for @onboardingTrainBody.
  ///
  /// In en, this message translates to:
  /// **'Your membership, check-ins and payments in one app.'**
  String get onboardingTrainBody;

  /// No description provided for @onboardingCheckInTitle.
  ///
  /// In en, this message translates to:
  /// **'Check in with\none scan'**
  String get onboardingCheckInTitle;

  /// No description provided for @onboardingCheckInBody.
  ///
  /// In en, this message translates to:
  /// **'Show your QR code at the front desk. No card to forget.'**
  String get onboardingCheckInBody;

  /// No description provided for @onboardingRenewTitle.
  ///
  /// In en, this message translates to:
  /// **'Renew without\nthe queue'**
  String get onboardingRenewTitle;

  /// No description provided for @onboardingRenewBody.
  ///
  /// In en, this message translates to:
  /// **'See what you owe, pay from your phone and get a reminder before your plan ends.'**
  String get onboardingRenewBody;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get getStarted;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navMembership.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get navMembership;

  /// No description provided for @navQr.
  ///
  /// In en, this message translates to:
  /// **'My QR'**
  String get navQr;

  /// No description provided for @navPayments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get navPayments;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @greeting.
  ///
  /// In en, this message translates to:
  /// **'Hello, {name}'**
  String greeting(String name);

  /// No description provided for @greetingNoName.
  ///
  /// In en, this message translates to:
  /// **'Hello'**
  String get greetingNoName;

  /// No description provided for @showQrTitle.
  ///
  /// In en, this message translates to:
  /// **'Show my QR'**
  String get showQrTitle;

  /// No description provided for @showQrSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Scan it at the front desk to check in.'**
  String get showQrSubtitle;

  /// No description provided for @quickAccess.
  ///
  /// In en, this message translates to:
  /// **'Quick access'**
  String get quickAccess;

  /// No description provided for @frontDesk.
  ///
  /// In en, this message translates to:
  /// **'Front desk'**
  String get frontDesk;

  /// No description provided for @switchGym.
  ///
  /// In en, this message translates to:
  /// **'Switch'**
  String get switchGym;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get signOut;

  /// No description provided for @appVersion.
  ///
  /// In en, this message translates to:
  /// **'Volt {version} ({build})'**
  String appVersion(String version, String build);

  /// The big number in the membership gauge: days left in the plan.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String gaugeDays(int count);

  /// No description provided for @gaugeEnds.
  ///
  /// In en, this message translates to:
  /// **'Ends {date}'**
  String gaugeEnds(String date);

  /// No description provided for @gaugeEnded.
  ///
  /// In en, this message translates to:
  /// **'Ended {date}'**
  String gaugeEnded(String date);

  /// No description provided for @gaugeStarts.
  ///
  /// In en, this message translates to:
  /// **'Starts {date}'**
  String gaugeStarts(String date);

  /// No description provided for @gaugeLastDay.
  ///
  /// In en, this message translates to:
  /// **'Last day'**
  String get gaugeLastDay;

  /// No description provided for @gaugeEndsToday.
  ///
  /// In en, this message translates to:
  /// **'Ends today'**
  String get gaugeEndsToday;

  /// No description provided for @gaugeCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get gaugeCancelled;

  /// No description provided for @gaugeNoPlan.
  ///
  /// In en, this message translates to:
  /// **'No plan'**
  String get gaugeNoPlan;

  /// No description provided for @gaugeNoPlanHint.
  ///
  /// In en, this message translates to:
  /// **'Ask your gym to start one'**
  String get gaugeNoPlanHint;

  /// No description provided for @renew.
  ///
  /// In en, this message translates to:
  /// **'Renew'**
  String get renew;

  /// No description provided for @recentVisits.
  ///
  /// In en, this message translates to:
  /// **'Recent visits'**
  String get recentVisits;

  /// No description provided for @seeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAll;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @visitCheckedIn.
  ///
  /// In en, this message translates to:
  /// **'Checked in'**
  String get visitCheckedIn;

  /// No description provided for @visitDenied.
  ///
  /// In en, this message translates to:
  /// **'Not let in'**
  String get visitDenied;

  /// No description provided for @noVisitsYet.
  ///
  /// In en, this message translates to:
  /// **'No visits yet. Your check-ins will show here.'**
  String get noVisitsYet;

  /// No description provided for @offlineNotice.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline. This is what we saw last.'**
  String get offlineNotice;

  /// No description provided for @loadFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load this.'**
  String get loadFailed;

  /// No description provided for @reasonMembershipExpired.
  ///
  /// In en, this message translates to:
  /// **'Membership expired'**
  String get reasonMembershipExpired;

  /// No description provided for @reasonMembershipFrozen.
  ///
  /// In en, this message translates to:
  /// **'Membership frozen'**
  String get reasonMembershipFrozen;

  /// No description provided for @reasonOutsideHours.
  ///
  /// In en, this message translates to:
  /// **'Outside your plan\'s hours'**
  String get reasonOutsideHours;

  /// No description provided for @reasonBranchNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'This branch isn\'t in your plan'**
  String get reasonBranchNotAllowed;

  /// No description provided for @reasonNoVisitsRemaining.
  ///
  /// In en, this message translates to:
  /// **'No visits left'**
  String get reasonNoVisitsRemaining;

  /// No description provided for @reasonAlreadyCheckedIn.
  ///
  /// In en, this message translates to:
  /// **'Already checked in'**
  String get reasonAlreadyCheckedIn;

  /// No description provided for @reasonOther.
  ///
  /// In en, this message translates to:
  /// **'Not allowed in'**
  String get reasonOther;

  /// No description provided for @visitsTitle.
  ///
  /// In en, this message translates to:
  /// **'Visits'**
  String get visitsTitle;

  /// No description provided for @statusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get statusActive;

  /// No description provided for @statusFrozen.
  ///
  /// In en, this message translates to:
  /// **'Frozen'**
  String get statusFrozen;

  /// No description provided for @statusExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get statusExpired;

  /// No description provided for @statusPending.
  ///
  /// In en, this message translates to:
  /// **'Starts soon'**
  String get statusPending;

  /// No description provided for @statusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get statusCancelled;

  /// No description provided for @statusUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get statusUnknown;

  /// No description provided for @daysLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day left} other{{count} days left}}'**
  String daysLeft(int count);

  /// No description provided for @visitsLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 visit left} other{{count} visits left}}'**
  String visitsLeft(int count);

  /// No description provided for @allowedBranches.
  ///
  /// In en, this message translates to:
  /// **'Branches you can use'**
  String get allowedBranches;

  /// No description provided for @frozenNotice.
  ///
  /// In en, this message translates to:
  /// **'Your membership is frozen until {date}.'**
  String frozenNotice(String date);

  /// No description provided for @graceNotice.
  ///
  /// In en, this message translates to:
  /// **'Your plan has ended, but the gym lets you in until {date}.'**
  String graceNotice(String date);

  /// No description provided for @noPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'No active plan'**
  String get noPlanTitle;

  /// No description provided for @noPlanBody.
  ///
  /// In en, this message translates to:
  /// **'Ask your gym\'s front desk to start a plan for you.'**
  String get noPlanBody;

  /// No description provided for @renewPlan.
  ///
  /// In en, this message translates to:
  /// **'Renew plan'**
  String get renewPlan;

  /// No description provided for @qrNewCodeIn.
  ///
  /// In en, this message translates to:
  /// **'New code in {seconds} s'**
  String qrNewCodeIn(int seconds);

  /// No description provided for @qrWorksOffline.
  ///
  /// In en, this message translates to:
  /// **'It works without internet.'**
  String get qrWorksOffline;

  /// No description provided for @qrImageLabel.
  ///
  /// In en, this message translates to:
  /// **'QR code for check-in'**
  String get qrImageLabel;

  /// No description provided for @qrSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Connect to set up your QR'**
  String get qrSetupTitle;

  /// No description provided for @qrSetupBody.
  ///
  /// In en, this message translates to:
  /// **'Your QR is created online the first time. After that it works without internet.'**
  String get qrSetupBody;

  /// No description provided for @qrReplacedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your QR is on another phone'**
  String get qrReplacedTitle;

  /// No description provided for @qrReplacedBody.
  ///
  /// In en, this message translates to:
  /// **'You set it up on another phone, so the code here stopped working. Move it back to this phone?'**
  String get qrReplacedBody;

  /// No description provided for @qrUseThisPhone.
  ///
  /// In en, this message translates to:
  /// **'Use this phone'**
  String get qrUseThisPhone;

  /// No description provided for @qrRevokedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your QR was turned off'**
  String get qrRevokedTitle;

  /// No description provided for @qrRevokedBody.
  ///
  /// In en, this message translates to:
  /// **'Ask your gym\'s front desk to turn it back on.'**
  String get qrRevokedBody;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @calendar.
  ///
  /// In en, this message translates to:
  /// **'Calendar'**
  String get calendar;

  /// No description provided for @calendarAuto.
  ///
  /// In en, this message translates to:
  /// **'Same as language'**
  String get calendarAuto;

  /// No description provided for @calendarGregorian.
  ///
  /// In en, this message translates to:
  /// **'Gregorian'**
  String get calendarGregorian;

  /// No description provided for @calendarEthiopian.
  ///
  /// In en, this message translates to:
  /// **'Ethiopian'**
  String get calendarEthiopian;

  /// No description provided for @calendarBoth.
  ///
  /// In en, this message translates to:
  /// **'Both'**
  String get calendarBoth;

  /// No description provided for @devices.
  ///
  /// In en, this message translates to:
  /// **'Signed-in devices'**
  String get devices;

  /// No description provided for @thisPhone.
  ///
  /// In en, this message translates to:
  /// **'This phone'**
  String get thisPhone;

  /// No description provided for @lastActive.
  ///
  /// In en, this message translates to:
  /// **'Last active {date}'**
  String lastActive(String date);

  /// No description provided for @signOutDeviceTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out {device}?'**
  String signOutDeviceTitle(String device);

  /// No description provided for @signOutDeviceBody.
  ///
  /// In en, this message translates to:
  /// **'It will need a new SMS code to sign in, and its QR code stops working.'**
  String get signOutDeviceBody;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @amountDue.
  ///
  /// In en, this message translates to:
  /// **'Amount due'**
  String get amountDue;

  /// No description provided for @dueOn.
  ///
  /// In en, this message translates to:
  /// **'Due {date}'**
  String dueOn(String date);

  /// No description provided for @dueDate.
  ///
  /// In en, this message translates to:
  /// **'Due date'**
  String get dueDate;

  /// No description provided for @paymentDue.
  ///
  /// In en, this message translates to:
  /// **'Payment due'**
  String get paymentDue;

  /// No description provided for @payNow.
  ///
  /// In en, this message translates to:
  /// **'Pay now'**
  String get payNow;

  /// No description provided for @pay.
  ///
  /// In en, this message translates to:
  /// **'Pay'**
  String get pay;

  /// No description provided for @payAmount.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount}'**
  String payAmount(String amount);

  /// No description provided for @plansTitle.
  ///
  /// In en, this message translates to:
  /// **'Renew or change your plan'**
  String get plansTitle;

  /// No description provided for @choosePlan.
  ///
  /// In en, this message translates to:
  /// **'Choose'**
  String get choosePlan;

  /// No description provided for @historyTitle.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get historyTitle;

  /// No description provided for @noInvoices.
  ///
  /// In en, this message translates to:
  /// **'No payments yet.'**
  String get noInvoices;

  /// No description provided for @invoiceStatusOpen.
  ///
  /// In en, this message translates to:
  /// **'Unpaid'**
  String get invoiceStatusOpen;

  /// No description provided for @invoiceStatusPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get invoiceStatusPaid;

  /// No description provided for @invoiceStatusVoid.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get invoiceStatusVoid;

  /// No description provided for @invoiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Invoice {number}'**
  String invoiceTitle(String number);

  /// No description provided for @issuedOn.
  ///
  /// In en, this message translates to:
  /// **'Issued'**
  String get issuedOn;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get total;

  /// No description provided for @receiptTitle.
  ///
  /// In en, this message translates to:
  /// **'Receipt'**
  String get receiptTitle;

  /// No description provided for @paidOn.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get paidOn;

  /// No description provided for @paymentMethod.
  ///
  /// In en, this message translates to:
  /// **'Method'**
  String get paymentMethod;

  /// No description provided for @paymentReference.
  ///
  /// In en, this message translates to:
  /// **'Reference'**
  String get paymentReference;

  /// No description provided for @openReceipt.
  ///
  /// In en, this message translates to:
  /// **'Open receipt'**
  String get openReceipt;

  /// No description provided for @invoicesTitle.
  ///
  /// In en, this message translates to:
  /// **'Invoices'**
  String get invoicesTitle;

  /// No description provided for @invoicesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'What your gym charged you for, such as a locker'**
  String get invoicesSubtitle;

  /// No description provided for @invoiceStatusPartPaid.
  ///
  /// In en, this message translates to:
  /// **'Part paid'**
  String get invoiceStatusPartPaid;

  /// No description provided for @invoiceOverdue.
  ///
  /// In en, this message translates to:
  /// **'Overdue'**
  String get invoiceOverdue;

  /// No description provided for @invoiceRepeating.
  ///
  /// In en, this message translates to:
  /// **'A repeating invoice'**
  String get invoiceRepeating;

  /// No description provided for @invoicePaidSoFar.
  ///
  /// In en, this message translates to:
  /// **'Paid so far'**
  String get invoicePaidSoFar;

  /// No description provided for @invoiceBalanceDue.
  ///
  /// In en, this message translates to:
  /// **'Still owed'**
  String get invoiceBalanceDue;

  /// No description provided for @invoiceBranch.
  ///
  /// In en, this message translates to:
  /// **'Branch'**
  String get invoiceBranch;

  /// No description provided for @invoiceNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get invoiceNote;

  /// No description provided for @invoiceLineQuantity.
  ///
  /// In en, this message translates to:
  /// **'{quantity} × {price}'**
  String invoiceLineQuantity(int quantity, String price);

  /// No description provided for @invoicePayHint.
  ///
  /// In en, this message translates to:
  /// **'Pay here with Chapa, or at the front desk.'**
  String get invoicePayHint;

  /// No description provided for @receiptNumberTitle.
  ///
  /// In en, this message translates to:
  /// **'Receipt {number}'**
  String receiptNumberTitle(String number);

  /// No description provided for @securedByChapa.
  ///
  /// In en, this message translates to:
  /// **'Secure checkout by Chapa: telebirr, CBE Birr, cards'**
  String get securedByChapa;

  /// No description provided for @checkoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Pay with Chapa'**
  String get checkoutTitle;

  /// No description provided for @leaveCheckoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave the payment?'**
  String get leaveCheckoutTitle;

  /// No description provided for @leaveCheckoutBody.
  ///
  /// In en, this message translates to:
  /// **'If you already paid, we\'ll still confirm it.'**
  String get leaveCheckoutBody;

  /// No description provided for @leave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get leave;

  /// No description provided for @stay.
  ///
  /// In en, this message translates to:
  /// **'Stay'**
  String get stay;

  /// No description provided for @resultConfirming.
  ///
  /// In en, this message translates to:
  /// **'Confirming your payment'**
  String get resultConfirming;

  /// No description provided for @resultConfirmingBody.
  ///
  /// In en, this message translates to:
  /// **'This usually takes a few seconds.'**
  String get resultConfirmingBody;

  /// No description provided for @resultSucceeded.
  ///
  /// In en, this message translates to:
  /// **'Payment received'**
  String get resultSucceeded;

  /// No description provided for @resultSucceededUntil.
  ///
  /// In en, this message translates to:
  /// **'Your membership is active until {date}.'**
  String resultSucceededUntil(String date);

  /// No description provided for @resultSucceededBody.
  ///
  /// In en, this message translates to:
  /// **'Thank you. Your receipt is ready.'**
  String get resultSucceededBody;

  /// No description provided for @resultFailed.
  ///
  /// In en, this message translates to:
  /// **'Payment didn\'t go through'**
  String get resultFailed;

  /// No description provided for @resultFailedBody.
  ///
  /// In en, this message translates to:
  /// **'Chapa couldn\'t complete the payment. You can try again.'**
  String get resultFailedBody;

  /// No description provided for @resultNotFinished.
  ///
  /// In en, this message translates to:
  /// **'Payment not finished'**
  String get resultNotFinished;

  /// No description provided for @resultNotFinishedBody.
  ///
  /// In en, this message translates to:
  /// **'You left before paying, so your plan hasn\'t changed.'**
  String get resultNotFinishedBody;

  /// No description provided for @resultStillConfirming.
  ///
  /// In en, this message translates to:
  /// **'Still confirming'**
  String get resultStillConfirming;

  /// No description provided for @resultStillConfirmingBody.
  ///
  /// In en, this message translates to:
  /// **'Chapa hasn\'t confirmed the payment yet. You can leave this screen: your membership updates as soon as it does.'**
  String get resultStillConfirmingBody;

  /// No description provided for @viewReceipt.
  ///
  /// In en, this message translates to:
  /// **'View receipt'**
  String get viewReceipt;

  /// No description provided for @backToPayments.
  ///
  /// In en, this message translates to:
  /// **'Back to payments'**
  String get backToPayments;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @notificationsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get notificationsTitle;

  /// No description provided for @markAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get markAllRead;

  /// No description provided for @unread.
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get unread;

  /// No description provided for @noNotifications.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get noNotifications;

  /// No description provided for @noNotificationsBody.
  ///
  /// In en, this message translates to:
  /// **'We\'ll let you know here when your plan is ending, a payment is due, or your gym has news.'**
  String get noNotificationsBody;

  /// No description provided for @pushPromptTitle.
  ///
  /// In en, this message translates to:
  /// **'Turn on notifications'**
  String get pushPromptTitle;

  /// No description provided for @pushPromptBody.
  ///
  /// In en, this message translates to:
  /// **'Get a reminder before your plan ends, and know when a payment goes through.'**
  String get pushPromptBody;

  /// No description provided for @turnOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on'**
  String get turnOn;

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @pushBlockedTitle.
  ///
  /// In en, this message translates to:
  /// **'Notifications are off'**
  String get pushBlockedTitle;

  /// No description provided for @pushBlockedBody.
  ///
  /// In en, this message translates to:
  /// **'To get reminders, allow notifications for Volt in your phone\'s settings.'**
  String get pushBlockedBody;

  /// No description provided for @openSettings.
  ///
  /// In en, this message translates to:
  /// **'Open settings'**
  String get openSettings;

  /// No description provided for @pushUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This version of the app can\'t send notifications to your phone yet. You can still read them from the bell on the home screen.'**
  String get pushUnavailable;

  /// No description provided for @notifyMeAbout.
  ///
  /// In en, this message translates to:
  /// **'Notify me about'**
  String get notifyMeAbout;

  /// No description provided for @topicMembership.
  ///
  /// In en, this message translates to:
  /// **'My plan'**
  String get topicMembership;

  /// No description provided for @topicMembershipHint.
  ///
  /// In en, this message translates to:
  /// **'Ending soon, ended or renewed'**
  String get topicMembershipHint;

  /// No description provided for @topicPayments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get topicPayments;

  /// No description provided for @topicPaymentsHint.
  ///
  /// In en, this message translates to:
  /// **'New invoices, due dates and receipts'**
  String get topicPaymentsHint;

  /// No description provided for @topicVisits.
  ///
  /// In en, this message translates to:
  /// **'Check-ins'**
  String get topicVisits;

  /// No description provided for @topicVisitsHint.
  ///
  /// In en, this message translates to:
  /// **'When a check-in is turned away'**
  String get topicVisitsHint;

  /// No description provided for @topicAnnouncements.
  ///
  /// In en, this message translates to:
  /// **'News from your gym'**
  String get topicAnnouncements;

  /// No description provided for @topicAnnouncementsHint.
  ///
  /// In en, this message translates to:
  /// **'Opening hours, closures and events'**
  String get topicAnnouncementsHint;

  /// No description provided for @inboxKeepsAll.
  ///
  /// In en, this message translates to:
  /// **'Turning a topic off only stops the alerts on your phone. You can still read everything from the bell on the home screen.'**
  String get inboxKeepsAll;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get retry;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'No internet connection. Check your connection and try again.'**
  String get errorNetwork;

  /// No description provided for @errorSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session has ended. Please sign in again.'**
  String get errorSessionExpired;

  /// No description provided for @errorForbidden.
  ///
  /// In en, this message translates to:
  /// **'You don\'t have access to this.'**
  String get errorForbidden;

  /// No description provided for @errorNotFound.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find what you were looking for.'**
  String get errorNotFound;

  /// No description provided for @errorConflict.
  ///
  /// In en, this message translates to:
  /// **'This changed in the meantime. Refresh and try again.'**
  String get errorConflict;

  /// No description provided for @errorValidation.
  ///
  /// In en, this message translates to:
  /// **'Some details need fixing. Check them and try again.'**
  String get errorValidation;

  /// No description provided for @errorRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Please wait a moment and try again.'**
  String get errorRateLimited;

  /// No description provided for @errorUpdateRequired.
  ///
  /// In en, this message translates to:
  /// **'This version of the app is no longer supported. Please update to continue.'**
  String get errorUpdateRequired;

  /// No description provided for @errorServer.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong on our side. Please try again later.'**
  String get errorServer;

  /// No description provided for @errorUnexpected.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorUnexpected;

  /// The front desk app's name.
  ///
  /// In en, this message translates to:
  /// **'Volt Desk'**
  String get deskTitle;

  /// No description provided for @deskSignInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to the front desk'**
  String get deskSignInTitle;

  /// No description provided for @deskSignInBody.
  ///
  /// In en, this message translates to:
  /// **'Use the phone number and the password you chose from the gym\'s SMS.'**
  String get deskSignInBody;

  /// No description provided for @deskPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get deskPassword;

  /// No description provided for @deskSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get deskSignIn;

  /// No description provided for @deskNoGym.
  ///
  /// In en, this message translates to:
  /// **'This number isn\'t staff at any gym.'**
  String get deskNoGym;

  /// No description provided for @deskChooseGym.
  ///
  /// In en, this message translates to:
  /// **'Choose the gym'**
  String get deskChooseGym;

  /// No description provided for @deskChooseBranch.
  ///
  /// In en, this message translates to:
  /// **'Which branch is this desk at?'**
  String get deskChooseBranch;

  /// No description provided for @deskNoBranches.
  ///
  /// In en, this message translates to:
  /// **'You don\'t work at any branch of this gym yet. Ask the gym\'s owner.'**
  String get deskNoBranches;

  /// No description provided for @deskChangeBranch.
  ///
  /// In en, this message translates to:
  /// **'Change branch'**
  String get deskChangeBranch;

  /// No description provided for @deskMenu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get deskMenu;

  /// No description provided for @deskPointCamera.
  ///
  /// In en, this message translates to:
  /// **'Point the camera at the member\'s QR code'**
  String get deskPointCamera;

  /// No description provided for @deskCameraDenied.
  ///
  /// In en, this message translates to:
  /// **'The camera is off for Volt Desk. Allow it in the phone\'s settings to scan.'**
  String get deskCameraDenied;

  /// No description provided for @deskCameraFailed.
  ///
  /// In en, this message translates to:
  /// **'The camera couldn\'t start. Close other apps using it, then try again.'**
  String get deskCameraFailed;

  /// No description provided for @deskLetIn.
  ///
  /// In en, this message translates to:
  /// **'Let in'**
  String get deskLetIn;

  /// No description provided for @deskTurnedAway.
  ///
  /// In en, this message translates to:
  /// **'Turned away'**
  String get deskTurnedAway;

  /// No description provided for @deskPlanUntil.
  ///
  /// In en, this message translates to:
  /// **'{plan} · until {date}'**
  String deskPlanUntil(String plan, String date);

  /// No description provided for @deskOwes.
  ///
  /// In en, this message translates to:
  /// **'Owes {amount}'**
  String deskOwes(String amount);

  /// No description provided for @deskTapToContinue.
  ///
  /// In en, this message translates to:
  /// **'Tap to scan the next member'**
  String get deskTapToContinue;

  /// No description provided for @deskReasonCredentialInvalid.
  ///
  /// In en, this message translates to:
  /// **'Not a member\'s code, or a code for another gym'**
  String get deskReasonCredentialInvalid;

  /// No description provided for @deskReasonCredentialRevoked.
  ///
  /// In en, this message translates to:
  /// **'This phone\'s code was replaced. Ask the member to open the app.'**
  String get deskReasonCredentialRevoked;

  /// No description provided for @deskReasonCodeExpired.
  ///
  /// In en, this message translates to:
  /// **'The code has expired. The member\'s phone clock may be wrong.'**
  String get deskReasonCodeExpired;

  /// No description provided for @deskReasonCodeAlreadyUsed.
  ///
  /// In en, this message translates to:
  /// **'This code was already scanned. Ask for the code the app shows now.'**
  String get deskReasonCodeAlreadyUsed;

  /// No description provided for @deskReasonOutsideHours.
  ///
  /// In en, this message translates to:
  /// **'The branch is closed now'**
  String get deskReasonOutsideHours;

  /// No description provided for @deskReasonMembershipNone.
  ///
  /// In en, this message translates to:
  /// **'No membership for today'**
  String get deskReasonMembershipNone;

  /// No description provided for @deskReasonMembershipExpired.
  ///
  /// In en, this message translates to:
  /// **'The membership has ended'**
  String get deskReasonMembershipExpired;

  /// No description provided for @deskReasonMembershipFrozen.
  ///
  /// In en, this message translates to:
  /// **'The membership is frozen today'**
  String get deskReasonMembershipFrozen;

  /// No description provided for @deskReasonBranchNotAllowed.
  ///
  /// In en, this message translates to:
  /// **'The membership isn\'t valid at this branch'**
  String get deskReasonBranchNotAllowed;

  /// No description provided for @deskReasonVisitsUsedUp.
  ///
  /// In en, this message translates to:
  /// **'Every visit of the pack is used or held for booked classes'**
  String get deskReasonVisitsUsedUp;

  /// No description provided for @deskReasonAlreadyCheckedIn.
  ///
  /// In en, this message translates to:
  /// **'Let in a short while ago'**
  String get deskReasonAlreadyCheckedIn;

  /// No description provided for @deskReasonOther.
  ///
  /// In en, this message translates to:
  /// **'Not let in'**
  String get deskReasonOther;

  /// No description provided for @deskTabScan.
  ///
  /// In en, this message translates to:
  /// **'Scan'**
  String get deskTabScan;

  /// No description provided for @deskTabDesk.
  ///
  /// In en, this message translates to:
  /// **'Desk'**
  String get deskTabDesk;

  /// No description provided for @deskTabToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get deskTabToday;

  /// No description provided for @deskSearchMembers.
  ///
  /// In en, this message translates to:
  /// **'Name or phone number'**
  String get deskSearchMembers;

  /// No description provided for @deskSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Find a member who came without their phone, then check them in.'**
  String get deskSearchHint;

  /// No description provided for @deskNoMembersFound.
  ///
  /// In en, this message translates to:
  /// **'No member of this gym matches.'**
  String get deskNoMembersFound;

  /// No description provided for @deskCheckIn.
  ///
  /// In en, this message translates to:
  /// **'Check in'**
  String get deskCheckIn;

  /// No description provided for @deskTodayTitle.
  ///
  /// In en, this message translates to:
  /// **'Today at this branch'**
  String get deskTodayTitle;

  /// No description provided for @deskTodayEmpty.
  ///
  /// In en, this message translates to:
  /// **'No one has checked in here yet today.'**
  String get deskTodayEmpty;

  /// No description provided for @deskUnknownMember.
  ///
  /// In en, this message translates to:
  /// **'Unknown code'**
  String get deskUnknownMember;

  /// No description provided for @freezeDays.
  ///
  /// In en, this message translates to:
  /// **'Freeze days'**
  String get freezeDays;

  /// No description provided for @freezeDaysLeftOf.
  ///
  /// In en, this message translates to:
  /// **'{left} of {allowed} left'**
  String freezeDaysLeftOf(int left, int allowed);

  /// No description provided for @freezeMembership.
  ///
  /// In en, this message translates to:
  /// **'Freeze my membership'**
  String get freezeMembership;

  /// No description provided for @freezeSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Freeze your membership'**
  String get freezeSheetTitle;

  /// No description provided for @freezeSheetBody.
  ///
  /// In en, this message translates to:
  /// **'Your plan pauses on these days, and its end date moves later by as many days.'**
  String get freezeSheetBody;

  /// No description provided for @freezeFirstDay.
  ///
  /// In en, this message translates to:
  /// **'First day'**
  String get freezeFirstDay;

  /// No description provided for @freezeLastDay.
  ///
  /// In en, this message translates to:
  /// **'Last day'**
  String get freezeLastDay;

  /// No description provided for @freezeSummary.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day} other{{days} days}} · your plan will end on {date}'**
  String freezeSummary(int days, String date);

  /// No description provided for @freezeTooManyDays.
  ///
  /// In en, this message translates to:
  /// **'{left, plural, =1{Only 1 freeze day is left.} other{Only {left} freeze days are left.}}'**
  String freezeTooManyDays(int left);

  /// No description provided for @freezeReason.
  ///
  /// In en, this message translates to:
  /// **'Reason (optional)'**
  String get freezeReason;

  /// No description provided for @freezeReasonHint.
  ///
  /// In en, this message translates to:
  /// **'Travel, illness…'**
  String get freezeReasonHint;

  /// No description provided for @freezeConfirm.
  ///
  /// In en, this message translates to:
  /// **'Freeze'**
  String get freezeConfirm;

  /// No description provided for @freezeDone.
  ///
  /// In en, this message translates to:
  /// **'Frozen from {from} to {to}.'**
  String freezeDone(String from, String to);

  /// No description provided for @freezeCurrent.
  ///
  /// In en, this message translates to:
  /// **'Frozen from {from} to {to}'**
  String freezeCurrent(String from, String to);

  /// No description provided for @freezeComing.
  ///
  /// In en, this message translates to:
  /// **'Freeze from {from} to {to}'**
  String freezeComing(String from, String to);

  /// No description provided for @freezeLength.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day} other{{days} days}}'**
  String freezeLength(int days);

  /// No description provided for @freezeBack.
  ///
  /// In en, this message translates to:
  /// **'I\'m back'**
  String get freezeBack;

  /// No description provided for @freezeCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel freeze'**
  String get freezeCancel;

  /// No description provided for @freezeBackTitle.
  ///
  /// In en, this message translates to:
  /// **'End your freeze today?'**
  String get freezeBackTitle;

  /// No description provided for @freezeBackBody.
  ///
  /// In en, this message translates to:
  /// **'You can use the gym again from today. The unused freeze days come back to you, and your plan ends earlier.'**
  String get freezeBackBody;

  /// No description provided for @freezeCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this freeze?'**
  String get freezeCancelTitle;

  /// No description provided for @freezeCancelBody.
  ///
  /// In en, this message translates to:
  /// **'The freeze days come back to you, and your plan\'s end date moves back.'**
  String get freezeCancelBody;

  /// No description provided for @freezeKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get freezeKeep;

  /// No description provided for @freezeEnded.
  ///
  /// In en, this message translates to:
  /// **'Welcome back! Your freeze has ended.'**
  String get freezeEnded;

  /// No description provided for @freezeCancelled.
  ///
  /// In en, this message translates to:
  /// **'Your freeze is cancelled.'**
  String get freezeCancelled;

  /// No description provided for @deskSavedOffline.
  ///
  /// In en, this message translates to:
  /// **'Saved, will check when back online'**
  String get deskSavedOffline;

  /// No description provided for @deskSavedOfflineBody.
  ///
  /// In en, this message translates to:
  /// **'No internet right now. Let them in if you\'re sure; the answer shows in Today once the scan is sent.'**
  String get deskSavedOfflineBody;

  /// No description provided for @deskWaitingBadge.
  ///
  /// In en, this message translates to:
  /// **'{count} waiting'**
  String deskWaitingBadge(int count);

  /// No description provided for @deskWaitingBody.
  ///
  /// In en, this message translates to:
  /// **'Scanned without internet. They are sent as soon as the desk is back online.'**
  String get deskWaitingBody;

  /// No description provided for @deskWaitingRow.
  ///
  /// In en, this message translates to:
  /// **'Scanned at {time}'**
  String deskWaitingRow(String time);

  /// No description provided for @deskSendNow.
  ///
  /// In en, this message translates to:
  /// **'Send now'**
  String get deskSendNow;

  /// No description provided for @deskOfflineChip.
  ///
  /// In en, this message translates to:
  /// **'Scanned offline'**
  String get deskOfflineChip;

  /// No description provided for @deskDroppedNotice.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 scan couldn\'t be sent, as it was more than a day old.} other{{count} scans couldn\'t be sent, as they were more than a day old.}}'**
  String deskDroppedNotice(int count);

  /// No description provided for @deskDismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get deskDismiss;

  /// No description provided for @deskInboxTitle.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get deskInboxTitle;

  /// No description provided for @deskMarkAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all read'**
  String get deskMarkAllRead;

  /// No description provided for @deskInboxEmpty.
  ///
  /// In en, this message translates to:
  /// **'No messages yet. Online payments, refunds to make, freezes made in the app and the members to call show here.'**
  String get deskInboxEmpty;

  /// No description provided for @deskOpenPanel.
  ///
  /// In en, this message translates to:
  /// **'Open in the staff panel'**
  String get deskOpenPanel;

  /// No description provided for @deskViewMessage.
  ///
  /// In en, this message translates to:
  /// **'View'**
  String get deskViewMessage;

  /// No description provided for @deskNotificationSettings.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get deskNotificationSettings;

  /// No description provided for @deskTopicOnlinePayments.
  ///
  /// In en, this message translates to:
  /// **'Online payments'**
  String get deskTopicOnlinePayments;

  /// No description provided for @deskTopicRefunds.
  ///
  /// In en, this message translates to:
  /// **'Refunds to make'**
  String get deskTopicRefunds;

  /// No description provided for @deskTopicAppFreezes.
  ///
  /// In en, this message translates to:
  /// **'Freezes in the app'**
  String get deskTopicAppFreezes;

  /// No description provided for @deskTopicMembersToCall.
  ///
  /// In en, this message translates to:
  /// **'Members to call'**
  String get deskTopicMembersToCall;

  /// No description provided for @deskChannelPush.
  ///
  /// In en, this message translates to:
  /// **'Push'**
  String get deskChannelPush;

  /// No description provided for @deskChannelSms.
  ///
  /// In en, this message translates to:
  /// **'SMS'**
  String get deskChannelSms;

  /// No description provided for @deskQuietHours.
  ///
  /// In en, this message translates to:
  /// **'No SMS goes out between 21:00 and 07:00.'**
  String get deskQuietHours;

  /// No description provided for @promoCodeAsk.
  ///
  /// In en, this message translates to:
  /// **'Have a promo code?'**
  String get promoCodeAsk;

  /// No description provided for @promoCodeHint.
  ///
  /// In en, this message translates to:
  /// **'Promo code'**
  String get promoCodeHint;

  /// No description provided for @promoCodeApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get promoCodeApply;

  /// No description provided for @promoCodeApplied.
  ///
  /// In en, this message translates to:
  /// **'{code} applied'**
  String promoCodeApplied(String code);

  /// No description provided for @promoCodeRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove the code'**
  String get promoCodeRemove;

  /// No description provided for @branchesTitle.
  ///
  /// In en, this message translates to:
  /// **'Branches and hours'**
  String get branchesTitle;

  /// No description provided for @branchAlwaysOpen.
  ///
  /// In en, this message translates to:
  /// **'Always open'**
  String get branchAlwaysOpen;

  /// No description provided for @branchOpenUntil.
  ///
  /// In en, this message translates to:
  /// **'Open now · until {time}'**
  String branchOpenUntil(String time);

  /// No description provided for @branchClosedOpensAt.
  ///
  /// In en, this message translates to:
  /// **'Closed · opens {time}'**
  String branchClosedOpensAt(String time);

  /// No description provided for @branchClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get branchClosed;

  /// No description provided for @branchOnYourPlan.
  ///
  /// In en, this message translates to:
  /// **'Your plan'**
  String get branchOnYourPlan;

  /// No description provided for @yourOtherPlans.
  ///
  /// In en, this message translates to:
  /// **'Your other plans'**
  String get yourOtherPlans;

  /// No description provided for @planDates.
  ///
  /// In en, this message translates to:
  /// **'{from} – {to}'**
  String planDates(String from, String to);

  /// No description provided for @planPaidOf.
  ///
  /// In en, this message translates to:
  /// **'Paid {paid} of {price}'**
  String planPaidOf(String paid, String price);

  /// No description provided for @freezeByYou.
  ///
  /// In en, this message translates to:
  /// **'you froze it in the app'**
  String get freezeByYou;

  /// No description provided for @freezeByGym.
  ///
  /// In en, this message translates to:
  /// **'frozen by the gym'**
  String get freezeByGym;

  /// No description provided for @numbersTitle.
  ///
  /// In en, this message translates to:
  /// **'Numbers'**
  String get numbersTitle;

  /// No description provided for @numbersToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get numbersToday;

  /// No description provided for @numbersWeek.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get numbersWeek;

  /// No description provided for @numbersMonth.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get numbersMonth;

  /// No description provided for @numbersAllBranches.
  ///
  /// In en, this message translates to:
  /// **'All my branches'**
  String get numbersAllBranches;

  /// No description provided for @numbersCheckIns.
  ///
  /// In en, this message translates to:
  /// **'Check-ins'**
  String get numbersCheckIns;

  /// No description provided for @numbersMoney.
  ///
  /// In en, this message translates to:
  /// **'Money'**
  String get numbersMoney;

  /// No description provided for @numbersTaken.
  ///
  /// In en, this message translates to:
  /// **'Taken'**
  String get numbersTaken;

  /// No description provided for @numbersReceived.
  ///
  /// In en, this message translates to:
  /// **'Received'**
  String get numbersReceived;

  /// No description provided for @numbersRefunded.
  ///
  /// In en, this message translates to:
  /// **'Refunded'**
  String get numbersRefunded;

  /// No description provided for @numbersOpenLinks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 payment link open} other{{count} payment links open}}'**
  String numbersOpenLinks(int count);

  /// No description provided for @numbersRefundsNeeded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 refund to make} other{{count} refunds to make}}'**
  String numbersRefundsNeeded(int count);

  /// No description provided for @numbersOwed.
  ///
  /// In en, this message translates to:
  /// **'Owed'**
  String get numbersOwed;

  /// No description provided for @numbersOwedMembers.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{by 1 member} other{by {count} members}}'**
  String numbersOwedMembers(int count);

  /// No description provided for @numbersMembers.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get numbersMembers;

  /// No description provided for @numbersActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get numbersActive;

  /// No description provided for @numbersNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get numbersNew;

  /// No description provided for @numbersSoldAtDesk.
  ///
  /// In en, this message translates to:
  /// **'Plans sold at the desk'**
  String get numbersSoldAtDesk;

  /// No description provided for @numbersSoldInApp.
  ///
  /// In en, this message translates to:
  /// **'Plans sold in the app'**
  String get numbersSoldInApp;

  /// No description provided for @numbersBusyHours.
  ///
  /// In en, this message translates to:
  /// **'Busy hours'**
  String get numbersBusyHours;

  /// No description provided for @numbersToCall.
  ///
  /// In en, this message translates to:
  /// **'Members to call'**
  String get numbersToCall;

  /// No description provided for @numbersNoOneToCall.
  ///
  /// In en, this message translates to:
  /// **'No one to call: no plan ends in the next days.'**
  String get numbersNoOneToCall;

  /// No description provided for @numbersEnds.
  ///
  /// In en, this message translates to:
  /// **'ends {date}'**
  String numbersEnds(String date);

  /// No description provided for @numbersCall.
  ///
  /// In en, this message translates to:
  /// **'Call {phone}'**
  String numbersCall(String phone);

  /// No description provided for @deskDecidedOffline.
  ///
  /// In en, this message translates to:
  /// **'Decided offline'**
  String get deskDecidedOffline;

  /// No description provided for @deskReasonNoDoorList.
  ///
  /// In en, this message translates to:
  /// **'No internet, and no door list to check with'**
  String get deskReasonNoDoorList;

  /// No description provided for @deskOfflineRefused.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{The server didn\'t record 1 offline scan.} other{The server didn\'t record {count} offline scans.}}'**
  String deskOfflineRefused(int count);

  /// No description provided for @deskOfflineToReview.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 offline check-in to review in the panel.} other{{count} offline check-ins to review in the panel.}}'**
  String deskOfflineToReview(int count);

  /// No description provided for @deskNoInternetDemo.
  ///
  /// In en, this message translates to:
  /// **'No internet (demo)'**
  String get deskNoInternetDemo;

  /// No description provided for @deskServerDisagrees.
  ///
  /// In en, this message translates to:
  /// **'Server: {reason}, review in the panel'**
  String deskServerDisagrees(String reason);

  /// No description provided for @branchClosedToday.
  ///
  /// In en, this message translates to:
  /// **'Closed today: {reason}'**
  String branchClosedToday(String reason);

  /// No description provided for @branchOtherHoursToday.
  ///
  /// In en, this message translates to:
  /// **'Other hours today: {hours} · {reason}'**
  String branchOtherHoursToday(String hours, String reason);

  /// No description provided for @branchHoursNextDay.
  ///
  /// In en, this message translates to:
  /// **'{hours} (next day)'**
  String branchHoursNextDay(String hours);

  /// No description provided for @branchClosuresComing.
  ///
  /// In en, this message translates to:
  /// **'Closures and other hours'**
  String get branchClosuresComing;

  /// No description provided for @branchEveryYear.
  ///
  /// In en, this message translates to:
  /// **'Every year'**
  String get branchEveryYear;

  /// No description provided for @photoChange.
  ///
  /// In en, this message translates to:
  /// **'Change your photo'**
  String get photoChange;

  /// No description provided for @photoTitle.
  ///
  /// In en, this message translates to:
  /// **'Your photo'**
  String get photoTitle;

  /// No description provided for @photoBody.
  ///
  /// In en, this message translates to:
  /// **'The desk sees it when you check in, at every gym where your number is registered.'**
  String get photoBody;

  /// No description provided for @photoTake.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get photoTake;

  /// No description provided for @photoChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get photoChoose;

  /// No description provided for @photoRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get photoRemove;

  /// No description provided for @photoSaved.
  ///
  /// In en, this message translates to:
  /// **'Your photo is saved.'**
  String get photoSaved;

  /// No description provided for @photoRemoved.
  ///
  /// In en, this message translates to:
  /// **'Your photo is removed.'**
  String get photoRemoved;

  /// No description provided for @deskMemberPhoto.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s photo'**
  String deskMemberPhoto(String name);

  /// No description provided for @deskPhotoSaved.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s photo is saved.'**
  String deskPhotoSaved(String name);

  /// No description provided for @deskPhotoRemoved.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s photo is removed.'**
  String deskPhotoRemoved(String name);

  /// No description provided for @deskTakePayment.
  ///
  /// In en, this message translates to:
  /// **'Take payment'**
  String get deskTakePayment;

  /// No description provided for @payTitle.
  ///
  /// In en, this message translates to:
  /// **'Payment from {name}'**
  String payTitle(String name);

  /// No description provided for @payBody.
  ///
  /// In en, this message translates to:
  /// **'Record money the member paid at the desk, or text them a link to pay online.'**
  String get payBody;

  /// No description provided for @payWhat.
  ///
  /// In en, this message translates to:
  /// **'What they are paying for'**
  String get payWhat;

  /// No description provided for @payAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount'**
  String get payAmountLabel;

  /// No description provided for @payAmountHelp.
  ///
  /// In en, this message translates to:
  /// **'Up to {due} is due'**
  String payAmountHelp(String due);

  /// No description provided for @payAmountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter an amount like 500 or 500.50.'**
  String get payAmountInvalid;

  /// No description provided for @payMethod.
  ///
  /// In en, this message translates to:
  /// **'How they paid'**
  String get payMethod;

  /// No description provided for @payCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get payCash;

  /// No description provided for @payTelebirr.
  ///
  /// In en, this message translates to:
  /// **'telebirr'**
  String get payTelebirr;

  /// No description provided for @payCbeBirr.
  ///
  /// In en, this message translates to:
  /// **'CBE Birr'**
  String get payCbeBirr;

  /// No description provided for @payBankTransfer.
  ///
  /// In en, this message translates to:
  /// **'Bank transfer'**
  String get payBankTransfer;

  /// No description provided for @payReference.
  ///
  /// In en, this message translates to:
  /// **'Transaction number'**
  String get payReference;

  /// No description provided for @payReferenceHelp.
  ///
  /// In en, this message translates to:
  /// **'From the payment confirmation'**
  String get payReferenceHelp;

  /// No description provided for @payPaidOn.
  ///
  /// In en, this message translates to:
  /// **'Paid on'**
  String get payPaidOn;

  /// No description provided for @payToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get payToday;

  /// No description provided for @paySummary.
  ///
  /// In en, this message translates to:
  /// **'{amount} by {method} from {name} · {left} left'**
  String paySummary(String amount, String method, String name, String left);

  /// No description provided for @paySummaryPaidOff.
  ///
  /// In en, this message translates to:
  /// **'{amount} by {method} from {name} · paid in full'**
  String paySummaryPaidOff(String amount, String method, String name);

  /// No description provided for @payRecord.
  ///
  /// In en, this message translates to:
  /// **'Record payment'**
  String get payRecord;

  /// No description provided for @payRecorded.
  ///
  /// In en, this message translates to:
  /// **'Receipt {receipt} · {amount}'**
  String payRecorded(String receipt, String amount);

  /// No description provided for @payTextLink.
  ///
  /// In en, this message translates to:
  /// **'Text a pay link instead'**
  String get payTextLink;

  /// No description provided for @payTextAgain.
  ///
  /// In en, this message translates to:
  /// **'Text the pay link again'**
  String get payTextAgain;

  /// No description provided for @payLinkOpen.
  ///
  /// In en, this message translates to:
  /// **'A pay link for this is already open.'**
  String get payLinkOpen;

  /// No description provided for @payLinkTexted.
  ///
  /// In en, this message translates to:
  /// **'Pay link texted to {phone}'**
  String payLinkTexted(String phone);

  /// No description provided for @payNothingDue.
  ///
  /// In en, this message translates to:
  /// **'Nothing is due for {name} here. What they owe may be at another branch.'**
  String payNothingDue(String name);

  /// No description provided for @deskSellPlan.
  ///
  /// In en, this message translates to:
  /// **'Sell a plan'**
  String get deskSellPlan;

  /// No description provided for @deskRenew.
  ///
  /// In en, this message translates to:
  /// **'Renew'**
  String get deskRenew;

  /// No description provided for @sellTitle.
  ///
  /// In en, this message translates to:
  /// **'A plan for {name}'**
  String sellTitle(String name);

  /// No description provided for @sellBody.
  ///
  /// In en, this message translates to:
  /// **'Renew the member or sell them another plan. Payment comes next.'**
  String get sellBody;

  /// No description provided for @sellPlan.
  ///
  /// In en, this message translates to:
  /// **'Plan'**
  String get sellPlan;

  /// No description provided for @sellCurrentPlan.
  ///
  /// In en, this message translates to:
  /// **'Current plan'**
  String get sellCurrentPlan;

  /// No description provided for @sellNoPlans.
  ///
  /// In en, this message translates to:
  /// **'This gym has no plans on sale. Add one in the staff panel.'**
  String get sellNoPlans;

  /// No description provided for @sellLengthDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String sellLengthDays(int count);

  /// No description provided for @sellLengthWeeks.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 week} other{{count} weeks}}'**
  String sellLengthWeeks(int count);

  /// No description provided for @sellLengthMonths.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 month} other{{count} months}}'**
  String sellLengthMonths(int count);

  /// No description provided for @sellLengthYears.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 year} other{{count} years}}'**
  String sellLengthYears(int count);

  /// No description provided for @sellVisits.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 visit} other{{count} visits}}'**
  String sellVisits(int count);

  /// No description provided for @sellStarts.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get sellStarts;

  /// No description provided for @sellFirstFreeDay.
  ///
  /// In en, this message translates to:
  /// **'The first free day'**
  String get sellFirstFreeDay;

  /// No description provided for @sellStartsHelp.
  ///
  /// In en, this message translates to:
  /// **'Today, or the day after their current plan ends.'**
  String get sellStartsHelp;

  /// No description provided for @sellPrice.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get sellPrice;

  /// No description provided for @sellPromoCode.
  ///
  /// In en, this message translates to:
  /// **'Promo code'**
  String get sellPromoCode;

  /// No description provided for @sellPromoCodeHint.
  ///
  /// In en, this message translates to:
  /// **'If they have one'**
  String get sellPromoCodeHint;

  /// No description provided for @sellDiscount.
  ///
  /// In en, this message translates to:
  /// **'Discount'**
  String get sellDiscount;

  /// No description provided for @sellDiscountHint.
  ///
  /// In en, this message translates to:
  /// **'500 or 10%'**
  String get sellDiscountHint;

  /// No description provided for @sellDiscountHelp.
  ///
  /// In en, this message translates to:
  /// **'Instead of a promo code; owners and managers only.'**
  String get sellDiscountHelp;

  /// No description provided for @sellDiscountReason.
  ///
  /// In en, this message translates to:
  /// **'Why the discount'**
  String get sellDiscountReason;

  /// No description provided for @sellSummary.
  ///
  /// In en, this message translates to:
  /// **'{plan} for {name} · {price}, or less with their discount group or promo code'**
  String sellSummary(String plan, String name, String price);

  /// No description provided for @sellSummaryDiscount.
  ///
  /// In en, this message translates to:
  /// **'{plan} for {name} · {price}, less your discount'**
  String sellSummaryDiscount(String plan, String name, String price);

  /// No description provided for @sellConfirm.
  ///
  /// In en, this message translates to:
  /// **'Sell plan'**
  String get sellConfirm;

  /// No description provided for @sellDone.
  ///
  /// In en, this message translates to:
  /// **'{plan} sold to {name} · {from} – {to} · {price}'**
  String sellDone(
    String plan,
    String name,
    String from,
    String to,
    String price,
  );

  /// No description provided for @deskAddMember.
  ///
  /// In en, this message translates to:
  /// **'Add member'**
  String get deskAddMember;

  /// No description provided for @newMemberTitle.
  ///
  /// In en, this message translates to:
  /// **'New member'**
  String get newMemberTitle;

  /// No description provided for @newMemberBody.
  ///
  /// In en, this message translates to:
  /// **'Their home branch will be {branch}. A plan and payment come next.'**
  String newMemberBody(String branch);

  /// No description provided for @newMemberWho.
  ///
  /// In en, this message translates to:
  /// **'Who they are'**
  String get newMemberWho;

  /// No description provided for @newMemberWhoHelp.
  ///
  /// In en, this message translates to:
  /// **'Their name and phone are needed; they sign in to the app with this phone.'**
  String get newMemberWhoHelp;

  /// No description provided for @newMemberName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get newMemberName;

  /// No description provided for @newMemberPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get newMemberPhone;

  /// No description provided for @newMemberPhoneHelp.
  ///
  /// In en, this message translates to:
  /// **'Like 0911 234 567'**
  String get newMemberPhoneHelp;

  /// No description provided for @newMemberFindThem.
  ///
  /// In en, this message translates to:
  /// **'Find them instead'**
  String get newMemberFindThem;

  /// No description provided for @newMemberFemale.
  ///
  /// In en, this message translates to:
  /// **'Female'**
  String get newMemberFemale;

  /// No description provided for @newMemberMale.
  ///
  /// In en, this message translates to:
  /// **'Male'**
  String get newMemberMale;

  /// No description provided for @newMemberBirthday.
  ///
  /// In en, this message translates to:
  /// **'Date of birth'**
  String get newMemberBirthday;

  /// No description provided for @newMemberOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get newMemberOptional;

  /// No description provided for @newMemberMessages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get newMemberMessages;

  /// No description provided for @newMemberMessagesHelp.
  ///
  /// In en, this message translates to:
  /// **'The language of their texts and app notifications.'**
  String get newMemberMessagesHelp;

  /// No description provided for @newMemberEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get newMemberEmail;

  /// No description provided for @newMemberEmergency.
  ///
  /// In en, this message translates to:
  /// **'Emergency contact'**
  String get newMemberEmergency;

  /// No description provided for @newMemberEmergencyHelp.
  ///
  /// In en, this message translates to:
  /// **'Optional; fill both or neither.'**
  String get newMemberEmergencyHelp;

  /// No description provided for @newMemberContactName.
  ///
  /// In en, this message translates to:
  /// **'Contact\'s name'**
  String get newMemberContactName;

  /// No description provided for @newMemberContactPhone.
  ///
  /// In en, this message translates to:
  /// **'Contact\'s phone'**
  String get newMemberContactPhone;

  /// No description provided for @newMemberAdd.
  ///
  /// In en, this message translates to:
  /// **'Add member'**
  String get newMemberAdd;

  /// No description provided for @newMemberAdded.
  ///
  /// In en, this message translates to:
  /// **'{name} is a member now.'**
  String newMemberAdded(String name);

  /// No description provided for @welcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Next: their photo, so the desk knows them, and a plan to get in.'**
  String get welcomeBody;

  /// No description provided for @welcomePhotoHelp.
  ///
  /// In en, this message translates to:
  /// **'Shown when they check in.'**
  String get welcomePhotoHelp;

  /// No description provided for @welcomePhotoTaken.
  ///
  /// In en, this message translates to:
  /// **'Photo taken'**
  String get welcomePhotoTaken;

  /// No description provided for @welcomePlanHelp.
  ///
  /// In en, this message translates to:
  /// **'Then take the payment.'**
  String get welcomePlanHelp;

  /// No description provided for @welcomeLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get welcomeLater;

  /// No description provided for @deskMembershipAction.
  ///
  /// In en, this message translates to:
  /// **'Membership'**
  String get deskMembershipAction;

  /// No description provided for @deskMembershipTitle.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s membership'**
  String deskMembershipTitle(String name);

  /// No description provided for @deskMembershipBody.
  ///
  /// In en, this message translates to:
  /// **'Change the plan, freeze it while they\'re away, end a freeze, or cancel it.'**
  String get deskMembershipBody;

  /// No description provided for @deskNoRunningMembership.
  ///
  /// In en, this message translates to:
  /// **'No membership running or to come. Sell them a plan.'**
  String get deskNoRunningMembership;

  /// No description provided for @deskStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get deskStatusActive;

  /// No description provided for @deskStatusFrozen.
  ///
  /// In en, this message translates to:
  /// **'Frozen'**
  String get deskStatusFrozen;

  /// No description provided for @deskStatusUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Starts later'**
  String get deskStatusUpcoming;

  /// No description provided for @deskFreezeDaysUsed.
  ///
  /// In en, this message translates to:
  /// **'Freeze days: {used} of {allowed} used'**
  String deskFreezeDaysUsed(int used, int allowed);

  /// No description provided for @deskFrozenFrom.
  ///
  /// In en, this message translates to:
  /// **'Frozen {from} – {to}'**
  String deskFrozenFrom(String from, String to);

  /// No description provided for @deskEndFreeze.
  ///
  /// In en, this message translates to:
  /// **'End freeze'**
  String get deskEndFreeze;

  /// No description provided for @deskRemoveFreeze.
  ///
  /// In en, this message translates to:
  /// **'Remove freeze'**
  String get deskRemoveFreeze;

  /// No description provided for @deskKeepFreeze.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get deskKeepFreeze;

  /// No description provided for @deskEndFreezeTitle.
  ///
  /// In en, this message translates to:
  /// **'End the freeze today?'**
  String get deskEndFreezeTitle;

  /// No description provided for @deskEndFreezeBody.
  ///
  /// In en, this message translates to:
  /// **'They can come in from today, and the plan ends sooner by the days left until {to}.'**
  String deskEndFreezeBody(String to);

  /// No description provided for @deskRemoveFreezeTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this freeze?'**
  String get deskRemoveFreezeTitle;

  /// No description provided for @deskRemoveFreezeBody.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{The plan ends 1 day sooner.} other{The plan ends {days} days sooner.}}'**
  String deskRemoveFreezeBody(int days);

  /// No description provided for @deskFreezeEnded.
  ///
  /// In en, this message translates to:
  /// **'The freeze is ended.'**
  String get deskFreezeEnded;

  /// No description provided for @deskFreezeRemoved.
  ///
  /// In en, this message translates to:
  /// **'The freeze is removed.'**
  String get deskFreezeRemoved;

  /// No description provided for @deskFreezeTitle.
  ///
  /// In en, this message translates to:
  /// **'Freeze {plan}'**
  String deskFreezeTitle(String plan);

  /// No description provided for @deskFreezeBody.
  ///
  /// In en, this message translates to:
  /// **'They can\'t come in on these days, and the plan ends that many days later.'**
  String get deskFreezeBody;

  /// No description provided for @deskFreezeSummary.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{1 day} other{{days} days}} · the plan will now end on {date}'**
  String deskFreezeSummary(int days, String date);

  /// No description provided for @deskFreezeDaysLeft.
  ///
  /// In en, this message translates to:
  /// **'{left, plural, =0{No freeze days left on this plan.} =1{1 freeze day left on this plan.} other{{left} freeze days left on this plan.}}'**
  String deskFreezeDaysLeft(int left);

  /// No description provided for @deskFreezeOverAllowanceOwner.
  ///
  /// In en, this message translates to:
  /// **'{left, plural, =1{More than the 1 freeze day left; as an owner or manager you can still freeze it.} other{More than the {left} freeze days left; as an owner or manager you can still freeze it.}}'**
  String deskFreezeOverAllowanceOwner(int left);

  /// No description provided for @deskFreezeReason.
  ///
  /// In en, this message translates to:
  /// **'Why'**
  String get deskFreezeReason;

  /// No description provided for @deskFrozen.
  ///
  /// In en, this message translates to:
  /// **'The membership is frozen.'**
  String get deskFrozen;

  /// No description provided for @deskCancelMembership.
  ///
  /// In en, this message translates to:
  /// **'Cancel membership'**
  String get deskCancelMembership;

  /// No description provided for @deskKeepMembership.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get deskKeepMembership;

  /// No description provided for @deskCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel {plan}?'**
  String deskCancelTitle(String plan);

  /// No description provided for @deskCancelBody.
  ///
  /// In en, this message translates to:
  /// **'They won\'t be let in on it any more. Any refund is made in the staff panel.'**
  String get deskCancelBody;

  /// No description provided for @deskCancelReason.
  ///
  /// In en, this message translates to:
  /// **'Why it is cancelled'**
  String get deskCancelReason;

  /// No description provided for @deskCancelled.
  ///
  /// In en, this message translates to:
  /// **'The membership is cancelled.'**
  String get deskCancelled;

  /// No description provided for @deskEndFreezeAction.
  ///
  /// In en, this message translates to:
  /// **'End freeze'**
  String get deskEndFreezeAction;

  /// No description provided for @errorGymPaused.
  ///
  /// In en, this message translates to:
  /// **'This gym is paused for now.'**
  String get errorGymPaused;

  /// No description provided for @gymPausedTag.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get gymPausedTag;

  /// No description provided for @gymPausedMember.
  ///
  /// In en, this message translates to:
  /// **'This gym is paused for now. Ask at the gym.'**
  String get gymPausedMember;

  /// No description provided for @gymPausedStaff.
  ///
  /// In en, this message translates to:
  /// **'This gym is paused. Contact the platform to switch it back on. Scans made now are kept and sent once it is back.'**
  String get gymPausedStaff;

  /// No description provided for @paymentMethodCash.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get paymentMethodCash;

  /// No description provided for @paymentMethodTelebirr.
  ///
  /// In en, this message translates to:
  /// **'telebirr'**
  String get paymentMethodTelebirr;

  /// No description provided for @paymentMethodCbeBirr.
  ///
  /// In en, this message translates to:
  /// **'CBE Birr'**
  String get paymentMethodCbeBirr;

  /// No description provided for @paymentMethodBankTransfer.
  ///
  /// In en, this message translates to:
  /// **'Bank transfer'**
  String get paymentMethodBankTransfer;

  /// No description provided for @paymentMethodChapa.
  ///
  /// In en, this message translates to:
  /// **'Chapa'**
  String get paymentMethodChapa;

  /// No description provided for @paymentMethodBroughtIn.
  ///
  /// In en, this message translates to:
  /// **'Paid before'**
  String get paymentMethodBroughtIn;

  /// No description provided for @deskPauseDemo.
  ///
  /// In en, this message translates to:
  /// **'Pause the gym (demo)'**
  String get deskPauseDemo;

  /// No description provided for @memberPageTitle.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get memberPageTitle;

  /// No description provided for @memberStatusEnded.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get memberStatusEnded;

  /// No description provided for @memberStatusCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get memberStatusCancelled;

  /// No description provided for @memberStatusNoPlan.
  ///
  /// In en, this message translates to:
  /// **'No plan'**
  String get memberStatusNoPlan;

  /// No description provided for @memberMemberships.
  ///
  /// In en, this message translates to:
  /// **'Memberships'**
  String get memberMemberships;

  /// No description provided for @memberNoMemberships.
  ///
  /// In en, this message translates to:
  /// **'No membership yet.'**
  String get memberNoMemberships;

  /// No description provided for @memberPayments.
  ///
  /// In en, this message translates to:
  /// **'Payments'**
  String get memberPayments;

  /// No description provided for @memberNoPayments.
  ///
  /// In en, this message translates to:
  /// **'No payments yet.'**
  String get memberNoPayments;

  /// No description provided for @memberRefund.
  ///
  /// In en, this message translates to:
  /// **'Refund'**
  String get memberRefund;

  /// No description provided for @memberVoided.
  ///
  /// In en, this message translates to:
  /// **'Voided'**
  String get memberVoided;

  /// No description provided for @memberVisits.
  ///
  /// In en, this message translates to:
  /// **'Visits'**
  String get memberVisits;

  /// No description provided for @memberNoVisits.
  ///
  /// In en, this message translates to:
  /// **'No visits yet.'**
  String get memberNoVisits;

  /// No description provided for @memberLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get memberLoadMore;

  /// No description provided for @memberDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get memberDetails;

  /// No description provided for @memberGender.
  ///
  /// In en, this message translates to:
  /// **'Gender'**
  String get memberGender;

  /// No description provided for @memberLanguage.
  ///
  /// In en, this message translates to:
  /// **'Messages in'**
  String get memberLanguage;

  /// No description provided for @memberOpenPage.
  ///
  /// In en, this message translates to:
  /// **'Member page'**
  String get memberOpenPage;

  /// No description provided for @editMember.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get editMember;

  /// No description provided for @editMemberTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit {name}'**
  String editMemberTitle(String name);

  /// No description provided for @editMemberBody.
  ///
  /// In en, this message translates to:
  /// **'Fix their details. An empty field is cleared.'**
  String get editMemberBody;

  /// No description provided for @editMemberSave.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get editMemberSave;

  /// No description provided for @editMemberSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved.'**
  String get editMemberSaved;

  /// No description provided for @editMemberPhoneNote.
  ///
  /// In en, this message translates to:
  /// **'They sign in to the app with this number, so it changes for them too.'**
  String get editMemberPhoneNote;

  /// No description provided for @editMemberHomeBranch.
  ///
  /// In en, this message translates to:
  /// **'Home branch'**
  String get editMemberHomeBranch;

  /// No description provided for @editMemberHomeBranchHelp.
  ///
  /// In en, this message translates to:
  /// **'Where they usually come.'**
  String get editMemberHomeBranchHelp;

  /// No description provided for @editMemberPhoneTaken.
  ///
  /// In en, this message translates to:
  /// **'{phone} is another member\'s number. Find them in Desk search.'**
  String editMemberPhoneTaken(String phone);

  /// No description provided for @numbersMonthByMonth.
  ///
  /// In en, this message translates to:
  /// **'Month by month'**
  String get numbersMonthByMonth;

  /// No description provided for @insightsTitle.
  ///
  /// In en, this message translates to:
  /// **'Month by month'**
  String get insightsTitle;

  /// No description provided for @insightsTabMoney.
  ///
  /// In en, this message translates to:
  /// **'Money'**
  String get insightsTabMoney;

  /// No description provided for @insightsTabRenewals.
  ///
  /// In en, this message translates to:
  /// **'Renewals'**
  String get insightsTabRenewals;

  /// No description provided for @insightsTabBusyHours.
  ///
  /// In en, this message translates to:
  /// **'Busy hours'**
  String get insightsTabBusyHours;

  /// No description provided for @insightsTabMembers.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get insightsTabMembers;

  /// No description provided for @insightsMonths.
  ///
  /// In en, this message translates to:
  /// **'{count} months'**
  String insightsMonths(int count);

  /// No description provided for @insightsMoneyTotal.
  ///
  /// In en, this message translates to:
  /// **'Taken in the last {count} months, net of refunds'**
  String insightsMoneyTotal(int count);

  /// No description provided for @insightsByPlan.
  ///
  /// In en, this message translates to:
  /// **'By plan'**
  String get insightsByPlan;

  /// No description provided for @insightsByMethod.
  ///
  /// In en, this message translates to:
  /// **'By how they paid'**
  String get insightsByMethod;

  /// No description provided for @insightsRenewalRate.
  ///
  /// In en, this message translates to:
  /// **'Renewal rate'**
  String get insightsRenewalRate;

  /// No description provided for @insightsRenewedMeans.
  ///
  /// In en, this message translates to:
  /// **'Renewed: a new plan within 14 days of the old one ending.'**
  String get insightsRenewedMeans;

  /// No description provided for @insightsRenewed.
  ///
  /// In en, this message translates to:
  /// **'Renewed'**
  String get insightsRenewed;

  /// No description provided for @insightsLapsed.
  ///
  /// In en, this message translates to:
  /// **'Didn\'t renew'**
  String get insightsLapsed;

  /// No description provided for @insightsWaiting.
  ///
  /// In en, this message translates to:
  /// **'Not decided yet'**
  String get insightsWaiting;

  /// No description provided for @insightsCheckIns.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 check-in let in} other{{count} check-ins let in}}'**
  String insightsCheckIns(int count);

  /// No description provided for @insightsBusiest.
  ///
  /// In en, this message translates to:
  /// **'Busiest: {day} {hour}'**
  String insightsBusiest(String day, String hour);

  /// No description provided for @insightsActive.
  ///
  /// In en, this message translates to:
  /// **'Members at the month\'s end'**
  String get insightsActive;

  /// No description provided for @insightsNew.
  ///
  /// In en, this message translates to:
  /// **'New members'**
  String get insightsNew;

  /// No description provided for @insightsNewUnder.
  ///
  /// In en, this message translates to:
  /// **'Under each bar: new members that month.'**
  String get insightsNewUnder;

  /// No description provided for @insightsPacks.
  ///
  /// In en, this message translates to:
  /// **'Visit packs that ended'**
  String get insightsPacks;

  /// No description provided for @insightsPacksEnded.
  ///
  /// In en, this message translates to:
  /// **'Packs ended'**
  String get insightsPacksEnded;

  /// No description provided for @insightsVisitsUsed.
  ///
  /// In en, this message translates to:
  /// **'Visits used of those bought'**
  String get insightsVisitsUsed;

  /// No description provided for @insightsPacksLeft.
  ///
  /// In en, this message translates to:
  /// **'Ended with visits left'**
  String get insightsPacksLeft;

  /// No description provided for @insightsNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing in these months yet.'**
  String get insightsNone;

  /// No description provided for @insightsCsvInPanel.
  ///
  /// In en, this message translates to:
  /// **'To download these figures, open Reports › Insights in the staff panel.'**
  String get insightsCsvInPanel;

  /// No description provided for @errorGymClosed.
  ///
  /// In en, this message translates to:
  /// **'This gym has left the app.'**
  String get errorGymClosed;

  /// No description provided for @deviceStaffApp.
  ///
  /// In en, this message translates to:
  /// **'Staff app'**
  String get deviceStaffApp;

  /// No description provided for @gymClosedMember.
  ///
  /// In en, this message translates to:
  /// **'This gym has left the app. Your history there is kept by the gym.'**
  String get gymClosedMember;

  /// No description provided for @gymClosedTag.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get gymClosedTag;

  /// No description provided for @myData.
  ///
  /// In en, this message translates to:
  /// **'Download my data'**
  String get myData;

  /// No description provided for @myDataHint.
  ///
  /// In en, this message translates to:
  /// **'Everything this gym holds about you, as a ZIP file to save or share.'**
  String get myDataHint;

  /// No description provided for @myDataReady.
  ///
  /// In en, this message translates to:
  /// **'Your data is ready to save or share.'**
  String get myDataReady;

  /// No description provided for @gymClosedStaff.
  ///
  /// In en, this message translates to:
  /// **'This gym has left the platform. Its owners can download its data from the staff panel. Scans made now aren\'t kept.'**
  String get gymClosedStaff;

  /// No description provided for @numbersInsideNow.
  ///
  /// In en, this message translates to:
  /// **'Inside now'**
  String get numbersInsideNow;

  /// No description provided for @numbersInsideNowHint.
  ///
  /// In en, this message translates to:
  /// **'let in during the last {minutes} minutes'**
  String numbersInsideNowHint(int minutes);

  /// No description provided for @deskTopicTurnedAway.
  ///
  /// In en, this message translates to:
  /// **'Members turned away at the door'**
  String get deskTopicTurnedAway;

  /// No description provided for @memberData.
  ///
  /// In en, this message translates to:
  /// **'Member\'s data'**
  String get memberData;

  /// No description provided for @memberDataPreparing.
  ///
  /// In en, this message translates to:
  /// **'Getting the member\'s data…'**
  String get memberDataPreparing;

  /// No description provided for @memberDataReady.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s data is ready to hand over.'**
  String memberDataReady(String name);

  /// No description provided for @cashMenu.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get cashMenu;

  /// No description provided for @cashTitle.
  ///
  /// In en, this message translates to:
  /// **'Cash'**
  String get cashTitle;

  /// No description provided for @cashCloseTitle.
  ///
  /// In en, this message translates to:
  /// **'Close my cash'**
  String get cashCloseTitle;

  /// No description provided for @cashCloseBody.
  ///
  /// In en, this message translates to:
  /// **'Count the cash you took at each branch since your last count. Telebirr, CBE Birr and bank transfers aren\'t counted.'**
  String get cashCloseBody;

  /// No description provided for @cashCounted.
  ///
  /// In en, this message translates to:
  /// **'Counted'**
  String get cashCounted;

  /// No description provided for @cashMatches.
  ///
  /// In en, this message translates to:
  /// **'Matches'**
  String get cashMatches;

  /// No description provided for @cashShort.
  ///
  /// In en, this message translates to:
  /// **'{amount} short'**
  String cashShort(String amount);

  /// No description provided for @cashOver.
  ///
  /// In en, this message translates to:
  /// **'{amount} over'**
  String cashOver(String amount);

  /// No description provided for @cashNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get cashNote;

  /// No description provided for @cashNoteNeeded.
  ///
  /// In en, this message translates to:
  /// **'Why it\'s off (needed)'**
  String get cashNoteNeeded;

  /// No description provided for @cashClose.
  ///
  /// In en, this message translates to:
  /// **'Close my cash'**
  String get cashClose;

  /// No description provided for @cashClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed: {counted} counted · {difference}'**
  String cashClosed(String counted, String difference);

  /// No description provided for @cashCountsTitle.
  ///
  /// In en, this message translates to:
  /// **'Counts'**
  String get cashCountsTitle;

  /// No description provided for @cashAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get cashAll;

  /// No description provided for @cashToCheck.
  ///
  /// In en, this message translates to:
  /// **'To check'**
  String get cashToCheck;

  /// No description provided for @cashNoCounts.
  ///
  /// In en, this message translates to:
  /// **'No counts yet.'**
  String get cashNoCounts;

  /// No description provided for @cashCountedOf.
  ///
  /// In en, this message translates to:
  /// **'{counted} counted of {expected}'**
  String cashCountedOf(String counted, String expected);

  /// No description provided for @cashChecked.
  ///
  /// In en, this message translates to:
  /// **'Checked'**
  String get cashChecked;

  /// No description provided for @cashCheckTitle.
  ///
  /// In en, this message translates to:
  /// **'Check {name}\'s count?'**
  String cashCheckTitle(String name);

  /// No description provided for @cashCheckNote.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get cashCheckNote;

  /// No description provided for @cashCheck.
  ///
  /// In en, this message translates to:
  /// **'Mark checked'**
  String get cashCheck;

  /// No description provided for @trainingTitle.
  ///
  /// In en, this message translates to:
  /// **'Personal training'**
  String get trainingTitle;

  /// No description provided for @trainingNoneBody.
  ///
  /// In en, this message translates to:
  /// **'Train one to one with a trainer of the gym.'**
  String get trainingNoneBody;

  /// No description provided for @trainingBuy.
  ///
  /// In en, this message translates to:
  /// **'Buy personal training'**
  String get trainingBuy;

  /// No description provided for @trainingShopSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sessions with the trainer you choose, at the branch you choose.'**
  String get trainingShopSubtitle;

  /// No description provided for @trainingWith.
  ///
  /// In en, this message translates to:
  /// **'With {trainer}'**
  String trainingWith(String trainer);

  /// No description provided for @trainingLeftToBook.
  ///
  /// In en, this message translates to:
  /// **'{left} of {count} sessions left to book'**
  String trainingLeftToBook(int left, int count);

  /// No description provided for @trainingUsedBooked.
  ///
  /// In en, this message translates to:
  /// **'{used} used · {booked} booked'**
  String trainingUsedBooked(int used, int booked);

  /// No description provided for @trainingStatusUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Starts soon'**
  String get trainingStatusUpcoming;

  /// No description provided for @trainingStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get trainingStatusActive;

  /// No description provided for @trainingStatusUsedUp.
  ///
  /// In en, this message translates to:
  /// **'Used up'**
  String get trainingStatusUsedUp;

  /// No description provided for @trainingStatusExpired.
  ///
  /// In en, this message translates to:
  /// **'Ended'**
  String get trainingStatusExpired;

  /// No description provided for @trainingOwes.
  ///
  /// In en, this message translates to:
  /// **'{amount} still owed'**
  String trainingOwes(String amount);

  /// No description provided for @trainingAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask for a session'**
  String get trainingAsk;

  /// No description provided for @trainingAskTitle.
  ///
  /// In en, this message translates to:
  /// **'Ask {trainer} for a session'**
  String trainingAskTitle(String trainer);

  /// No description provided for @trainingAskLength.
  ///
  /// In en, this message translates to:
  /// **'How long'**
  String get trainingAskLength;

  /// No description provided for @trainingMinutes.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String trainingMinutes(int minutes);

  /// No description provided for @trainingAskDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get trainingAskDay;

  /// No description provided for @trainingAskTime.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get trainingAskTime;

  /// No description provided for @trainingNoFreeTime.
  ///
  /// In en, this message translates to:
  /// **'{trainer} has no free time that day. Try another day.'**
  String trainingNoFreeTime(String trainer);

  /// No description provided for @trainingPickTime.
  ///
  /// In en, this message translates to:
  /// **'Choose a time'**
  String get trainingPickTime;

  /// No description provided for @trainingAskSend.
  ///
  /// In en, this message translates to:
  /// **'Ask for {day}, {time}'**
  String trainingAskSend(String day, String time);

  /// No description provided for @trainingAsked.
  ///
  /// In en, this message translates to:
  /// **'Asked. {trainer} will confirm or decline it.'**
  String trainingAsked(String trainer);

  /// No description provided for @trainingSessionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Sessions'**
  String get trainingSessionsTitle;

  /// No description provided for @trainingNoSessions.
  ///
  /// In en, this message translates to:
  /// **'No sessions yet.'**
  String get trainingNoSessions;

  /// No description provided for @sessionRequested.
  ///
  /// In en, this message translates to:
  /// **'Waiting for the trainer'**
  String get sessionRequested;

  /// No description provided for @sessionBooked.
  ///
  /// In en, this message translates to:
  /// **'Booked'**
  String get sessionBooked;

  /// No description provided for @sessionDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get sessionDone;

  /// No description provided for @sessionNoShow.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get sessionNoShow;

  /// No description provided for @sessionDeclined.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get sessionDeclined;

  /// No description provided for @sessionWhen.
  ///
  /// In en, this message translates to:
  /// **'{day} · {time} · {minutes} min'**
  String sessionWhen(String day, String time, int minutes);

  /// No description provided for @sessionCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this session?'**
  String get sessionCancelTitle;

  /// No description provided for @sessionCancelConfirm.
  ///
  /// In en, this message translates to:
  /// **'Cancel session'**
  String get sessionCancelConfirm;

  /// No description provided for @sessionKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get sessionKeep;

  /// No description provided for @sessionCancelled.
  ///
  /// In en, this message translates to:
  /// **'Session cancelled.'**
  String get sessionCancelled;

  /// No description provided for @trainingPackageSummary.
  ///
  /// In en, this message translates to:
  /// **'{sessions} sessions · use within {days} days'**
  String trainingPackageSummary(int sessions, int days);

  /// No description provided for @trainingPerSession.
  ///
  /// In en, this message translates to:
  /// **'{price} a session'**
  String trainingPerSession(String price);

  /// No description provided for @trainingPickBranch.
  ///
  /// In en, this message translates to:
  /// **'Branch'**
  String get trainingPickBranch;

  /// No description provided for @trainingPickTrainer.
  ///
  /// In en, this message translates to:
  /// **'Trainer'**
  String get trainingPickTrainer;

  /// No description provided for @trainingNoTrainers.
  ///
  /// In en, this message translates to:
  /// **'No trainer at this branch yet.'**
  String get trainingNoTrainers;

  /// No description provided for @trainingBuyAtDesk.
  ///
  /// In en, this message translates to:
  /// **'This gym doesn\'t take payments in the app yet. Buy training at the front desk.'**
  String get trainingBuyAtDesk;

  /// No description provided for @trainingStartsWhenPaid.
  ///
  /// In en, this message translates to:
  /// **'Your training starts the day you pay.'**
  String get trainingStartsWhenPaid;

  /// No description provided for @topicTraining.
  ///
  /// In en, this message translates to:
  /// **'Personal training'**
  String get topicTraining;

  /// No description provided for @topicTrainingHint.
  ///
  /// In en, this message translates to:
  /// **'Sessions booked, declined or cancelled, reminders, and goals reached'**
  String get topicTrainingHint;

  /// No description provided for @classesTitle.
  ///
  /// In en, this message translates to:
  /// **'Group classes'**
  String get classesTitle;

  /// No description provided for @classesTimetableHint.
  ///
  /// In en, this message translates to:
  /// **'Book a place in a class in the next two weeks.'**
  String get classesTimetableHint;

  /// No description provided for @classesNone.
  ///
  /// In en, this message translates to:
  /// **'No classes in the next two weeks.'**
  String get classesNone;

  /// No description provided for @classPlacesLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 place left} other{{count} places left}}'**
  String classPlacesLeft(int count);

  /// No description provided for @classFull.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get classFull;

  /// No description provided for @classWaitingCount.
  ///
  /// In en, this message translates to:
  /// **'{count} waiting'**
  String classWaitingCount(int count);

  /// No description provided for @classBook.
  ///
  /// In en, this message translates to:
  /// **'Book a place'**
  String get classBook;

  /// No description provided for @classJoinWaitlist.
  ///
  /// In en, this message translates to:
  /// **'Join the waiting list'**
  String get classJoinWaitlist;

  /// No description provided for @classUsesPass.
  ///
  /// In en, this message translates to:
  /// **'Uses your {pass} pass'**
  String classUsesPass(String pass);

  /// No description provided for @classYouAreBooked.
  ///
  /// In en, this message translates to:
  /// **'You\'re booked'**
  String get classYouAreBooked;

  /// No description provided for @classYouAreWaiting.
  ///
  /// In en, this message translates to:
  /// **'You\'re on the waiting list'**
  String get classYouAreWaiting;

  /// No description provided for @classYouCame.
  ///
  /// In en, this message translates to:
  /// **'You came'**
  String get classYouCame;

  /// No description provided for @classGiveUp.
  ///
  /// In en, this message translates to:
  /// **'Give up your place'**
  String get classGiveUp;

  /// No description provided for @classLeaveWaitlist.
  ///
  /// In en, this message translates to:
  /// **'Leave the waiting list'**
  String get classLeaveWaitlist;

  /// No description provided for @classGiveUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Give up your place?'**
  String get classGiveUpTitle;

  /// No description provided for @classLeaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave the waiting list?'**
  String get classLeaveTitle;

  /// No description provided for @classBooked.
  ///
  /// In en, this message translates to:
  /// **'Your place is booked.'**
  String get classBooked;

  /// No description provided for @classWaiting.
  ///
  /// In en, this message translates to:
  /// **'You\'re on the waiting list. We\'ll let you know if a place frees up.'**
  String get classWaiting;

  /// No description provided for @classGivenUp.
  ///
  /// In en, this message translates to:
  /// **'Your place is given up.'**
  String get classGivenUp;

  /// No description provided for @classLeftWaitlist.
  ///
  /// In en, this message translates to:
  /// **'You left the waiting list.'**
  String get classLeftWaitlist;

  /// No description provided for @visitsHeld.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 held for a booked class} other{{count} held for booked classes}}'**
  String visitsHeld(int count);

  /// No description provided for @topicClasses.
  ///
  /// In en, this message translates to:
  /// **'Group classes'**
  String get topicClasses;

  /// No description provided for @topicClassesHint.
  ///
  /// In en, this message translates to:
  /// **'A place from the waiting list, classes moved or cancelled, reminders and class passes'**
  String get topicClassesHint;

  /// No description provided for @classPassesTitle.
  ///
  /// In en, this message translates to:
  /// **'Class passes'**
  String get classPassesTitle;

  /// No description provided for @classPassBuy.
  ///
  /// In en, this message translates to:
  /// **'Buy a class pass'**
  String get classPassBuy;

  /// No description provided for @classPassNoneBody.
  ///
  /// In en, this message translates to:
  /// **'Book classes your plan doesn\'t include.'**
  String get classPassNoneBody;

  /// No description provided for @classPassShopSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Classes to book within so many days, at the branch you choose.'**
  String get classPassShopSubtitle;

  /// No description provided for @classPassSummary.
  ///
  /// In en, this message translates to:
  /// **'{classes, plural, =1{1 class} other{{classes} classes}} · use within {days} days'**
  String classPassSummary(int classes, int days);

  /// No description provided for @classPassPerClass.
  ///
  /// In en, this message translates to:
  /// **'{price} a class'**
  String classPassPerClass(String price);

  /// No description provided for @classPassOnly.
  ///
  /// In en, this message translates to:
  /// **'Only {classes}'**
  String classPassOnly(String classes);

  /// No description provided for @classPassEveryClass.
  ///
  /// In en, this message translates to:
  /// **'Every class'**
  String get classPassEveryClass;

  /// No description provided for @classPassBuyAtDesk.
  ///
  /// In en, this message translates to:
  /// **'This gym doesn\'t take payments in the app yet. Buy a class pass at the front desk.'**
  String get classPassBuyAtDesk;

  /// No description provided for @classPassStartsWhenPaid.
  ///
  /// In en, this message translates to:
  /// **'Your pass starts the day you pay.'**
  String get classPassStartsWhenPaid;

  /// No description provided for @classPassLeftToBook.
  ///
  /// In en, this message translates to:
  /// **'{left} of {count} classes left to book'**
  String classPassLeftToBook(int left, int count);

  /// No description provided for @classPassBooked.
  ///
  /// In en, this message translates to:
  /// **'{count} booked'**
  String classPassBooked(int count);

  /// No description provided for @promoYourCodes.
  ///
  /// In en, this message translates to:
  /// **'Your codes'**
  String get promoYourCodes;

  /// No description provided for @promoOff.
  ///
  /// In en, this message translates to:
  /// **'{discount} off'**
  String promoOff(String discount);

  /// No description provided for @promoUntil.
  ///
  /// In en, this message translates to:
  /// **'until {date}'**
  String promoUntil(String date);

  /// No description provided for @progressTitle.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progressTitle;

  /// No description provided for @progressCardEmpty.
  ///
  /// In en, this message translates to:
  /// **'Track your weight, waist and more, and set goals.'**
  String get progressCardEmpty;

  /// No description provided for @progressRecord.
  ///
  /// In en, this message translates to:
  /// **'Record measurements'**
  String get progressRecord;

  /// No description provided for @progressDay.
  ///
  /// In en, this message translates to:
  /// **'Day'**
  String get progressDay;

  /// No description provided for @progressNote.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get progressNote;

  /// No description provided for @progressSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get progressSave;

  /// No description provided for @progressSaved.
  ///
  /// In en, this message translates to:
  /// **'Measurements recorded.'**
  String get progressSaved;

  /// No description provided for @progressMore.
  ///
  /// In en, this message translates to:
  /// **'More measures'**
  String get progressMore;

  /// No description provided for @progressGoals.
  ///
  /// In en, this message translates to:
  /// **'Goals'**
  String get progressGoals;

  /// No description provided for @progressSetGoal.
  ///
  /// In en, this message translates to:
  /// **'Set a goal'**
  String get progressSetGoal;

  /// No description provided for @progressStopGoal.
  ///
  /// In en, this message translates to:
  /// **'Stop the goal'**
  String get progressStopGoal;

  /// No description provided for @progressStopGoalTitle.
  ///
  /// In en, this message translates to:
  /// **'Stop following this goal?'**
  String get progressStopGoalTitle;

  /// No description provided for @progressGoalStopped.
  ///
  /// In en, this message translates to:
  /// **'Goal stopped.'**
  String get progressGoalStopped;

  /// No description provided for @progressGoalSet.
  ///
  /// In en, this message translates to:
  /// **'Goal set.'**
  String get progressGoalSet;

  /// No description provided for @progressGoalBy.
  ///
  /// In en, this message translates to:
  /// **'by {date}'**
  String progressGoalBy(String date);

  /// No description provided for @progressGoalSetBy.
  ///
  /// In en, this message translates to:
  /// **'Set by {name}'**
  String progressGoalSetBy(String name);

  /// No description provided for @progressGoalActive.
  ///
  /// In en, this message translates to:
  /// **'On the way'**
  String get progressGoalActive;

  /// No description provided for @progressGoalReached.
  ///
  /// In en, this message translates to:
  /// **'Goal reached'**
  String get progressGoalReached;

  /// No description provided for @progressGoalMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get progressGoalMissed;

  /// No description provided for @progressGoalStatusStopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped'**
  String get progressGoalStatusStopped;

  /// No description provided for @progressGoalMeasure.
  ///
  /// In en, this message translates to:
  /// **'Measure'**
  String get progressGoalMeasure;

  /// No description provided for @progressGoalTarget.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get progressGoalTarget;

  /// No description provided for @progressGoalByOptional.
  ///
  /// In en, this message translates to:
  /// **'By a day (optional)'**
  String get progressGoalByOptional;

  /// No description provided for @progressGoalNoDay.
  ///
  /// In en, this message translates to:
  /// **'No day'**
  String get progressGoalNoDay;

  /// No description provided for @progressGoalNeedsMeasurement.
  ///
  /// In en, this message translates to:
  /// **'Record a measurement first: a goal starts from it.'**
  String get progressGoalNeedsMeasurement;

  /// No description provided for @progressMeasurements.
  ///
  /// In en, this message translates to:
  /// **'Measurements'**
  String get progressMeasurements;

  /// No description provided for @progressNoMeasurements.
  ///
  /// In en, this message translates to:
  /// **'No measurements yet.'**
  String get progressNoMeasurements;

  /// No description provided for @progressRecordedBy.
  ///
  /// In en, this message translates to:
  /// **'Recorded by {name}'**
  String progressRecordedBy(String name);

  /// No description provided for @progressDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get progressDelete;

  /// No description provided for @progressDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this measurement?'**
  String get progressDeleteTitle;

  /// No description provided for @progressDeleted.
  ///
  /// In en, this message translates to:
  /// **'Measurement deleted.'**
  String get progressDeleted;

  /// No description provided for @deskRaiseInvoice.
  ///
  /// In en, this message translates to:
  /// **'Raise invoice'**
  String get deskRaiseInvoice;

  /// No description provided for @deskInvoiceFor.
  ///
  /// In en, this message translates to:
  /// **'Invoice to {name}'**
  String deskInvoiceFor(String name);

  /// No description provided for @deskInvoiceBody.
  ///
  /// In en, this message translates to:
  /// **'For anything besides plans: a locker, a towel, a lost key. The member is told, and pays here or in the app.'**
  String get deskInvoiceBody;

  /// No description provided for @deskInvoicePriceList.
  ///
  /// In en, this message translates to:
  /// **'From the price list'**
  String get deskInvoicePriceList;

  /// No description provided for @deskInvoiceSomethingElse.
  ///
  /// In en, this message translates to:
  /// **'Something else'**
  String get deskInvoiceSomethingElse;

  /// No description provided for @deskInvoiceLineFor.
  ///
  /// In en, this message translates to:
  /// **'What it is for'**
  String get deskInvoiceLineFor;

  /// No description provided for @deskInvoiceLinePrice.
  ///
  /// In en, this message translates to:
  /// **'Price each'**
  String get deskInvoiceLinePrice;

  /// No description provided for @deskInvoiceMore.
  ///
  /// In en, this message translates to:
  /// **'One more'**
  String get deskInvoiceMore;

  /// No description provided for @deskInvoiceFewer.
  ///
  /// In en, this message translates to:
  /// **'One fewer'**
  String get deskInvoiceFewer;

  /// No description provided for @deskInvoiceRemoveLine.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get deskInvoiceRemoveLine;

  /// No description provided for @deskInvoiceNoDueDate.
  ///
  /// In en, this message translates to:
  /// **'No due date'**
  String get deskInvoiceNoDueDate;

  /// No description provided for @deskInvoiceNoteHelp.
  ///
  /// In en, this message translates to:
  /// **'Shown to the member with the invoice'**
  String get deskInvoiceNoteHelp;

  /// No description provided for @deskInvoiceRaised.
  ///
  /// In en, this message translates to:
  /// **'Invoice {number} raised for {total}.'**
  String deskInvoiceRaised(String number, String total);

  /// No description provided for @deskInvoiceLineMissing.
  ///
  /// In en, this message translates to:
  /// **'Say what each line is for, and its price.'**
  String get deskInvoiceLineMissing;

  /// No description provided for @deskInvoiceNone.
  ///
  /// In en, this message translates to:
  /// **'No invoices yet.'**
  String get deskInvoiceNone;

  /// No description provided for @deskInvoicesNoneHere.
  ///
  /// In en, this message translates to:
  /// **'No invoices here.'**
  String get deskInvoicesNoneHere;

  /// No description provided for @deskCancelInvoice.
  ///
  /// In en, this message translates to:
  /// **'Cancel invoice'**
  String get deskCancelInvoice;

  /// No description provided for @deskCancelInvoiceTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel invoice {number}?'**
  String deskCancelInvoiceTitle(String number);

  /// No description provided for @deskCancelInvoiceBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing more is owed on it, and the member no longer sees it as due.'**
  String get deskCancelInvoiceBody;

  /// No description provided for @deskInvoiceCancelled.
  ///
  /// In en, this message translates to:
  /// **'The invoice is cancelled.'**
  String get deskInvoiceCancelled;

  /// No description provided for @numbersOverdueInvoices.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 overdue invoice} other{{count} overdue invoices}}'**
  String numbersOverdueInvoices(int count);

  /// No description provided for @numbersSeeInvoices.
  ///
  /// In en, this message translates to:
  /// **'See invoices'**
  String get numbersSeeInvoices;

  /// No description provided for @receiptShopSale.
  ///
  /// In en, this message translates to:
  /// **'Shop sale {number}'**
  String receiptShopSale(String number);

  /// No description provided for @deskClassPlaces.
  ///
  /// In en, this message translates to:
  /// **'{booked} of {capacity} booked'**
  String deskClassPlaces(int booked, int capacity);

  /// No description provided for @deskClassCameCount.
  ///
  /// In en, this message translates to:
  /// **'{came} of {booked} came'**
  String deskClassCameCount(int came, int booked);

  /// No description provided for @deskClassNoTrainer.
  ///
  /// In en, this message translates to:
  /// **'No trainer yet'**
  String get deskClassNoTrainer;

  /// No description provided for @deskClassesNoneThisDay.
  ///
  /// In en, this message translates to:
  /// **'No classes at this branch this day.'**
  String get deskClassesNoneThisDay;

  /// No description provided for @deskClassTitle.
  ///
  /// In en, this message translates to:
  /// **'Group class'**
  String get deskClassTitle;

  /// No description provided for @deskClassMembers.
  ///
  /// In en, this message translates to:
  /// **'Members booked'**
  String get deskClassMembers;

  /// No description provided for @deskClassNobody.
  ///
  /// In en, this message translates to:
  /// **'Nobody booked yet.'**
  String get deskClassNobody;

  /// No description provided for @deskClassWaitingList.
  ///
  /// In en, this message translates to:
  /// **'Waiting list'**
  String get deskClassWaitingList;

  /// No description provided for @deskClassInTheApp.
  ///
  /// In en, this message translates to:
  /// **'Booked in the app'**
  String get deskClassInTheApp;

  /// No description provided for @deskClassMarkHint.
  ///
  /// In en, this message translates to:
  /// **'Who came can be marked once the class has started.'**
  String get deskClassMarkHint;

  /// No description provided for @deskClassCame.
  ///
  /// In en, this message translates to:
  /// **'Came'**
  String get deskClassCame;

  /// No description provided for @deskClassNoShow.
  ///
  /// In en, this message translates to:
  /// **'No-show'**
  String get deskClassNoShow;

  /// No description provided for @deskClassNotMarked.
  ///
  /// In en, this message translates to:
  /// **'Not marked'**
  String get deskClassNotMarked;

  /// No description provided for @deskClassMarkRest.
  ///
  /// In en, this message translates to:
  /// **'Mark the rest no-show'**
  String get deskClassMarkRest;

  /// No description provided for @deskClassBookMember.
  ///
  /// In en, this message translates to:
  /// **'Book a member'**
  String get deskClassBookMember;

  /// No description provided for @deskClassBookTitle.
  ///
  /// In en, this message translates to:
  /// **'Book a member: {name}'**
  String deskClassBookTitle(String name);

  /// No description provided for @deskClassBookBody.
  ///
  /// In en, this message translates to:
  /// **'Their plan or a class pass has to include it.'**
  String get deskClassBookBody;

  /// No description provided for @deskClassBookFull.
  ///
  /// In en, this message translates to:
  /// **'It is full. They join the waiting list, and get a place if one frees up.'**
  String get deskClassBookFull;

  /// No description provided for @deskClassBook.
  ///
  /// In en, this message translates to:
  /// **'Book'**
  String get deskClassBook;

  /// No description provided for @deskClassAlreadyIn.
  ///
  /// In en, this message translates to:
  /// **'Already in this class'**
  String get deskClassAlreadyIn;

  /// No description provided for @deskClassMemberBooked.
  ///
  /// In en, this message translates to:
  /// **'{name} is booked.'**
  String deskClassMemberBooked(String name);

  /// No description provided for @deskClassMemberWaiting.
  ///
  /// In en, this message translates to:
  /// **'{name} is on the waiting list.'**
  String deskClassMemberWaiting(String name);

  /// No description provided for @deskClassGiveUp.
  ///
  /// In en, this message translates to:
  /// **'Give up the place'**
  String get deskClassGiveUp;

  /// No description provided for @deskClassGiveUpTitle.
  ///
  /// In en, this message translates to:
  /// **'Give up {name}\'s place?'**
  String deskClassGiveUpTitle(String name);

  /// No description provided for @deskClassGiveUpBody.
  ///
  /// In en, this message translates to:
  /// **'It opens for another member. The first one waiting gets it.'**
  String get deskClassGiveUpBody;

  /// No description provided for @deskClassTakeOffList.
  ///
  /// In en, this message translates to:
  /// **'Take off the list'**
  String get deskClassTakeOffList;

  /// No description provided for @deskClassTakeOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Take {name} off the waiting list?'**
  String deskClassTakeOffTitle(String name);

  /// No description provided for @deskClassTakeOffBody.
  ///
  /// In en, this message translates to:
  /// **'They no longer get a place if one frees up.'**
  String get deskClassTakeOffBody;

  /// No description provided for @deskClassGivenUp.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s place is given up.'**
  String deskClassGivenUp(String name);

  /// No description provided for @deskClassPassedOn.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s place goes to {next}.'**
  String deskClassPassedOn(String name, String next);

  /// No description provided for @deskClassTakenOff.
  ///
  /// In en, this message translates to:
  /// **'{name} is off the waiting list.'**
  String deskClassTakenOff(String name);

  /// No description provided for @deskCancelClass.
  ///
  /// In en, this message translates to:
  /// **'Cancel class'**
  String get deskCancelClass;

  /// No description provided for @deskCancelClassTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this class?'**
  String get deskCancelClassTitle;

  /// No description provided for @deskCancelClassBody.
  ///
  /// In en, this message translates to:
  /// **'Everyone booked or waiting is told. A cancelled class can\'t be put back.'**
  String get deskCancelClassBody;

  /// No description provided for @deskClassCancelled.
  ///
  /// In en, this message translates to:
  /// **'The class is cancelled.'**
  String get deskClassCancelled;

  /// No description provided for @deskClassCancelledBecause.
  ///
  /// In en, this message translates to:
  /// **'Cancelled: {reason}'**
  String deskClassCancelledBecause(String reason);

  /// No description provided for @deskOpenClass.
  ///
  /// In en, this message translates to:
  /// **'Open the class'**
  String get deskOpenClass;

  /// No description provided for @deskTopicClasses.
  ///
  /// In en, this message translates to:
  /// **'Classes left without a trainer'**
  String get deskTopicClasses;

  /// No description provided for @deskSellClassPass.
  ///
  /// In en, this message translates to:
  /// **'Sell class pass'**
  String get deskSellClassPass;

  /// No description provided for @deskSellClassPassTitle.
  ///
  /// In en, this message translates to:
  /// **'A class pass for {name}'**
  String deskSellClassPassTitle(String name);

  /// No description provided for @deskSellClassPassBody.
  ///
  /// In en, this message translates to:
  /// **'Group classes their plan doesn\'t include. Payment comes next.'**
  String get deskSellClassPassBody;

  /// No description provided for @deskNoClassPasses.
  ///
  /// In en, this message translates to:
  /// **'No class passes are on sale at this branch. Add one in the staff panel.'**
  String get deskNoClassPasses;

  /// No description provided for @deskClassPass.
  ///
  /// In en, this message translates to:
  /// **'Class pass'**
  String get deskClassPass;

  /// No description provided for @deskClassPassCovers.
  ///
  /// In en, this message translates to:
  /// **'Covers'**
  String get deskClassPassCovers;

  /// No description provided for @deskClassPassLeft.
  ///
  /// In en, this message translates to:
  /// **'Classes left to book'**
  String get deskClassPassLeft;

  /// No description provided for @deskClassPassUse.
  ///
  /// In en, this message translates to:
  /// **'Used and booked'**
  String get deskClassPassUse;

  /// No description provided for @deskClassPassRuns.
  ///
  /// In en, this message translates to:
  /// **'Runs'**
  String get deskClassPassRuns;

  /// No description provided for @deskCancelClassPass.
  ///
  /// In en, this message translates to:
  /// **'Cancel class pass'**
  String get deskCancelClassPass;

  /// No description provided for @deskCancelClassPassBody.
  ///
  /// In en, this message translates to:
  /// **'It books no more classes and owes nothing. Places already booked stay. Any refund is made in the staff panel.'**
  String get deskCancelClassPassBody;

  /// No description provided for @deskClassPassCancelled.
  ///
  /// In en, this message translates to:
  /// **'The class pass is cancelled.'**
  String get deskClassPassCancelled;

  /// No description provided for @deskMembersTraining.
  ///
  /// In en, this message translates to:
  /// **'Members\' training'**
  String get deskMembersTraining;

  /// No description provided for @deskMembersTrainingNone.
  ///
  /// In en, this message translates to:
  /// **'Nobody has training running. Sell it from a member\'s page.'**
  String get deskMembersTrainingNone;

  /// No description provided for @deskSessionsAsked.
  ///
  /// In en, this message translates to:
  /// **'Asked for in the app'**
  String get deskSessionsAsked;

  /// No description provided for @deskSessionsToMark.
  ///
  /// In en, this message translates to:
  /// **'Still to mark, from the last two weeks'**
  String get deskSessionsToMark;

  /// No description provided for @deskSessionsNoneThisDay.
  ///
  /// In en, this message translates to:
  /// **'No sessions this day.'**
  String get deskSessionsNoneThisDay;

  /// No description provided for @deskSessionMarkDone.
  ///
  /// In en, this message translates to:
  /// **'Mark done'**
  String get deskSessionMarkDone;

  /// No description provided for @deskSessionMarkNoShow.
  ///
  /// In en, this message translates to:
  /// **'Mark no-show'**
  String get deskSessionMarkNoShow;

  /// No description provided for @deskSessionDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Mark {name}\'s session done?'**
  String deskSessionDoneTitle(String name);

  /// No description provided for @deskSessionNoShowTitle.
  ///
  /// In en, this message translates to:
  /// **'Mark {name} a no-show?'**
  String deskSessionNoShowTitle(String name);

  /// No description provided for @deskSessionMarkBody.
  ///
  /// In en, this message translates to:
  /// **'It uses one of their sessions, and can\'t be changed afterwards.'**
  String get deskSessionMarkBody;

  /// No description provided for @deskSessionMarkedDone.
  ///
  /// In en, this message translates to:
  /// **'Marked done.'**
  String get deskSessionMarkedDone;

  /// No description provided for @deskSessionMarkedNoShow.
  ///
  /// In en, this message translates to:
  /// **'Marked no-show.'**
  String get deskSessionMarkedNoShow;

  /// No description provided for @deskSessionConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get deskSessionConfirm;

  /// No description provided for @deskSessionConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Session confirmed. The member is told.'**
  String get deskSessionConfirmed;

  /// No description provided for @deskSessionDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get deskSessionDecline;

  /// No description provided for @deskSessionDeclineTitle.
  ///
  /// In en, this message translates to:
  /// **'Decline {name}\'s session?'**
  String deskSessionDeclineTitle(String name);

  /// No description provided for @deskSessionDeclineBody.
  ///
  /// In en, this message translates to:
  /// **'The member is told {trainer} can\'t take it, and asks for another time.'**
  String deskSessionDeclineBody(String trainer);

  /// No description provided for @deskSessionWasDeclined.
  ///
  /// In en, this message translates to:
  /// **'Session declined. The member is told.'**
  String get deskSessionWasDeclined;

  /// No description provided for @deskSessionCancelBody.
  ///
  /// In en, this message translates to:
  /// **'The session goes back to their training, and the member is told.'**
  String get deskSessionCancelBody;

  /// No description provided for @deskWithTrainer.
  ///
  /// In en, this message translates to:
  /// **'with {trainer}'**
  String deskWithTrainer(String trainer);

  /// No description provided for @deskSessionsLeft.
  ///
  /// In en, this message translates to:
  /// **'Sessions left to book'**
  String get deskSessionsLeft;

  /// No description provided for @deskBookSession.
  ///
  /// In en, this message translates to:
  /// **'Book a session'**
  String get deskBookSession;

  /// No description provided for @deskBookSessionTitle.
  ///
  /// In en, this message translates to:
  /// **'A session for {name} with {trainer}'**
  String deskBookSessionTitle(String name, String trainer);

  /// No description provided for @deskBookOtherDay.
  ///
  /// In en, this message translates to:
  /// **'Another day'**
  String get deskBookOtherDay;

  /// No description provided for @deskSessionNote.
  ///
  /// In en, this message translates to:
  /// **'A note for the trainer, such as what to work on'**
  String get deskSessionNote;

  /// No description provided for @deskBookSessionAt.
  ///
  /// In en, this message translates to:
  /// **'Book {day}, {time}'**
  String deskBookSessionAt(String day, String time);

  /// No description provided for @deskSessionBookedFor.
  ///
  /// In en, this message translates to:
  /// **'Session booked for {day}, {time}. The member is told.'**
  String deskSessionBookedFor(String day, String time);

  /// No description provided for @deskSellTraining.
  ///
  /// In en, this message translates to:
  /// **'Sell training'**
  String get deskSellTraining;

  /// No description provided for @deskSellTrainingTitle.
  ///
  /// In en, this message translates to:
  /// **'Personal training for {name}'**
  String deskSellTrainingTitle(String name);

  /// No description provided for @deskSellTrainingBody.
  ///
  /// In en, this message translates to:
  /// **'Sessions with a trainer of this branch. Payment comes next.'**
  String get deskSellTrainingBody;

  /// No description provided for @deskNoTrainingPackages.
  ///
  /// In en, this message translates to:
  /// **'No training is on sale at this branch. Add a package in the staff panel.'**
  String get deskNoTrainingPackages;

  /// No description provided for @deskTrainingPackage.
  ///
  /// In en, this message translates to:
  /// **'Package'**
  String get deskTrainingPackage;

  /// No description provided for @deskPickTrainer.
  ///
  /// In en, this message translates to:
  /// **'Pick a trainer'**
  String get deskPickTrainer;

  /// No description provided for @deskTrainersKnownHere.
  ///
  /// In en, this message translates to:
  /// **'Trainers who have training or classes at this branch. An owner or manager sees the others too.'**
  String get deskTrainersKnownHere;

  /// No description provided for @deskCancelTraining.
  ///
  /// In en, this message translates to:
  /// **'Cancel training'**
  String get deskCancelTraining;

  /// No description provided for @deskCancelTrainingBody.
  ///
  /// In en, this message translates to:
  /// **'Nothing more is owed on it and no more sessions are booked. Sessions already booked stay. Any refund is made in the staff panel.'**
  String get deskCancelTrainingBody;

  /// No description provided for @deskTrainingCancelled.
  ///
  /// In en, this message translates to:
  /// **'Training cancelled.'**
  String get deskTrainingCancelled;

  /// No description provided for @deskOpenTraining.
  ///
  /// In en, this message translates to:
  /// **'Open the training'**
  String get deskOpenTraining;

  /// No description provided for @deskTopicOffers.
  ///
  /// In en, this message translates to:
  /// **'Scheduled offers given'**
  String get deskTopicOffers;

  /// No description provided for @deskTrainerHours.
  ///
  /// In en, this message translates to:
  /// **'Trainer hours'**
  String get deskTrainerHours;

  /// No description provided for @deskMyHours.
  ///
  /// In en, this message translates to:
  /// **'My hours'**
  String get deskMyHours;

  /// No description provided for @deskMyHoursNone.
  ///
  /// In en, this message translates to:
  /// **'Your hours show here once you have training or a class at this branch.'**
  String get deskMyHoursNone;

  /// No description provided for @deskHoursWeek.
  ///
  /// In en, this message translates to:
  /// **'Every week'**
  String get deskHoursWeek;

  /// No description provided for @deskHoursAlways.
  ///
  /// In en, this message translates to:
  /// **'Whenever the branch is open'**
  String get deskHoursAlways;

  /// No description provided for @deskHoursOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get deskHoursOff;

  /// No description provided for @deskSetHours.
  ///
  /// In en, this message translates to:
  /// **'Set hours'**
  String get deskSetHours;

  /// No description provided for @deskSetHoursTitle.
  ///
  /// In en, this message translates to:
  /// **'{name}\'s hours'**
  String deskSetHoursTitle(String name);

  /// No description provided for @deskSetHoursBody.
  ///
  /// In en, this message translates to:
  /// **'Sessions are booked only in these hours. Leave every day empty to let them be booked whenever the branch is open.'**
  String get deskSetHoursBody;

  /// No description provided for @deskHoursAdd.
  ///
  /// In en, this message translates to:
  /// **'Add hours'**
  String get deskHoursAdd;

  /// No description provided for @deskHoursRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove these hours'**
  String get deskHoursRemove;

  /// No description provided for @deskHoursFrom.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get deskHoursFrom;

  /// No description provided for @deskHoursTo.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get deskHoursTo;

  /// No description provided for @deskHoursSave.
  ///
  /// In en, this message translates to:
  /// **'Save hours'**
  String get deskHoursSave;

  /// No description provided for @deskHoursSaved.
  ///
  /// In en, this message translates to:
  /// **'Hours saved for {name}.'**
  String deskHoursSaved(String name);

  /// No description provided for @deskTimeOffAhead.
  ///
  /// In en, this message translates to:
  /// **'Time off ahead'**
  String get deskTimeOffAhead;

  /// No description provided for @deskTimeOffNone.
  ///
  /// In en, this message translates to:
  /// **'No time off ahead.'**
  String get deskTimeOffNone;

  /// No description provided for @deskTimeOffAdd.
  ///
  /// In en, this message translates to:
  /// **'Add time off'**
  String get deskTimeOffAdd;

  /// No description provided for @deskTimeOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Time off for {name}'**
  String deskTimeOffTitle(String name);

  /// No description provided for @deskTimeOffBody.
  ///
  /// In en, this message translates to:
  /// **'Sessions booked or asked for on these days are cancelled, and the members are told. Classes are left without a trainer.'**
  String get deskTimeOffBody;

  /// No description provided for @deskTimeOffFirstDay.
  ///
  /// In en, this message translates to:
  /// **'First day'**
  String get deskTimeOffFirstDay;

  /// No description provided for @deskTimeOffLastDay.
  ///
  /// In en, this message translates to:
  /// **'Last day'**
  String get deskTimeOffLastDay;

  /// No description provided for @deskTimeOffReason.
  ///
  /// In en, this message translates to:
  /// **'Why, such as a holiday (if you like)'**
  String get deskTimeOffReason;

  /// No description provided for @deskTimeOffSessions.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No sessions are booked on those days.} =1{1 session on those days will be cancelled.} other{{count} sessions on those days will be cancelled.}}'**
  String deskTimeOffSessions(int count);

  /// No description provided for @deskTimeOffAdded.
  ///
  /// In en, this message translates to:
  /// **'Time off added for {name}.'**
  String deskTimeOffAdded(String name);

  /// No description provided for @deskTimeOffAddedCancelled.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Time off added for {name}. 1 session is cancelled.} other{Time off added for {name}. {count} sessions are cancelled.}}'**
  String deskTimeOffAddedCancelled(int count, String name);

  /// No description provided for @deskTimeOffRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove time off'**
  String get deskTimeOffRemove;

  /// No description provided for @deskTimeOffRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'The days become working days again. Sessions cancelled for them stay cancelled.'**
  String get deskTimeOffRemoveBody;

  /// No description provided for @deskTimeOffRemoved.
  ///
  /// In en, this message translates to:
  /// **'Time off removed.'**
  String get deskTimeOffRemoved;

  /// No description provided for @leadsTitle.
  ///
  /// In en, this message translates to:
  /// **'Leads'**
  String get leadsTitle;

  /// No description provided for @leadAdd.
  ///
  /// In en, this message translates to:
  /// **'Add lead'**
  String get leadAdd;

  /// No description provided for @leadAddBody.
  ///
  /// In en, this message translates to:
  /// **'Someone who asked about joining. If their phone already has a lead, this is added to it.'**
  String get leadAddBody;

  /// No description provided for @leadAdded.
  ///
  /// In en, this message translates to:
  /// **'Lead added.'**
  String get leadAdded;

  /// No description provided for @leadAskedAgain.
  ///
  /// In en, this message translates to:
  /// **'{name} already had a lead with this phone. It was added to their history.'**
  String leadAskedAgain(String name);

  /// No description provided for @leadAskedElsewhere.
  ///
  /// In en, this message translates to:
  /// **'{name} already has a lead at another branch. It was added to their history there.'**
  String leadAskedElsewhere(String name);

  /// No description provided for @leadsDue.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get leadsDue;

  /// No description provided for @leadsOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get leadsOpen;

  /// No description provided for @leadsNone.
  ///
  /// In en, this message translates to:
  /// **'No leads here.'**
  String get leadsNone;

  /// No description provided for @leadsNoneDue.
  ///
  /// In en, this message translates to:
  /// **'No leads to follow up today.'**
  String get leadsNoneDue;

  /// No description provided for @leadStatusNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get leadStatusNew;

  /// No description provided for @leadStatusContacted.
  ///
  /// In en, this message translates to:
  /// **'Contacted'**
  String get leadStatusContacted;

  /// No description provided for @leadStatusTrial.
  ///
  /// In en, this message translates to:
  /// **'On trial'**
  String get leadStatusTrial;

  /// No description provided for @leadStatusJoined.
  ///
  /// In en, this message translates to:
  /// **'Joined'**
  String get leadStatusJoined;

  /// No description provided for @leadStatusLost.
  ///
  /// In en, this message translates to:
  /// **'Lost'**
  String get leadStatusLost;

  /// No description provided for @leadSource.
  ///
  /// In en, this message translates to:
  /// **'Where they came from'**
  String get leadSource;

  /// No description provided for @leadSourceDesk.
  ///
  /// In en, this message translates to:
  /// **'At the desk'**
  String get leadSourceDesk;

  /// No description provided for @leadSourcePhoneCall.
  ///
  /// In en, this message translates to:
  /// **'Phone call'**
  String get leadSourcePhoneCall;

  /// No description provided for @leadSourceSocialMedia.
  ///
  /// In en, this message translates to:
  /// **'Social media'**
  String get leadSourceSocialMedia;

  /// No description provided for @leadSourceReferral.
  ///
  /// In en, this message translates to:
  /// **'Referred by someone'**
  String get leadSourceReferral;

  /// No description provided for @leadSourceOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get leadSourceOther;

  /// No description provided for @leadSourceOnlineForm.
  ///
  /// In en, this message translates to:
  /// **'Online sign-up'**
  String get leadSourceOnlineForm;

  /// No description provided for @leadKindCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get leadKindCall;

  /// No description provided for @leadKindVisit.
  ///
  /// In en, this message translates to:
  /// **'Visit'**
  String get leadKindVisit;

  /// No description provided for @leadKindNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get leadKindNote;

  /// No description provided for @leadKindSms.
  ///
  /// In en, this message translates to:
  /// **'Text message'**
  String get leadKindSms;

  /// No description provided for @leadKindSignedUp.
  ///
  /// In en, this message translates to:
  /// **'Signed up online'**
  String get leadKindSignedUp;

  /// No description provided for @leadKindTrial.
  ///
  /// In en, this message translates to:
  /// **'Trial started'**
  String get leadKindTrial;

  /// No description provided for @leadKindReopened.
  ///
  /// In en, this message translates to:
  /// **'Reopened'**
  String get leadKindReopened;

  /// No description provided for @leadBranchUnsure.
  ///
  /// In en, this message translates to:
  /// **'Not sure yet'**
  String get leadBranchUnsure;

  /// No description provided for @leadInterest.
  ///
  /// In en, this message translates to:
  /// **'What they want'**
  String get leadInterest;

  /// No description provided for @leadInterestHint.
  ///
  /// In en, this message translates to:
  /// **'A monthly plan, mornings; asked about group classes.'**
  String get leadInterestHint;

  /// No description provided for @leadFollowUp.
  ///
  /// In en, this message translates to:
  /// **'Follow-up'**
  String get leadFollowUp;

  /// No description provided for @leadFollowUpOn.
  ///
  /// In en, this message translates to:
  /// **'Follow up on'**
  String get leadFollowUpOn;

  /// No description provided for @leadFollowUpDay.
  ///
  /// In en, this message translates to:
  /// **'Follow up on {day}'**
  String leadFollowUpDay(String day);

  /// No description provided for @leadNoDay.
  ///
  /// In en, this message translates to:
  /// **'No day set'**
  String get leadNoDay;

  /// No description provided for @leadAssignedTo.
  ///
  /// In en, this message translates to:
  /// **'Assigned to'**
  String get leadAssignedTo;

  /// No description provided for @leadAssignedToName.
  ///
  /// In en, this message translates to:
  /// **'Assigned to {name}'**
  String leadAssignedToName(String name);

  /// No description provided for @leadNobody.
  ///
  /// In en, this message translates to:
  /// **'Nobody'**
  String get leadNobody;

  /// No description provided for @leadAddedOn.
  ///
  /// In en, this message translates to:
  /// **'Added'**
  String get leadAddedOn;

  /// No description provided for @leadDayBy.
  ///
  /// In en, this message translates to:
  /// **'{day} by {name}'**
  String leadDayBy(String day, String name);

  /// No description provided for @leadSentBy.
  ///
  /// In en, this message translates to:
  /// **'Sent by'**
  String get leadSentBy;

  /// No description provided for @leadWhyLost.
  ///
  /// In en, this message translates to:
  /// **'Why they were lost'**
  String get leadWhyLost;

  /// No description provided for @leadLog.
  ///
  /// In en, this message translates to:
  /// **'Log a call or note'**
  String get leadLog;

  /// No description provided for @leadLogBody.
  ///
  /// In en, this message translates to:
  /// **'What {name} said, and when to follow up next.'**
  String leadLogBody(String name);

  /// No description provided for @leadLogWhat.
  ///
  /// In en, this message translates to:
  /// **'What happened'**
  String get leadLogWhat;

  /// No description provided for @leadLogDayStays.
  ///
  /// In en, this message translates to:
  /// **'Leave it empty to keep {day}.'**
  String leadLogDayStays(String day);

  /// No description provided for @leadLogSave.
  ///
  /// In en, this message translates to:
  /// **'Log it'**
  String get leadLogSave;

  /// No description provided for @leadLogged.
  ///
  /// In en, this message translates to:
  /// **'Logged.'**
  String get leadLogged;

  /// No description provided for @leadFollowUpBody.
  ///
  /// In en, this message translates to:
  /// **'Who follows this lead up, and on which day. Leave the day empty for none.'**
  String get leadFollowUpBody;

  /// No description provided for @leadFollowUpDayBody.
  ///
  /// In en, this message translates to:
  /// **'The day to follow this lead up. Leave it empty for none.'**
  String get leadFollowUpDayBody;

  /// No description provided for @leadFollowUpSave.
  ///
  /// In en, this message translates to:
  /// **'Save follow-up'**
  String get leadFollowUpSave;

  /// No description provided for @leadFollowUpSaved.
  ///
  /// In en, this message translates to:
  /// **'Follow-up saved.'**
  String get leadFollowUpSaved;

  /// No description provided for @leadChange.
  ///
  /// In en, this message translates to:
  /// **'Change details'**
  String get leadChange;

  /// No description provided for @leadChangeBody.
  ///
  /// In en, this message translates to:
  /// **'The phone number stays: another number is another lead.'**
  String get leadChangeBody;

  /// No description provided for @leadChanged.
  ///
  /// In en, this message translates to:
  /// **'Lead changed.'**
  String get leadChanged;

  /// No description provided for @leadStartTrial.
  ///
  /// In en, this message translates to:
  /// **'Start trial'**
  String get leadStartTrial;

  /// No description provided for @leadStartTrialTitle.
  ///
  /// In en, this message translates to:
  /// **'A free trial for {name}'**
  String leadStartTrialTitle(String name);

  /// No description provided for @leadStartTrialBody.
  ///
  /// In en, this message translates to:
  /// **'Registers {name} as a member with a free membership from today, so the desk and the door let them in. One trial for each phone number.'**
  String leadStartTrialBody(String name);

  /// No description provided for @leadOnTrialNow.
  ///
  /// In en, this message translates to:
  /// **'{name} is on trial from today at {branch}.'**
  String leadOnTrialNow(String name, String branch);

  /// No description provided for @leadSellPlan.
  ///
  /// In en, this message translates to:
  /// **'Register and sell a plan'**
  String get leadSellPlan;

  /// No description provided for @leadMarkLost.
  ///
  /// In en, this message translates to:
  /// **'Mark lost'**
  String get leadMarkLost;

  /// No description provided for @leadLostTitle.
  ///
  /// In en, this message translates to:
  /// **'Mark {name} lost?'**
  String leadLostTitle(String name);

  /// No description provided for @leadLostBody.
  ///
  /// In en, this message translates to:
  /// **'They won\'t join, so nobody follows them up. You can reopen the lead later.'**
  String get leadLostBody;

  /// No description provided for @leadLostReason.
  ///
  /// In en, this message translates to:
  /// **'Why they won\'t join'**
  String get leadLostReason;

  /// No description provided for @leadKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep following up'**
  String get leadKeep;

  /// No description provided for @leadMarkedLost.
  ///
  /// In en, this message translates to:
  /// **'Lead marked lost.'**
  String get leadMarkedLost;

  /// No description provided for @leadReopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen'**
  String get leadReopen;

  /// No description provided for @leadReopened.
  ///
  /// In en, this message translates to:
  /// **'Lead reopened.'**
  String get leadReopened;

  /// No description provided for @leadHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get leadHistory;

  /// No description provided for @leadHistoryNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing logged yet.'**
  String get leadHistoryNone;

  /// No description provided for @leadOpen.
  ///
  /// In en, this message translates to:
  /// **'Open the lead'**
  String get leadOpen;

  /// No description provided for @deskTopicLeads.
  ///
  /// In en, this message translates to:
  /// **'Online sign-ups'**
  String get deskTopicLeads;

  /// No description provided for @numbersTrials.
  ///
  /// In en, this message translates to:
  /// **'Trials'**
  String get numbersTrials;

  /// No description provided for @numbersJoined.
  ///
  /// In en, this message translates to:
  /// **'Joined'**
  String get numbersJoined;

  /// No description provided for @numbersShareJoined.
  ///
  /// In en, this message translates to:
  /// **'Of the new ones, joined'**
  String get numbersShareJoined;

  /// No description provided for @numbersSeeLeads.
  ///
  /// In en, this message translates to:
  /// **'See the leads'**
  String get numbersSeeLeads;

  /// No description provided for @cashFloat.
  ///
  /// In en, this message translates to:
  /// **'Opening float'**
  String get cashFloat;

  /// No description provided for @cashTaken.
  ///
  /// In en, this message translates to:
  /// **'Cash taken'**
  String get cashTaken;

  /// No description provided for @cashPaidOut.
  ///
  /// In en, this message translates to:
  /// **'Paid out'**
  String get cashPaidOut;

  /// No description provided for @cashHandedOver.
  ///
  /// In en, this message translates to:
  /// **'Handed over'**
  String get cashHandedOver;

  /// No description provided for @cashCountParts.
  ///
  /// In en, this message translates to:
  /// **'Float {float}, paid out {paidOut}, handed over {handedOver}'**
  String cashCountParts(String float, String paidOut, String handedOver);

  /// No description provided for @cashDrawerHolds.
  ///
  /// In en, this message translates to:
  /// **'Your drawer at {branch} should hold {amount} now.'**
  String cashDrawerHolds(String branch, String amount);

  /// No description provided for @cashMoreThanHeld.
  ///
  /// In en, this message translates to:
  /// **'This is more than that; the count will show it short.'**
  String get cashMoreThanHeld;

  /// No description provided for @cashPay.
  ///
  /// In en, this message translates to:
  /// **'Pay from the drawer'**
  String get cashPay;

  /// No description provided for @cashPayBody.
  ///
  /// In en, this message translates to:
  /// **'Cash you paid today from your own drawer at {branch}. It comes off your next cash count.'**
  String cashPayBody(String branch);

  /// No description provided for @cashPayFor.
  ///
  /// In en, this message translates to:
  /// **'What it was for'**
  String get cashPayFor;

  /// No description provided for @cashNoCategories.
  ///
  /// In en, this message translates to:
  /// **'The gym has no expense categories. An owner or accountant adds them in the staff panel.'**
  String get cashNoCategories;

  /// No description provided for @cashPayee.
  ///
  /// In en, this message translates to:
  /// **'Paid to (optional)'**
  String get cashPayee;

  /// No description provided for @cashNoteOptional.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get cashNoteOptional;

  /// No description provided for @cashReceiptPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo of the receipt (optional)'**
  String get cashReceiptPhoto;

  /// No description provided for @cashSlipPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo of the deposit slip (optional)'**
  String get cashSlipPhoto;

  /// No description provided for @cashPhotoAdded.
  ///
  /// In en, this message translates to:
  /// **'Photo added'**
  String get cashPhotoAdded;

  /// No description provided for @cashRecordExpense.
  ///
  /// In en, this message translates to:
  /// **'Record expense'**
  String get cashRecordExpense;

  /// No description provided for @cashExpenseRecorded.
  ///
  /// In en, this message translates to:
  /// **'Expense recorded: {amount}.'**
  String cashExpenseRecorded(String amount);

  /// No description provided for @cashHandOver.
  ///
  /// In en, this message translates to:
  /// **'Hand over cash'**
  String get cashHandOver;

  /// No description provided for @cashHandOverBody.
  ///
  /// In en, this message translates to:
  /// **'Cash out of your drawer at {branch}, handed to an owner, manager or accountant, or banked. It comes off your next cash count.'**
  String cashHandOverBody(String branch);

  /// No description provided for @cashHandOverTo.
  ///
  /// In en, this message translates to:
  /// **'Where it goes'**
  String get cashHandOverTo;

  /// No description provided for @cashToAPerson.
  ///
  /// In en, this message translates to:
  /// **'A person'**
  String get cashToAPerson;

  /// No description provided for @cashToTheBank.
  ///
  /// In en, this message translates to:
  /// **'The bank'**
  String get cashToTheBank;

  /// No description provided for @cashHandedTo.
  ///
  /// In en, this message translates to:
  /// **'Handed to'**
  String get cashHandedTo;

  /// No description provided for @cashRecipientsKnown.
  ///
  /// In en, this message translates to:
  /// **'People handed cash before show here. For someone new, make the first handover in the staff panel.'**
  String get cashRecipientsKnown;

  /// No description provided for @cashNobodyToHandTo.
  ///
  /// In en, this message translates to:
  /// **'There is no other owner, manager or accountant to hand it to.'**
  String get cashNobodyToHandTo;

  /// No description provided for @cashBankReference.
  ///
  /// In en, this message translates to:
  /// **'Bank reference'**
  String get cashBankReference;

  /// No description provided for @cashHandOverSave.
  ///
  /// In en, this message translates to:
  /// **'Hand over'**
  String get cashHandOverSave;

  /// No description provided for @cashBankSave.
  ///
  /// In en, this message translates to:
  /// **'Record deposit'**
  String get cashBankSave;

  /// No description provided for @cashHandOverDone.
  ///
  /// In en, this message translates to:
  /// **'Handed over: {amount}. {name} is asked to confirm.'**
  String cashHandOverDone(String amount, String name);

  /// No description provided for @cashBankDone.
  ///
  /// In en, this message translates to:
  /// **'Banked: {amount}.'**
  String cashBankDone(String amount);

  /// No description provided for @cashHandovers.
  ///
  /// In en, this message translates to:
  /// **'Handovers'**
  String get cashHandovers;

  /// No description provided for @cashHandoversNone.
  ///
  /// In en, this message translates to:
  /// **'No handovers here.'**
  String get cashHandoversNone;

  /// No description provided for @cashToConfirm.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 handover waits for you to confirm} other{{count} handovers wait for you to confirm}}'**
  String cashToConfirm(int count);

  /// No description provided for @cashWaiting.
  ///
  /// In en, this message translates to:
  /// **'Not confirmed yet'**
  String get cashWaiting;

  /// No description provided for @cashLate.
  ///
  /// In en, this message translates to:
  /// **'Not confirmed within a day'**
  String get cashLate;

  /// No description provided for @cashConfirmedStatus.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get cashConfirmedStatus;

  /// No description provided for @cashBankedStatus.
  ///
  /// In en, this message translates to:
  /// **'Banked'**
  String get cashBankedStatus;

  /// No description provided for @cashGivenBy.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get cashGivenBy;

  /// No description provided for @cashWhen.
  ///
  /// In en, this message translates to:
  /// **'When'**
  String get cashWhen;

  /// No description provided for @cashInACount.
  ///
  /// In en, this message translates to:
  /// **'In a closed count'**
  String get cashInACount;

  /// No description provided for @cashYes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get cashYes;

  /// No description provided for @cashConfirmGotIt.
  ///
  /// In en, this message translates to:
  /// **'Confirm I got it'**
  String get cashConfirmGotIt;

  /// No description provided for @cashConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Got {amount} from {name}?'**
  String cashConfirmTitle(String amount, String name);

  /// No description provided for @cashConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'It can\'t be taken back once confirmed.'**
  String get cashConfirmBody;

  /// No description provided for @cashConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed.'**
  String get cashConfirmed;

  /// No description provided for @cashCancelHandover.
  ///
  /// In en, this message translates to:
  /// **'Cancel handover'**
  String get cashCancelHandover;

  /// No description provided for @cashCancelTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this handover?'**
  String get cashCancelTitle;

  /// No description provided for @cashCancelBody.
  ///
  /// In en, this message translates to:
  /// **'It no longer comes off the cash count. The money log keeps it, flagged.'**
  String get cashCancelBody;

  /// No description provided for @cashCancelled.
  ///
  /// In en, this message translates to:
  /// **'Handover cancelled.'**
  String get cashCancelled;

  /// No description provided for @cashViewSlip.
  ///
  /// In en, this message translates to:
  /// **'View slip'**
  String get cashViewSlip;

  /// No description provided for @cashOpenHandover.
  ///
  /// In en, this message translates to:
  /// **'Open the handover'**
  String get cashOpenHandover;

  /// No description provided for @cashSpent.
  ///
  /// In en, this message translates to:
  /// **'Cash spent'**
  String get cashSpent;

  /// No description provided for @cashSpentNone.
  ///
  /// In en, this message translates to:
  /// **'No cash spent yet.'**
  String get cashSpentNone;

  /// No description provided for @cashFromDrawer.
  ///
  /// In en, this message translates to:
  /// **'From the drawer'**
  String get cashFromDrawer;

  /// No description provided for @cashPaidTo.
  ///
  /// In en, this message translates to:
  /// **'Paid to {name}'**
  String cashPaidTo(String name);

  /// No description provided for @cashViewReceipt.
  ///
  /// In en, this message translates to:
  /// **'View receipt'**
  String get cashViewReceipt;

  /// No description provided for @cashVoid.
  ///
  /// In en, this message translates to:
  /// **'Void'**
  String get cashVoid;

  /// No description provided for @cashVoidTitle.
  ///
  /// In en, this message translates to:
  /// **'Void this expense?'**
  String get cashVoidTitle;

  /// No description provided for @cashVoidBody.
  ///
  /// In en, this message translates to:
  /// **'It stays listed, but no longer counts.'**
  String get cashVoidBody;

  /// No description provided for @cashVoidReason.
  ///
  /// In en, this message translates to:
  /// **'Why it is voided'**
  String get cashVoidReason;

  /// No description provided for @cashVoidDone.
  ///
  /// In en, this message translates to:
  /// **'Expense voided.'**
  String get cashVoidDone;

  /// No description provided for @cashVoided.
  ///
  /// In en, this message translates to:
  /// **'Voided: {reason}'**
  String cashVoided(String reason);

  /// No description provided for @deskTopicCash.
  ///
  /// In en, this message translates to:
  /// **'Cash handed to you'**
  String get deskTopicCash;

  /// No description provided for @shopTitle.
  ///
  /// In en, this message translates to:
  /// **'Shop'**
  String get shopTitle;

  /// No description provided for @shopSales.
  ///
  /// In en, this message translates to:
  /// **'Sales'**
  String get shopSales;

  /// No description provided for @shopStock.
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get shopStock;

  /// No description provided for @shopSell.
  ///
  /// In en, this message translates to:
  /// **'Sell products'**
  String get shopSell;

  /// No description provided for @shopSellBody.
  ///
  /// In en, this message translates to:
  /// **'Products from the shop, to a member or a walk-in. The stock at {branch} goes down.'**
  String shopSellBody(String branch);

  /// No description provided for @shopSellToBody.
  ///
  /// In en, this message translates to:
  /// **'Products from the shop for {name}. The stock at {branch} goes down.'**
  String shopSellToBody(String name, String branch);

  /// No description provided for @shopLeft.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{none left} other{{count} left}}'**
  String shopLeft(int count);

  /// No description provided for @shopNoProducts.
  ///
  /// In en, this message translates to:
  /// **'No products yet. An owner adds what the desk sells in the staff panel.'**
  String get shopNoProducts;

  /// No description provided for @shopBuyer.
  ///
  /// In en, this message translates to:
  /// **'Who buys'**
  String get shopBuyer;

  /// No description provided for @shopWalkIn.
  ///
  /// In en, this message translates to:
  /// **'Walk-in'**
  String get shopWalkIn;

  /// No description provided for @shopChooseMember.
  ///
  /// In en, this message translates to:
  /// **'Choose a member'**
  String get shopChooseMember;

  /// No description provided for @shopHowPaid.
  ///
  /// In en, this message translates to:
  /// **'How it is paid'**
  String get shopHowPaid;

  /// No description provided for @shopPayLater.
  ///
  /// In en, this message translates to:
  /// **'On an invoice, to pay later'**
  String get shopPayLater;

  /// No description provided for @shopSold.
  ///
  /// In en, this message translates to:
  /// **'Sale {sale} of {total} recorded.'**
  String shopSold(String sale, String total);

  /// No description provided for @shopSoldLater.
  ///
  /// In en, this message translates to:
  /// **'Sale {sale} of {total} recorded. It is on an invoice for {name} to pay later.'**
  String shopSoldLater(String sale, String total, String name);

  /// No description provided for @shopSaleTitle.
  ///
  /// In en, this message translates to:
  /// **'Sale {sale}'**
  String shopSaleTitle(String sale);

  /// No description provided for @shopWalkIns.
  ///
  /// In en, this message translates to:
  /// **'Walk-ins'**
  String get shopWalkIns;

  /// No description provided for @shopVoided.
  ///
  /// In en, this message translates to:
  /// **'Voided'**
  String get shopVoided;

  /// No description provided for @shopSalesNone.
  ///
  /// In en, this message translates to:
  /// **'No shop sales here.'**
  String get shopSalesNone;

  /// No description provided for @shopOnInvoice.
  ///
  /// In en, this message translates to:
  /// **'On invoice {number}'**
  String shopOnInvoice(String number);

  /// No description provided for @shopSoldTo.
  ///
  /// In en, this message translates to:
  /// **'Sold to'**
  String get shopSoldTo;

  /// No description provided for @shopSoldBy.
  ///
  /// In en, this message translates to:
  /// **'Sold by'**
  String get shopSoldBy;

  /// No description provided for @shopSoldOn.
  ///
  /// In en, this message translates to:
  /// **'Sold on'**
  String get shopSoldOn;

  /// No description provided for @shopVoid.
  ///
  /// In en, this message translates to:
  /// **'Void sale'**
  String get shopVoid;

  /// No description provided for @shopVoidTitle.
  ///
  /// In en, this message translates to:
  /// **'Void sale {sale}?'**
  String shopVoidTitle(String sale);

  /// No description provided for @shopVoidPaidBody.
  ///
  /// In en, this message translates to:
  /// **'Its payment is voided and the products go back into stock.'**
  String get shopVoidPaidBody;

  /// No description provided for @shopVoidLaterBody.
  ///
  /// In en, this message translates to:
  /// **'Its invoice is cancelled and the products go back into stock. Only while nothing is paid on the invoice.'**
  String get shopVoidLaterBody;

  /// No description provided for @shopVoidDone.
  ///
  /// In en, this message translates to:
  /// **'Sale voided. The products are back in stock.'**
  String get shopVoidDone;

  /// No description provided for @shopRunningLow.
  ///
  /// In en, this message translates to:
  /// **'Running low'**
  String get shopRunningLow;

  /// No description provided for @shopNothingLow.
  ///
  /// In en, this message translates to:
  /// **'No product is running low.'**
  String get shopNothingLow;

  /// No description provided for @shopReceive.
  ///
  /// In en, this message translates to:
  /// **'Receive delivery'**
  String get shopReceive;

  /// No description provided for @shopReceiveBody.
  ///
  /// In en, this message translates to:
  /// **'How many came of each product at {branch}. Its stock there goes up by that.'**
  String shopReceiveBody(String branch);

  /// No description provided for @shopReceiveNote.
  ///
  /// In en, this message translates to:
  /// **'Supplier, invoice number (optional)'**
  String get shopReceiveNote;

  /// No description provided for @shopReceiveNothing.
  ///
  /// In en, this message translates to:
  /// **'Add at least one product and how many came.'**
  String get shopReceiveNothing;

  /// No description provided for @shopReceived.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delivery of 1 product received.} other{Delivery of {count} products received.}}'**
  String shopReceived(int count);

  /// No description provided for @shopCount.
  ///
  /// In en, this message translates to:
  /// **'Count'**
  String get shopCount;

  /// No description provided for @shopCountTitle.
  ///
  /// In en, this message translates to:
  /// **'Count {product}'**
  String shopCountTitle(String product);

  /// No description provided for @shopCountBody.
  ///
  /// In en, this message translates to:
  /// **'How many are on the shelf at {branch}. The difference from the {expected} expected is recorded, and in the money log; a shortfall is flagged.'**
  String shopCountBody(String branch, String expected);

  /// No description provided for @shopCountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter how many there are, such as 12.'**
  String get shopCountInvalid;

  /// No description provided for @shopCountShort.
  ///
  /// In en, this message translates to:
  /// **'{count} missing'**
  String shopCountShort(int count);

  /// No description provided for @shopCountOver.
  ///
  /// In en, this message translates to:
  /// **'{count} more than expected'**
  String shopCountOver(int count);

  /// No description provided for @shopCountDone.
  ///
  /// In en, this message translates to:
  /// **'Counted {count} · {difference}'**
  String shopCountDone(int count, String difference);

  /// No description provided for @numbersShop.
  ///
  /// In en, this message translates to:
  /// **'Of that, taken at the shop'**
  String get numbersShop;

  /// No description provided for @numbersLowStock.
  ///
  /// In en, this message translates to:
  /// **'Products running low'**
  String get numbersLowStock;

  /// No description provided for @numbersSeeShop.
  ///
  /// In en, this message translates to:
  /// **'See the shop'**
  String get numbersSeeShop;

  /// No description provided for @paymentMethodMoved.
  ///
  /// In en, this message translates to:
  /// **'Moved between plans'**
  String get paymentMethodMoved;

  /// No description provided for @planChangedTo.
  ///
  /// In en, this message translates to:
  /// **'Changed to {plan}'**
  String planChangedTo(String plan);

  /// No description provided for @planChangedFrom.
  ///
  /// In en, this message translates to:
  /// **'Changed from {plan}'**
  String planChangedFrom(String plan);

  /// No description provided for @planUnusedOff.
  ///
  /// In en, this message translates to:
  /// **'You didn\'t use {amount} of it, so that was taken off.'**
  String planUnusedOff(String amount);

  /// No description provided for @planGiveBack.
  ///
  /// In en, this message translates to:
  /// **'The gym will give you back {amount}.'**
  String planGiveBack(String amount);

  /// No description provided for @receiptMovedOff.
  ///
  /// In en, this message translates to:
  /// **'{plan}: moved to your new plan'**
  String receiptMovedOff(String plan);

  /// No description provided for @receiptMovedOnto.
  ///
  /// In en, this message translates to:
  /// **'{plan}: moved from your last plan'**
  String receiptMovedOnto(String plan);

  /// No description provided for @deskChangePlan.
  ///
  /// In en, this message translates to:
  /// **'Change plan'**
  String get deskChangePlan;

  /// No description provided for @deskChangePlanTitle.
  ///
  /// In en, this message translates to:
  /// **'Change {name}\'s plan'**
  String deskChangePlanTitle(String name);

  /// No description provided for @deskChangePlanBody.
  ///
  /// In en, this message translates to:
  /// **'From {plan}, until {date}. What they paid and didn\'t use comes off the new plan\'s price.'**
  String deskChangePlanBody(String plan, String date);

  /// No description provided for @deskNewPlan.
  ///
  /// In en, this message translates to:
  /// **'New plan'**
  String get deskNewPlan;

  /// No description provided for @deskChangeNone.
  ///
  /// In en, this message translates to:
  /// **'There is no other plan on sale to change to.'**
  String get deskChangeNone;

  /// No description provided for @deskChangeComesTo.
  ///
  /// In en, this message translates to:
  /// **'What it comes to'**
  String get deskChangeComesTo;

  /// No description provided for @deskChangeUnused.
  ///
  /// In en, this message translates to:
  /// **'{plan} not used'**
  String deskChangeUnused(String plan);

  /// No description provided for @deskChangeUnusedDays.
  ///
  /// In en, this message translates to:
  /// **'{left} of {days} days'**
  String deskChangeUnusedDays(int left, int days);

  /// No description provided for @deskChangeUnusedVisits.
  ///
  /// In en, this message translates to:
  /// **'{left} of {visits} visits'**
  String deskChangeUnusedVisits(int left, int visits);

  /// No description provided for @deskChangeCredit.
  ///
  /// In en, this message translates to:
  /// **'Already paid, off the price'**
  String get deskChangeCredit;

  /// No description provided for @deskChangeToPay.
  ///
  /// In en, this message translates to:
  /// **'To pay'**
  String get deskChangeToPay;

  /// No description provided for @deskChangeToGiveBack.
  ///
  /// In en, this message translates to:
  /// **'To give back'**
  String get deskChangeToGiveBack;

  /// No description provided for @deskChangeStillOwed.
  ///
  /// In en, this message translates to:
  /// **'Still owed on {plan}, for the part used'**
  String deskChangeStillOwed(String plan);

  /// No description provided for @deskChangeQueued.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Their next membership moves to start after it.} other{Their {count} next memberships move to start after it.}}'**
  String deskChangeQueued(int count);

  /// No description provided for @deskChangePlacesLost.
  ///
  /// In en, this message translates to:
  /// **'Not in the new plan, so these places are cancelled:'**
  String get deskChangePlacesLost;

  /// No description provided for @deskChangeNeedsManager.
  ///
  /// In en, this message translates to:
  /// **'An owner or manager has to make this change, because it leaves money to give back.'**
  String get deskChangeNeedsManager;

  /// No description provided for @deskChangeDone.
  ///
  /// In en, this message translates to:
  /// **'Changed to {plan}, until {date}.'**
  String deskChangeDone(String plan, String date);

  /// No description provided for @deskChangeUnusedValue.
  ///
  /// In en, this message translates to:
  /// **'Not used: {amount}'**
  String deskChangeUnusedValue(String amount);

  /// No description provided for @deskLeftToGiveBack.
  ///
  /// In en, this message translates to:
  /// **'{amount} left to give back'**
  String deskLeftToGiveBack(String amount);

  /// No description provided for @deskGiveBack.
  ///
  /// In en, this message translates to:
  /// **'Give money back'**
  String get deskGiveBack;

  /// No description provided for @deskGiveBackTitle.
  ///
  /// In en, this message translates to:
  /// **'Give {name} money back'**
  String deskGiveBackTitle(String name);

  /// No description provided for @deskGiveBackBody.
  ///
  /// In en, this message translates to:
  /// **'Paid for {plan}, not used, and more than the new plan costs. Record it here once you have given it. Cash comes off your drawer.'**
  String deskGiveBackBody(String plan);

  /// No description provided for @deskGiveBackHow.
  ///
  /// In en, this message translates to:
  /// **'How it is given'**
  String get deskGiveBackHow;

  /// No description provided for @deskGiveBackSave.
  ///
  /// In en, this message translates to:
  /// **'Record it'**
  String get deskGiveBackSave;

  /// No description provided for @deskGivenBack.
  ///
  /// In en, this message translates to:
  /// **'{amount} given back · receipt {receipt}'**
  String deskGivenBack(String amount, String receipt);

  /// No description provided for @partsTitle.
  ///
  /// In en, this message translates to:
  /// **'Paid in parts'**
  String get partsTitle;

  /// No description provided for @partPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get partPaid;

  /// No description provided for @partLate.
  ///
  /// In en, this message translates to:
  /// **'Late'**
  String get partLate;

  /// No description provided for @partDueToday.
  ///
  /// In en, this message translates to:
  /// **'Due today'**
  String get partDueToday;

  /// No description provided for @partUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Not due yet'**
  String get partUpcoming;

  /// No description provided for @partLeft.
  ///
  /// In en, this message translates to:
  /// **'{amount} left'**
  String partLeft(String amount);

  /// No description provided for @partNextFor.
  ///
  /// In en, this message translates to:
  /// **'Next part for {name}'**
  String partNextFor(String name);

  /// No description provided for @partLateFor.
  ///
  /// In en, this message translates to:
  /// **'Late part for {name}'**
  String partLateFor(String name);

  /// No description provided for @partsDueNow.
  ///
  /// In en, this message translates to:
  /// **'Due now'**
  String get partsDueNow;

  /// No description provided for @partsInAll.
  ///
  /// In en, this message translates to:
  /// **'{amount} in all'**
  String partsInAll(String amount);

  /// No description provided for @payDueNow.
  ///
  /// In en, this message translates to:
  /// **'Pay {amount} now'**
  String payDueNow(String amount);

  /// No description provided for @payAllOfIt.
  ///
  /// In en, this message translates to:
  /// **'Pay all of it: {amount}'**
  String payAllOfIt(String amount);

  /// No description provided for @deskAgreeParts.
  ///
  /// In en, this message translates to:
  /// **'Agree parts'**
  String get deskAgreeParts;

  /// No description provided for @deskChangeParts.
  ///
  /// In en, this message translates to:
  /// **'Change parts'**
  String get deskChangeParts;

  /// No description provided for @deskAgreePartsTitle.
  ///
  /// In en, this message translates to:
  /// **'{name} pays in parts'**
  String deskAgreePartsTitle(String name);

  /// No description provided for @deskAgreePartsBody.
  ///
  /// In en, this message translates to:
  /// **'Still owed for {sale}: {owed}. The member is told, and reminded before and after each date.'**
  String deskAgreePartsBody(String sale, String owed);

  /// No description provided for @deskPartsLimit.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{You can agree 1 part at most, within {days} days.} other{You can agree {count} parts at most, the last within {days} days.}}'**
  String deskPartsLimit(int count, int days);

  /// No description provided for @deskPartsNotYours.
  ///
  /// In en, this message translates to:
  /// **'Only owners and managers agree parts here.'**
  String get deskPartsNotYours;

  /// No description provided for @deskPartsReplace.
  ///
  /// In en, this message translates to:
  /// **'These parts replace the ones agreed before.'**
  String get deskPartsReplace;

  /// No description provided for @deskPartsHowMany.
  ///
  /// In en, this message translates to:
  /// **'How many parts'**
  String get deskPartsHowMany;

  /// No description provided for @deskPartNumber.
  ///
  /// In en, this message translates to:
  /// **'Part {number}'**
  String deskPartNumber(int number);

  /// No description provided for @deskPartsEven.
  ///
  /// In en, this message translates to:
  /// **'The parts add up to what is owed.'**
  String get deskPartsEven;

  /// No description provided for @deskPartsUnder.
  ///
  /// In en, this message translates to:
  /// **'{amount} still to share out.'**
  String deskPartsUnder(String amount);

  /// No description provided for @deskPartsOver.
  ///
  /// In en, this message translates to:
  /// **'{amount} more than is owed.'**
  String deskPartsOver(String amount);

  /// No description provided for @deskPartsFill.
  ///
  /// In en, this message translates to:
  /// **'Fill in every amount.'**
  String get deskPartsFill;

  /// No description provided for @deskPartsNoteHelp.
  ///
  /// In en, this message translates to:
  /// **'For staff; the member isn\'t shown it in the app.'**
  String get deskPartsNoteHelp;

  /// No description provided for @deskPartsSave.
  ///
  /// In en, this message translates to:
  /// **'Agree'**
  String get deskPartsSave;

  /// No description provided for @deskPartsAgreed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Agreed: 1 part. The member is told.} other{Agreed: {count} parts. The member is told.}}'**
  String deskPartsAgreed(int count);

  /// No description provided for @deskPartsAgreedBy.
  ///
  /// In en, this message translates to:
  /// **'Agreed by {name}, {date}'**
  String deskPartsAgreedBy(String name, String date);

  /// No description provided for @deskEndParts.
  ///
  /// In en, this message translates to:
  /// **'End agreement'**
  String get deskEndParts;

  /// No description provided for @deskEndPartsTitle.
  ///
  /// In en, this message translates to:
  /// **'End paying in parts?'**
  String get deskEndPartsTitle;

  /// No description provided for @deskEndPartsBody.
  ///
  /// In en, this message translates to:
  /// **'What is owed stays owed, with no dates, and the member isn\'t reminded any more.'**
  String get deskEndPartsBody;

  /// No description provided for @deskEndPartsReason.
  ///
  /// In en, this message translates to:
  /// **'Why it ends'**
  String get deskEndPartsReason;

  /// No description provided for @deskPartsEnded.
  ///
  /// In en, this message translates to:
  /// **'Agreement ended.'**
  String get deskPartsEnded;

  /// No description provided for @deskLateWith.
  ///
  /// In en, this message translates to:
  /// **'Late with {amount} for {sale}, due {date}'**
  String deskLateWith(String amount, String sale, String date);

  /// No description provided for @deskNextPart.
  ///
  /// In en, this message translates to:
  /// **'Next part {amount}, due {date}'**
  String deskNextPart(String amount, String date);

  /// No description provided for @numbersLateParts.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 sale with a late part} other{{count} sales with a late part}}'**
  String numbersLateParts(int count);

  /// No description provided for @deskPartsLateOwners.
  ///
  /// In en, this message translates to:
  /// **'A part is late, so only an owner or manager can agree new dates.'**
  String get deskPartsLateOwners;

  /// No description provided for @referTitle.
  ///
  /// In en, this message translates to:
  /// **'Refer a friend'**
  String get referTitle;

  /// No description provided for @referYouGet.
  ///
  /// In en, this message translates to:
  /// **'You get'**
  String get referYouGet;

  /// No description provided for @referFriendGets.
  ///
  /// In en, this message translates to:
  /// **'Your friend gets'**
  String get referFriendGets;

  /// No description provided for @referYouGetWhen.
  ///
  /// In en, this message translates to:
  /// **'A code, once your friend\'s first plan is paid in full. It is for memberships, training and class passes, and lasts {days} days.'**
  String referYouGetWhen(int days);

  /// No description provided for @referFriendGetsWhen.
  ///
  /// In en, this message translates to:
  /// **'A code, when the gym registers them. It is for a membership, and lasts {days} days.'**
  String referFriendGetsWhen(int days);

  /// No description provided for @referYourCode.
  ///
  /// In en, this message translates to:
  /// **'Your invite code'**
  String get referYourCode;

  /// No description provided for @referHow.
  ///
  /// In en, this message translates to:
  /// **'Share your link, or have your friend give this code at the front desk.'**
  String get referHow;

  /// No description provided for @referCopyCode.
  ///
  /// In en, this message translates to:
  /// **'Copy the code'**
  String get referCopyCode;

  /// No description provided for @referCopyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy the link'**
  String get referCopyLink;

  /// No description provided for @referCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get referCopied;

  /// No description provided for @referShare.
  ///
  /// In en, this message translates to:
  /// **'Share your link'**
  String get referShare;

  /// No description provided for @referShareText.
  ///
  /// In en, this message translates to:
  /// **'I train at {gym}. Come and join me: {link}\nOr give my code at the front desk: {code}'**
  String referShareText(String gym, String link, String code);

  /// No description provided for @referShareTextOff.
  ///
  /// In en, this message translates to:
  /// **'I train at {gym}. Join with my link and get {discount} off a membership: {link}\nOr give my code at the front desk: {code}'**
  String referShareTextOff(
    String gym,
    String discount,
    String link,
    String code,
  );

  /// No description provided for @referYourFriends.
  ///
  /// In en, this message translates to:
  /// **'Your friends'**
  String get referYourFriends;

  /// No description provided for @referInvited.
  ///
  /// In en, this message translates to:
  /// **'Invited'**
  String get referInvited;

  /// No description provided for @referJoined.
  ///
  /// In en, this message translates to:
  /// **'Joined'**
  String get referJoined;

  /// No description provided for @referEarned.
  ///
  /// In en, this message translates to:
  /// **'Codes earned'**
  String get referEarned;

  /// No description provided for @referSeeCodes.
  ///
  /// In en, this message translates to:
  /// **'See your codes'**
  String get referSeeCodes;

  /// No description provided for @referOff.
  ///
  /// In en, this message translates to:
  /// **'{gym} isn\'t giving anything for inviting friends right now.'**
  String referOff(String gym);

  /// No description provided for @deskInviteCode.
  ///
  /// In en, this message translates to:
  /// **'Invite code'**
  String get deskInviteCode;

  /// No description provided for @deskSentByNobody.
  ///
  /// In en, this message translates to:
  /// **'Nobody'**
  String get deskSentByNobody;

  /// No description provided for @deskSentByHelp.
  ///
  /// In en, this message translates to:
  /// **'The member who sent them, if one did. Search by invite code, name or phone.'**
  String get deskSentByHelp;

  /// No description provided for @deskSentBySearch.
  ///
  /// In en, this message translates to:
  /// **'Invite code, name or phone'**
  String get deskSentBySearch;

  /// No description provided for @deskSentByTitle.
  ///
  /// In en, this message translates to:
  /// **'Who sent them?'**
  String get deskSentByTitle;

  /// No description provided for @deskUseInviteCode.
  ///
  /// In en, this message translates to:
  /// **'Use the invite code {code}'**
  String deskUseInviteCode(String code);

  /// No description provided for @deskSentByCode.
  ///
  /// In en, this message translates to:
  /// **'The member with the code {code}'**
  String deskSentByCode(String code);

  /// No description provided for @deskSentByClear.
  ///
  /// In en, this message translates to:
  /// **'Nobody sent them'**
  String get deskSentByClear;

  /// No description provided for @deskFriendsSent.
  ///
  /// In en, this message translates to:
  /// **'Friends they sent'**
  String get deskFriendsSent;

  /// No description provided for @deskFriendsCounts.
  ///
  /// In en, this message translates to:
  /// **'{sent} sent, {joined} joined'**
  String deskFriendsCounts(int sent, int joined);

  /// No description provided for @deskSetSender.
  ///
  /// In en, this message translates to:
  /// **'Set who sent them'**
  String get deskSetSender;

  /// No description provided for @deskSetSenderBody.
  ///
  /// In en, this message translates to:
  /// **'The member who told {name} about the gym. Set it before their first plan; it can\'t be changed afterwards.'**
  String deskSetSenderBody(String name);

  /// No description provided for @deskSenderSet.
  ///
  /// In en, this message translates to:
  /// **'{member} sent {friend}.'**
  String deskSenderSet(String member, String friend);

  /// No description provided for @deskReferHelp.
  ///
  /// In en, this message translates to:
  /// **'They share the link or the code, or a friend names them at the desk.'**
  String get deskReferHelp;

  /// No description provided for @deskProgressWho.
  ///
  /// In en, this message translates to:
  /// **'Body measurements and goals, seen only by the member, their trainers, owners and managers.'**
  String get deskProgressWho;

  /// No description provided for @deskProgressSee.
  ///
  /// In en, this message translates to:
  /// **'See their progress'**
  String get deskProgressSee;

  /// No description provided for @deskProgressEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing measured yet. Goals start from the first measurements.'**
  String get deskProgressEmpty;

  /// No description provided for @deskProgressNoGoals.
  ///
  /// In en, this message translates to:
  /// **'No goals yet.'**
  String get deskProgressNoGoals;

  /// No description provided for @deskProgressRecordHelp.
  ///
  /// In en, this message translates to:
  /// **'Fill in what was measured for {name}; leave the rest empty. A goal reached is marked and the member told.'**
  String deskProgressRecordHelp(String name);

  /// No description provided for @deskProgressGoalHelp.
  ///
  /// In en, this message translates to:
  /// **'A target for one measure, from its latest value, by a day if you like. The member is told when a measurement reaches it.'**
  String get deskProgressGoalHelp;

  /// No description provided for @deskProgressStopHelp.
  ///
  /// In en, this message translates to:
  /// **'The goal is no longer followed. It stays in the member\'s history.'**
  String get deskProgressStopHelp;

  /// No description provided for @deskProgressByMember.
  ///
  /// In en, this message translates to:
  /// **'Recorded by the member'**
  String get deskProgressByMember;

  /// No description provided for @deskProgressGoalByMember.
  ///
  /// In en, this message translates to:
  /// **'Set by the member'**
  String get deskProgressGoalByMember;

  /// No description provided for @payAtDesk.
  ///
  /// In en, this message translates to:
  /// **'Please pay at the front desk.'**
  String get payAtDesk;

  /// No description provided for @referShareCodeText.
  ///
  /// In en, this message translates to:
  /// **'I train at {gym}. Come and join me, and give my code at the front desk: {code}'**
  String referShareCodeText(String gym, String code);

  /// No description provided for @referShareCodeTextOff.
  ///
  /// In en, this message translates to:
  /// **'I train at {gym}. Join too and get {discount} off a membership: give my code at the front desk: {code}'**
  String referShareCodeTextOff(String gym, String discount, String code);

  /// No description provided for @referHowCode.
  ///
  /// In en, this message translates to:
  /// **'Have your friend give this code at the front desk when they join.'**
  String get referHowCode;

  /// No description provided for @referShareCode.
  ///
  /// In en, this message translates to:
  /// **'Share your code'**
  String get referShareCode;

  /// No description provided for @numbersInsideNowLately.
  ///
  /// In en, this message translates to:
  /// **'let in a short while ago'**
  String get numbersInsideNowLately;

  /// No description provided for @deskTimeOffAsk.
  ///
  /// In en, this message translates to:
  /// **'This gym plans shifts, so an owner or manager approves your time off.'**
  String get deskTimeOffAsk;

  /// No description provided for @deskFewerFeaturesDemo.
  ///
  /// In en, this message translates to:
  /// **'Fewer features (demo)'**
  String get deskFewerFeaturesDemo;

  /// No description provided for @cancelFreeUntil.
  ///
  /// In en, this message translates to:
  /// **'Free to cancel until {day}, {time}.'**
  String cancelFreeUntil(String day, String time);

  /// No description provided for @cancelAfterThatCosts.
  ///
  /// In en, this message translates to:
  /// **'After that it costs {fee}.'**
  String cancelAfterThatCosts(String fee);

  /// No description provided for @cancelOnceBookedCosts.
  ///
  /// In en, this message translates to:
  /// **'Once booked, cancelling costs {fee}.'**
  String cancelOnceBookedCosts(String fee);

  /// No description provided for @cancelNotOnceBooked.
  ///
  /// In en, this message translates to:
  /// **'Once booked, it can\'t be cancelled in the app.'**
  String get cancelNotOnceBooked;

  /// No description provided for @cancelNowCosts.
  ///
  /// In en, this message translates to:
  /// **'Cancelling now costs {fee}.'**
  String cancelNowCosts(String fee);

  /// No description provided for @cancelTooLate.
  ///
  /// In en, this message translates to:
  /// **'It is too late to cancel in the app. Call the gym if you can\'t come.'**
  String get cancelTooLate;

  /// No description provided for @cancelLateCosts.
  ///
  /// In en, this message translates to:
  /// **'Cancelling late costs {fee}.'**
  String cancelLateCosts(String fee);

  /// No description provided for @notComingCosts.
  ///
  /// In en, this message translates to:
  /// **'Not coming costs {fee}.'**
  String notComingCosts(String fee);

  /// No description provided for @cancelAgreeToFee.
  ///
  /// In en, this message translates to:
  /// **'It is too late to cancel free. Cancelling now costs {fee}, on an invoice due in 7 days.'**
  String cancelAgreeToFee(String fee);

  /// No description provided for @cancelForFee.
  ///
  /// In en, this message translates to:
  /// **'Cancel for {fee}'**
  String cancelForFee(String fee);

  /// No description provided for @cancelledForFee.
  ///
  /// In en, this message translates to:
  /// **'Cancelled. The invoice for {fee} is in Payments.'**
  String cancelledForFee(String fee);

  /// No description provided for @deskChargeLateFee.
  ///
  /// In en, this message translates to:
  /// **'Charge the late cancel fee: {fee}'**
  String deskChargeLateFee(String fee);

  /// No description provided for @deskChargeLateFeeHint.
  ///
  /// In en, this message translates to:
  /// **'It is too late for the member to cancel free. They get an invoice for it. Leaving it off is written in the money log.'**
  String get deskChargeLateFeeHint;

  /// No description provided for @deskLateFeeCharged.
  ///
  /// In en, this message translates to:
  /// **'They get an invoice for {fee}.'**
  String deskLateFeeCharged(String fee);

  /// No description provided for @deskLateFeeLeftOff.
  ///
  /// In en, this message translates to:
  /// **'The fee of {fee} is left off.'**
  String deskLateFeeLeftOff(String fee);

  /// No description provided for @deskClassNoShowFee.
  ///
  /// In en, this message translates to:
  /// **'Members marked as not coming are charged up to {fee} about an hour later, unless you mark that they came.'**
  String deskClassNoShowFee(String fee);

  /// No description provided for @deskSessionNoShowFee.
  ///
  /// In en, this message translates to:
  /// **'They may also be charged a fee for not coming, about an hour later.'**
  String get deskSessionNoShowFee;

  /// No description provided for @deskInvoiceByItself.
  ///
  /// In en, this message translates to:
  /// **'by itself'**
  String get deskInvoiceByItself;

  /// No description provided for @shiftsMine.
  ///
  /// In en, this message translates to:
  /// **'My shifts'**
  String get shiftsMine;

  /// No description provided for @shiftsStaffIn.
  ///
  /// In en, this message translates to:
  /// **'Staff in now'**
  String get shiftsStaffIn;

  /// No description provided for @clockIn.
  ///
  /// In en, this message translates to:
  /// **'Clock in'**
  String get clockIn;

  /// No description provided for @clockOut.
  ///
  /// In en, this message translates to:
  /// **'Clock out'**
  String get clockOut;

  /// No description provided for @clockOutSince.
  ///
  /// In en, this message translates to:
  /// **'Clock out (in since {time})'**
  String clockOutSince(String time);

  /// No description provided for @clockInAtSince.
  ///
  /// In en, this message translates to:
  /// **'You are in at {branch} since {time}.'**
  String clockInAtSince(String branch, String time);

  /// No description provided for @clockYourShift.
  ///
  /// In en, this message translates to:
  /// **'Your shift: {hours} at {branch}.'**
  String clockYourShift(String hours, String branch);

  /// No description provided for @clockNoShift.
  ///
  /// In en, this message translates to:
  /// **'You have no shift now. Your time still counts, as extra.'**
  String get clockNoShift;

  /// No description provided for @clockBranch.
  ///
  /// In en, this message translates to:
  /// **'Branch'**
  String get clockBranch;

  /// No description provided for @clockCode.
  ///
  /// In en, this message translates to:
  /// **'Code'**
  String get clockCode;

  /// No description provided for @clockCodeHint.
  ///
  /// In en, this message translates to:
  /// **'The 4 digits on the screen at the branch. They change every minute.'**
  String get clockCodeHint;

  /// No description provided for @clockCodeHintAt.
  ///
  /// In en, this message translates to:
  /// **'The 4 digits on the screen at {branch}. They change every minute.'**
  String clockCodeHintAt(String branch);

  /// No description provided for @clockedInAt.
  ///
  /// In en, this message translates to:
  /// **'Clocked in at {time}.'**
  String clockedInAt(String time);

  /// No description provided for @clockedOutAt.
  ///
  /// In en, this message translates to:
  /// **'Clocked out at {time}, after {duration}.'**
  String clockedOutAt(String time, String duration);

  /// No description provided for @clockedOut.
  ///
  /// In en, this message translates to:
  /// **'You are clocked out.'**
  String get clockedOut;

  /// No description provided for @durationHours.
  ///
  /// In en, this message translates to:
  /// **'{hours} h'**
  String durationHours(int hours);

  /// No description provided for @durationHoursMinutes.
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String durationHoursMinutes(int hours, int minutes);

  /// No description provided for @shiftNotInYet.
  ///
  /// In en, this message translates to:
  /// **'Not in yet'**
  String get shiftNotInYet;

  /// No description provided for @shiftMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get shiftMissed;

  /// No description provided for @shiftIn.
  ///
  /// In en, this message translates to:
  /// **'In'**
  String get shiftIn;

  /// No description provided for @shiftGoneOut.
  ///
  /// In en, this message translates to:
  /// **'Gone out'**
  String get shiftGoneOut;

  /// No description provided for @shiftLateBy.
  ///
  /// In en, this message translates to:
  /// **'{time} late'**
  String shiftLateBy(String time);

  /// No description provided for @shiftEarlyBy.
  ///
  /// In en, this message translates to:
  /// **'Left {time} early'**
  String shiftEarlyBy(String time);

  /// No description provided for @shiftCame.
  ///
  /// In en, this message translates to:
  /// **'In {time}'**
  String shiftCame(String time);

  /// No description provided for @shiftWent.
  ///
  /// In en, this message translates to:
  /// **'Out {time}'**
  String shiftWent(String time);

  /// No description provided for @shiftChanged.
  ///
  /// In en, this message translates to:
  /// **'Changed for this day'**
  String get shiftChanged;

  /// No description provided for @shiftSwapped.
  ///
  /// In en, this message translates to:
  /// **'Swapped with {name}'**
  String shiftSwapped(String name);

  /// No description provided for @shiftsToCome.
  ///
  /// In en, this message translates to:
  /// **'To come'**
  String get shiftsToCome;

  /// No description provided for @shiftsPast.
  ///
  /// In en, this message translates to:
  /// **'Past'**
  String get shiftsPast;

  /// No description provided for @shiftsFrom.
  ///
  /// In en, this message translates to:
  /// **'From {day}'**
  String shiftsFrom(String day);

  /// No description provided for @shiftsNone.
  ///
  /// In en, this message translates to:
  /// **'No shifts. They show here once an owner or manager sets your week.'**
  String get shiftsNone;

  /// No description provided for @shiftsNonePast.
  ///
  /// In en, this message translates to:
  /// **'You had no shifts in the last two months.'**
  String get shiftsNonePast;

  /// No description provided for @shiftsNoneFrom.
  ///
  /// In en, this message translates to:
  /// **'No shifts from that day on.'**
  String get shiftsNoneFrom;

  /// No description provided for @hoursTitle.
  ///
  /// In en, this message translates to:
  /// **'Hours worked'**
  String get hoursTitle;

  /// No description provided for @hoursMonthBefore.
  ///
  /// In en, this message translates to:
  /// **'The month before'**
  String get hoursMonthBefore;

  /// No description provided for @hoursMonthAfter.
  ///
  /// In en, this message translates to:
  /// **'The month after'**
  String get hoursMonthAfter;

  /// No description provided for @hoursWorked.
  ///
  /// In en, this message translates to:
  /// **'Worked'**
  String get hoursWorked;

  /// No description provided for @hoursPlanned.
  ///
  /// In en, this message translates to:
  /// **'Shifts so far'**
  String get hoursPlanned;

  /// No description provided for @hoursExtra.
  ///
  /// In en, this message translates to:
  /// **'Extra, outside shifts'**
  String get hoursExtra;

  /// No description provided for @hoursLate.
  ///
  /// In en, this message translates to:
  /// **'Late'**
  String get hoursLate;

  /// No description provided for @hoursLeftEarly.
  ///
  /// In en, this message translates to:
  /// **'Left early'**
  String get hoursLeftEarly;

  /// No description provided for @hoursMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get hoursMissed;

  /// No description provided for @hoursShifts.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 shift} other{{count} shifts}}'**
  String hoursShifts(int count);

  /// No description provided for @hoursTimes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 time} other{{count} times}}'**
  String hoursTimes(int count);

  /// No description provided for @hoursToCheck.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{You forgot to clock out once. Tell an owner or manager when you left.} other{You forgot to clock out {count} times. Tell an owner or manager when you left.}}'**
  String hoursToCheck(int count);

  /// No description provided for @staffInNobody.
  ///
  /// In en, this message translates to:
  /// **'Nobody is clocked in.'**
  String get staffInNobody;

  /// No description provided for @staffInHeading.
  ///
  /// In en, this message translates to:
  /// **'In now'**
  String get staffInHeading;

  /// No description provided for @staffInLate.
  ///
  /// In en, this message translates to:
  /// **'Not in yet'**
  String get staffInLate;

  /// No description provided for @staffInNobodyLate.
  ///
  /// In en, this message translates to:
  /// **'Nobody is late for a shift.'**
  String get staffInNobodyLate;

  /// No description provided for @staffInSince.
  ///
  /// In en, this message translates to:
  /// **'Since {time}'**
  String staffInSince(String time);

  /// No description provided for @roleOwner.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get roleOwner;

  /// No description provided for @roleManager.
  ///
  /// In en, this message translates to:
  /// **'Manager'**
  String get roleManager;

  /// No description provided for @roleReceptionist.
  ///
  /// In en, this message translates to:
  /// **'Receptionist'**
  String get roleReceptionist;

  /// No description provided for @roleTrainer.
  ///
  /// In en, this message translates to:
  /// **'Trainer'**
  String get roleTrainer;

  /// No description provided for @roleAccountant.
  ///
  /// In en, this message translates to:
  /// **'Accountant'**
  String get roleAccountant;

  /// No description provided for @shiftsOpen.
  ///
  /// In en, this message translates to:
  /// **'Open my shifts'**
  String get shiftsOpen;

  /// No description provided for @staffInOpen.
  ///
  /// In en, this message translates to:
  /// **'See who is in'**
  String get staffInOpen;

  /// No description provided for @deskTopicShifts.
  ///
  /// In en, this message translates to:
  /// **'Shifts'**
  String get deskTopicShifts;

  /// No description provided for @requestsTitle.
  ///
  /// In en, this message translates to:
  /// **'Time off and swaps'**
  String get requestsTitle;

  /// No description provided for @requestsTimeOff.
  ///
  /// In en, this message translates to:
  /// **'Time off'**
  String get requestsTimeOff;

  /// No description provided for @requestsSwaps.
  ///
  /// In en, this message translates to:
  /// **'Swaps'**
  String get requestsSwaps;

  /// No description provided for @requestsOpen.
  ///
  /// In en, this message translates to:
  /// **'See requests'**
  String get requestsOpen;

  /// No description provided for @requestAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask'**
  String get requestAsk;

  /// No description provided for @requestAsked.
  ///
  /// In en, this message translates to:
  /// **'Asked. You are told when it is answered.'**
  String get requestAsked;

  /// No description provided for @requestWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for an answer'**
  String get requestWaiting;

  /// No description provided for @requestApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get requestApproved;

  /// No description provided for @requestRefused.
  ///
  /// In en, this message translates to:
  /// **'Refused'**
  String get requestRefused;

  /// No description provided for @requestTakenBack.
  ///
  /// In en, this message translates to:
  /// **'Taken back'**
  String get requestTakenBack;

  /// No description provided for @requestAnsweredBy.
  ///
  /// In en, this message translates to:
  /// **'Answered by'**
  String get requestAnsweredBy;

  /// No description provided for @requestTheirAnswer.
  ///
  /// In en, this message translates to:
  /// **'Their answer'**
  String get requestTheirAnswer;

  /// No description provided for @requestApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get requestApprove;

  /// No description provided for @requestRefuse.
  ///
  /// In en, this message translates to:
  /// **'Refuse'**
  String get requestRefuse;

  /// No description provided for @requestTakeBack.
  ///
  /// In en, this message translates to:
  /// **'Take back'**
  String get requestTakeBack;

  /// No description provided for @requestApproveTitle.
  ///
  /// In en, this message translates to:
  /// **'Approve this?'**
  String get requestApproveTitle;

  /// No description provided for @requestRefuseTitle.
  ///
  /// In en, this message translates to:
  /// **'Refuse this?'**
  String get requestRefuseTitle;

  /// No description provided for @requestTakeBackTitle.
  ///
  /// In en, this message translates to:
  /// **'Take this back?'**
  String get requestTakeBackTitle;

  /// No description provided for @requestRefuseBody.
  ///
  /// In en, this message translates to:
  /// **'Their shifts stay as they are, and they are told.'**
  String get requestRefuseBody;

  /// No description provided for @requestWhy.
  ///
  /// In en, this message translates to:
  /// **'Why (if you like)'**
  String get requestWhy;

  /// No description provided for @requestWhySeen.
  ///
  /// In en, this message translates to:
  /// **'They see it.'**
  String get requestWhySeen;

  /// No description provided for @requestApprovedDone.
  ///
  /// In en, this message translates to:
  /// **'Approved. They are told.'**
  String get requestApprovedDone;

  /// No description provided for @requestRefusedDone.
  ///
  /// In en, this message translates to:
  /// **'Refused. They are told.'**
  String get requestRefusedDone;

  /// No description provided for @requestTakenBackDone.
  ///
  /// In en, this message translates to:
  /// **'Taken back.'**
  String get requestTakenBackDone;

  /// No description provided for @timeOffAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask for time off'**
  String get timeOffAsk;

  /// No description provided for @timeOffAskBody.
  ///
  /// In en, this message translates to:
  /// **'An owner or manager answers. Your shifts stay as they are until it is approved.'**
  String get timeOffAskBody;

  /// No description provided for @timeOffKind.
  ///
  /// In en, this message translates to:
  /// **'Kind'**
  String get timeOffKind;

  /// No description provided for @timeOffKindHelp.
  ///
  /// In en, this message translates to:
  /// **'Annual leave comes out of your days for the year. Only days you would have worked count.'**
  String get timeOffKindHelp;

  /// No description provided for @timeOffReasonSeen.
  ///
  /// In en, this message translates to:
  /// **'Only owners and managers see it.'**
  String get timeOffReasonSeen;

  /// No description provided for @leaveAnnual.
  ///
  /// In en, this message translates to:
  /// **'Annual leave'**
  String get leaveAnnual;

  /// No description provided for @leaveSick.
  ///
  /// In en, this message translates to:
  /// **'Sick leave'**
  String get leaveSick;

  /// No description provided for @leaveUnpaid.
  ///
  /// In en, this message translates to:
  /// **'Unpaid leave'**
  String get leaveUnpaid;

  /// No description provided for @leaveOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get leaveOther;

  /// No description provided for @leaveMineLeft.
  ///
  /// In en, this message translates to:
  /// **'Annual leave left until {day}: {left} of {allowed} days.'**
  String leaveMineLeft(String day, int left, int allowed);

  /// No description provided for @timeOffNone.
  ///
  /// In en, this message translates to:
  /// **'No time off asked for.'**
  String get timeOffNone;

  /// No description provided for @timeOffNoneToAnswer.
  ///
  /// In en, this message translates to:
  /// **'No time off asked for. What the staff you manage ask for shows here.'**
  String get timeOffNoneToAnswer;

  /// No description provided for @timeOffDaysAsked.
  ///
  /// In en, this message translates to:
  /// **'Days'**
  String get timeOffDaysAsked;

  /// No description provided for @timeOffReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get timeOffReason;

  /// No description provided for @timeOffMeans.
  ///
  /// In en, this message translates to:
  /// **'What it means'**
  String get timeOffMeans;

  /// No description provided for @timeOffTakes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No working days are in it.} =1{It takes 1 working day.} other{It takes {count} working days.}}'**
  String timeOffTakes(int count);

  /// No description provided for @timeOffShifts.
  ///
  /// In en, this message translates to:
  /// **'Shifts: {time}.'**
  String timeOffShifts(String time);

  /// No description provided for @timeOffLeftAfter.
  ///
  /// In en, this message translates to:
  /// **'{left, plural, =0{No annual days left after it until {day}.} =1{1 annual day left after it until {day}.} other{{left} annual days left after it until {day}.}}'**
  String timeOffLeftAfter(int left, String day);

  /// No description provided for @timeOffOver.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 annual day more than there is until {day}.} other{{count} annual days more than there are until {day}.}}'**
  String timeOffOver(int count, String day);

  /// No description provided for @timeOffSessions.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 training session on those days is cancelled, and the member told.} other{{count} training sessions on those days are cancelled, and the members told.}}'**
  String timeOffSessions(int count);

  /// No description provided for @timeOffClasses.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 class on those days needs another trainer.} other{{count} classes on those days need another trainer.}}'**
  String timeOffClasses(int count);

  /// No description provided for @timeOffNobodyOff.
  ///
  /// In en, this message translates to:
  /// **'Nobody else at their branches is off then.'**
  String get timeOffNobodyOff;

  /// No description provided for @timeOffAlsoOff.
  ///
  /// In en, this message translates to:
  /// **'Also off then: {names}.'**
  String timeOffAlsoOff(String names);

  /// No description provided for @timeOffApproveBody.
  ///
  /// In en, this message translates to:
  /// **'They are off on those days, and they are told.'**
  String get timeOffApproveBody;

  /// No description provided for @timeOffTakeBackBody.
  ///
  /// In en, this message translates to:
  /// **'Nobody answers it any more. You can ask again.'**
  String get timeOffTakeBackBody;

  /// No description provided for @timeOffOpen.
  ///
  /// In en, this message translates to:
  /// **'Open the request'**
  String get timeOffOpen;

  /// No description provided for @leaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Days of leave'**
  String get leaveTitle;

  /// No description provided for @leaveYear.
  ///
  /// In en, this message translates to:
  /// **'Leave year from {from} to {to}.'**
  String leaveYear(String from, String to);

  /// No description provided for @leaveYearBefore.
  ///
  /// In en, this message translates to:
  /// **'The leave year before'**
  String get leaveYearBefore;

  /// No description provided for @leaveYearAfter.
  ///
  /// In en, this message translates to:
  /// **'The leave year after'**
  String get leaveYearAfter;

  /// No description provided for @leaveNobody.
  ///
  /// In en, this message translates to:
  /// **'Staff you manage show here, with their days of leave.'**
  String get leaveNobody;

  /// No description provided for @leaveLeft.
  ///
  /// In en, this message translates to:
  /// **'Annual leave left: {left} of {allowed} days'**
  String leaveLeft(int left, int allowed);

  /// No description provided for @leaveTaken.
  ///
  /// In en, this message translates to:
  /// **'Taken: {kinds}'**
  String leaveTaken(String kinds);

  /// No description provided for @leaveEveryYear.
  ///
  /// In en, this message translates to:
  /// **'{count} every year'**
  String leaveEveryYear(int count);

  /// No description provided for @leaveExtra.
  ///
  /// In en, this message translates to:
  /// **'{count} extra'**
  String leaveExtra(int count);

  /// No description provided for @leaveSet.
  ///
  /// In en, this message translates to:
  /// **'Set days'**
  String get leaveSet;

  /// No description provided for @leaveSetTitle.
  ///
  /// In en, this message translates to:
  /// **'Annual leave of {name}'**
  String leaveSetTitle(String name);

  /// No description provided for @leaveDaysAYear.
  ///
  /// In en, this message translates to:
  /// **'Days every year'**
  String get leaveDaysAYear;

  /// No description provided for @leaveDaysAYearHelp.
  ///
  /// In en, this message translates to:
  /// **'Leave it empty to give them what everyone at the gym has.'**
  String get leaveDaysAYearHelp;

  /// No description provided for @leaveExtraDays.
  ///
  /// In en, this message translates to:
  /// **'Extra days in this leave year'**
  String get leaveExtraDays;

  /// No description provided for @leaveExtraDaysHelp.
  ///
  /// In en, this message translates to:
  /// **'Such as days they didn\'t use the year before. They don\'t carry over by themselves.'**
  String get leaveExtraDaysHelp;

  /// No description provided for @swapThis.
  ///
  /// In en, this message translates to:
  /// **'Swap'**
  String get swapThis;

  /// No description provided for @swapTitle.
  ///
  /// In en, this message translates to:
  /// **'Swap this shift'**
  String get swapTitle;

  /// No description provided for @swapBody.
  ///
  /// In en, this message translates to:
  /// **'{shift}. It stays yours until your colleague agrees and an owner or manager approves.'**
  String swapBody(String shift);

  /// No description provided for @swapHow.
  ///
  /// In en, this message translates to:
  /// **'How'**
  String get swapHow;

  /// No description provided for @swapTake.
  ///
  /// In en, this message translates to:
  /// **'A colleague takes it'**
  String get swapTake;

  /// No description provided for @swapExchange.
  ///
  /// In en, this message translates to:
  /// **'Exchange it for one of theirs'**
  String get swapExchange;

  /// No description provided for @swapOffer.
  ///
  /// In en, this message translates to:
  /// **'Offer it to everyone'**
  String get swapOffer;

  /// No description provided for @swapOfferHelp.
  ///
  /// In en, this message translates to:
  /// **'The first to agree gets it.'**
  String get swapOfferHelp;

  /// No description provided for @swapColleague.
  ///
  /// In en, this message translates to:
  /// **'Colleague'**
  String get swapColleague;

  /// No description provided for @swapColleagueHelp.
  ///
  /// In en, this message translates to:
  /// **'Those with the same role at this branch who aren\'t off or working then.'**
  String get swapColleagueHelp;

  /// No description provided for @swapForTheirs.
  ///
  /// In en, this message translates to:
  /// **'For their shift'**
  String get swapForTheirs;

  /// No description provided for @swapForTheirsHelp.
  ///
  /// In en, this message translates to:
  /// **'Only shifts you both could work.'**
  String get swapForTheirsHelp;

  /// No description provided for @swapNobody.
  ///
  /// In en, this message translates to:
  /// **'No colleague could take this shift: they are off or work then.'**
  String get swapNobody;

  /// No description provided for @swapNoColleagues.
  ///
  /// In en, this message translates to:
  /// **'Nobody else with your role works at this branch.'**
  String get swapNoColleagues;

  /// No description provided for @swapAsked.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a colleague'**
  String get swapAsked;

  /// No description provided for @swapAccepted.
  ///
  /// In en, this message translates to:
  /// **'Waiting for approval'**
  String get swapAccepted;

  /// No description provided for @swapDeclined.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get swapDeclined;

  /// No description provided for @swapLapsed.
  ///
  /// In en, this message translates to:
  /// **'Ended: the shift started or changed'**
  String get swapLapsed;

  /// No description provided for @swapShift.
  ///
  /// In en, this message translates to:
  /// **'Shift'**
  String get swapShift;

  /// No description provided for @swapInReturn.
  ///
  /// In en, this message translates to:
  /// **'In return'**
  String get swapInReturn;

  /// No description provided for @swapEveryone.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get swapEveryone;

  /// No description provided for @swapAgree.
  ///
  /// In en, this message translates to:
  /// **'Agree'**
  String get swapAgree;

  /// No description provided for @swapTakeIt.
  ///
  /// In en, this message translates to:
  /// **'Take it'**
  String get swapTakeIt;

  /// No description provided for @swapDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get swapDecline;

  /// No description provided for @swapAgreeTitle.
  ///
  /// In en, this message translates to:
  /// **'Agree to this swap?'**
  String get swapAgreeTitle;

  /// No description provided for @swapTakeTitle.
  ///
  /// In en, this message translates to:
  /// **'Take this shift?'**
  String get swapTakeTitle;

  /// No description provided for @swapDeclineTitle.
  ///
  /// In en, this message translates to:
  /// **'Decline this swap?'**
  String get swapDeclineTitle;

  /// No description provided for @swapAgreeBody.
  ///
  /// In en, this message translates to:
  /// **'An owner or manager approves it next. Until then nothing changes.'**
  String get swapAgreeBody;

  /// No description provided for @swapDeclineBody.
  ///
  /// In en, this message translates to:
  /// **'Your shifts stay as they are, and your colleague is told.'**
  String get swapDeclineBody;

  /// No description provided for @swapTakeBackBody.
  ///
  /// In en, this message translates to:
  /// **'The shift stays yours. You can ask again.'**
  String get swapTakeBackBody;

  /// No description provided for @swapApproveBody.
  ///
  /// In en, this message translates to:
  /// **'The rota changes, and both are told.'**
  String get swapApproveBody;

  /// No description provided for @swapWorks.
  ///
  /// In en, this message translates to:
  /// **'{name} works {shift} instead of {other}.'**
  String swapWorks(String name, String shift, String other);

  /// No description provided for @swapAgreedDone.
  ///
  /// In en, this message translates to:
  /// **'Agreed. It waits for approval now.'**
  String get swapAgreedDone;

  /// No description provided for @swapDeclinedDone.
  ///
  /// In en, this message translates to:
  /// **'Declined.'**
  String get swapDeclinedDone;

  /// No description provided for @swapWaitsApproval.
  ///
  /// In en, this message translates to:
  /// **'Swap waits for approval'**
  String get swapWaitsApproval;

  /// No description provided for @swapWaitsFor.
  ///
  /// In en, this message translates to:
  /// **'Swap waits for {name}'**
  String swapWaitsFor(String name);

  /// No description provided for @swapWaitsForYou.
  ///
  /// In en, this message translates to:
  /// **'Swap waits for your answer'**
  String get swapWaitsForYou;

  /// No description provided for @swapOffered.
  ///
  /// In en, this message translates to:
  /// **'Offered to everyone'**
  String get swapOffered;

  /// No description provided for @swapsNone.
  ///
  /// In en, this message translates to:
  /// **'No swaps. Ask from one of your shifts on My shifts. What colleagues ask you shows here too.'**
  String get swapsNone;

  /// No description provided for @swapsNoneToApprove.
  ///
  /// In en, this message translates to:
  /// **'No swaps. Those your staff agree on show here, to approve.'**
  String get swapsNoneToApprove;

  /// No description provided for @swapGone.
  ///
  /// In en, this message translates to:
  /// **'This swap isn\'t open to you any more. Someone else may have taken it, or it was taken back.'**
  String get swapGone;

  /// No description provided for @swapOpen.
  ///
  /// In en, this message translates to:
  /// **'Open the swap'**
  String get swapOpen;

  /// No description provided for @rotaTitle.
  ///
  /// In en, this message translates to:
  /// **'Rota'**
  String get rotaTitle;

  /// No description provided for @rotaOff.
  ///
  /// In en, this message translates to:
  /// **'Off the rota'**
  String get rotaOff;

  /// No description provided for @rotaThisWeek.
  ///
  /// In en, this message translates to:
  /// **'This week'**
  String get rotaThisWeek;

  /// No description provided for @rotaWeekBefore.
  ///
  /// In en, this message translates to:
  /// **'The week before'**
  String get rotaWeekBefore;

  /// No description provided for @rotaWeekAfter.
  ///
  /// In en, this message translates to:
  /// **'The week after'**
  String get rotaWeekAfter;

  /// No description provided for @rotaWorking.
  ///
  /// In en, this message translates to:
  /// **'Working'**
  String get rotaWorking;

  /// No description provided for @rotaNotWorking.
  ///
  /// In en, this message translates to:
  /// **'Not working'**
  String get rotaNotWorking;

  /// No description provided for @rotaNobodyWorks.
  ///
  /// In en, this message translates to:
  /// **'Nobody works that day.'**
  String get rotaNobodyWorks;

  /// No description provided for @rotaNobody.
  ///
  /// In en, this message translates to:
  /// **'Staff at your branches show here, with the shifts of the week.'**
  String get rotaNobody;

  /// No description provided for @rotaGone.
  ///
  /// In en, this message translates to:
  /// **'This person isn\'t on the staff at your branches any more.'**
  String get rotaGone;

  /// No description provided for @rotaInTheWeek.
  ///
  /// In en, this message translates to:
  /// **'{time} in the week'**
  String rotaInTheWeek(String time);

  /// No description provided for @rotaNoShift.
  ///
  /// In en, this message translates to:
  /// **'No shift'**
  String get rotaNoShift;

  /// No description provided for @rotaSetWeek.
  ///
  /// In en, this message translates to:
  /// **'Set week'**
  String get rotaSetWeek;

  /// No description provided for @rotaWeekOf.
  ///
  /// In en, this message translates to:
  /// **'The week of {name}'**
  String rotaWeekOf(String name);

  /// No description provided for @rotaWeekBody.
  ///
  /// In en, this message translates to:
  /// **'The hours they usually work. Shifts are made from them four weeks ahead; days changed by hand stay as they are.'**
  String get rotaWeekBody;

  /// No description provided for @rotaWeekdays.
  ///
  /// In en, this message translates to:
  /// **'Weekdays'**
  String get rotaWeekdays;

  /// No description provided for @rotaAWeek.
  ///
  /// In en, this message translates to:
  /// **'{time} a week'**
  String rotaAWeek(String time);

  /// No description provided for @rotaWeekNone.
  ///
  /// In en, this message translates to:
  /// **'No hours, so they have no shifts.'**
  String get rotaWeekNone;

  /// No description provided for @rotaWeekSaved.
  ///
  /// In en, this message translates to:
  /// **'Week saved for {name}.'**
  String rotaWeekSaved(String name);

  /// No description provided for @rotaNextMorning.
  ///
  /// In en, this message translates to:
  /// **'Until the next morning'**
  String get rotaNextMorning;

  /// No description provided for @rotaChangeDay.
  ///
  /// In en, this message translates to:
  /// **'Change this day'**
  String get rotaChangeDay;

  /// No description provided for @rotaChangeDayOf.
  ///
  /// In en, this message translates to:
  /// **'Change a day of {name}'**
  String rotaChangeDayOf(String name);

  /// No description provided for @rotaChangeDayBody.
  ///
  /// In en, this message translates to:
  /// **'What they work on {day} alone. Remove the hours if they don\'t work. They are told.'**
  String rotaChangeDayBody(String day);

  /// No description provided for @rotaStarted.
  ///
  /// In en, this message translates to:
  /// **'Already started, so it stays: {shifts}.'**
  String rotaStarted(String shifts);

  /// No description provided for @rotaDayNone.
  ///
  /// In en, this message translates to:
  /// **'They don\'t work that day.'**
  String get rotaDayNone;

  /// No description provided for @rotaDaySaved.
  ///
  /// In en, this message translates to:
  /// **'{day} saved for {name}.'**
  String rotaDaySaved(String day, String name);

  /// No description provided for @rotaNoteSeen.
  ///
  /// In en, this message translates to:
  /// **'They see it with their shift.'**
  String get rotaNoteSeen;

  /// No description provided for @rotaTakeOff.
  ///
  /// In en, this message translates to:
  /// **'Take off the rota'**
  String get rotaTakeOff;

  /// No description provided for @rotaTakeOffTitle.
  ///
  /// In en, this message translates to:
  /// **'Take this shift off the rota?'**
  String get rotaTakeOffTitle;

  /// No description provided for @rotaTakeOffBody.
  ///
  /// In en, this message translates to:
  /// **'For when they weren\'t needed after all: it no longer counts as missed or late.'**
  String get rotaTakeOffBody;

  /// No description provided for @rotaTakenOff.
  ///
  /// In en, this message translates to:
  /// **'Shift taken off the rota.'**
  String get rotaTakenOff;

  /// No description provided for @rotaPutBack.
  ///
  /// In en, this message translates to:
  /// **'Put back on the rota'**
  String get rotaPutBack;

  /// No description provided for @rotaPutBackTitle.
  ///
  /// In en, this message translates to:
  /// **'Put this shift back on the rota?'**
  String get rotaPutBackTitle;

  /// No description provided for @rotaPutBackBody.
  ///
  /// In en, this message translates to:
  /// **'It counts again, as missed if they didn\'t come.'**
  String get rotaPutBackBody;

  /// No description provided for @rotaPutBackDone.
  ///
  /// In en, this message translates to:
  /// **'Shift put back on the rota.'**
  String get rotaPutBackDone;

  /// No description provided for @rotaUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo the change'**
  String get rotaUndo;

  /// No description provided for @rotaUndoTitle.
  ///
  /// In en, this message translates to:
  /// **'Undo the change?'**
  String get rotaUndoTitle;

  /// No description provided for @rotaUndoBody.
  ///
  /// In en, this message translates to:
  /// **'The day follows their week again, and they are told.'**
  String get rotaUndoBody;

  /// No description provided for @rotaUndoSwapped.
  ///
  /// In en, this message translates to:
  /// **'It was swapped with {name}, whose shifts stay as they are.'**
  String rotaUndoSwapped(String name);

  /// No description provided for @rotaUndone.
  ///
  /// In en, this message translates to:
  /// **'Change undone.'**
  String get rotaUndone;

  /// No description provided for @rotaTimeOffBody.
  ///
  /// In en, this message translates to:
  /// **'Days {name} doesn\'t work. Their shifts on them are taken off the rota, and one they missed no longer counts as missed.'**
  String rotaTimeOffBody(String name);

  /// No description provided for @rotaTimeOffRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'They work on those days again, as their week says.'**
  String get rotaTimeOffRemoveBody;

  /// No description provided for @rotaTrainer.
  ///
  /// In en, this message translates to:
  /// **'A trainer\'s shifts follow their hours and time off, which are set there.'**
  String get rotaTrainer;

  /// No description provided for @hoursNobody.
  ///
  /// In en, this message translates to:
  /// **'Staff at your branches show here, with what they worked in the month.'**
  String get hoursNobody;

  /// No description provided for @hoursArchived.
  ///
  /// In en, this message translates to:
  /// **'No longer on the staff'**
  String get hoursArchived;

  /// No description provided for @hoursTimesToCheck.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 time to check} other{{count} times to check}}'**
  String hoursTimesToCheck(int count);

  /// No description provided for @timesTitle.
  ///
  /// In en, this message translates to:
  /// **'When staff came and went'**
  String get timesTitle;

  /// No description provided for @timesAll.
  ///
  /// In en, this message translates to:
  /// **'All but removed'**
  String get timesAll;

  /// No description provided for @timesToCheck.
  ///
  /// In en, this message translates to:
  /// **'To check'**
  String get timesToCheck;

  /// No description provided for @timesStillIn.
  ///
  /// In en, this message translates to:
  /// **'Still in'**
  String get timesStillIn;

  /// No description provided for @timesByHand.
  ///
  /// In en, this message translates to:
  /// **'By hand'**
  String get timesByHand;

  /// No description provided for @timesCorrected.
  ///
  /// In en, this message translates to:
  /// **'Corrected'**
  String get timesCorrected;

  /// No description provided for @timesRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed'**
  String get timesRemoved;

  /// No description provided for @timesExtra.
  ///
  /// In en, this message translates to:
  /// **'Extra, for no shift'**
  String get timesExtra;

  /// No description provided for @timesForShift.
  ///
  /// In en, this message translates to:
  /// **'For the shift {hours}'**
  String timesForShift(String hours);

  /// No description provided for @timesUnknown.
  ///
  /// In en, this message translates to:
  /// **'not known'**
  String get timesUnknown;

  /// No description provided for @timesNone.
  ///
  /// In en, this message translates to:
  /// **'No times to show. Staff clock in with the code on the screen at the branch.'**
  String get timesNone;

  /// No description provided for @timesRecord.
  ///
  /// In en, this message translates to:
  /// **'Record a time'**
  String get timesRecord;

  /// No description provided for @timesRecordBody.
  ///
  /// In en, this message translates to:
  /// **'For someone who couldn\'t clock in themselves. It shows as recorded by you, with the reason.'**
  String get timesRecordBody;

  /// No description provided for @timesRecordedDone.
  ///
  /// In en, this message translates to:
  /// **'Time recorded for {name}.'**
  String timesRecordedDone(String name);

  /// No description provided for @timesCorrect.
  ///
  /// In en, this message translates to:
  /// **'Correct'**
  String get timesCorrect;

  /// No description provided for @timesCorrectTitle.
  ///
  /// In en, this message translates to:
  /// **'Correct the time of {name}'**
  String timesCorrectTitle(String name);

  /// No description provided for @timesCorrectBody.
  ///
  /// In en, this message translates to:
  /// **'The times before are kept, with your name and the reason.'**
  String get timesCorrectBody;

  /// No description provided for @timesCorrectedDone.
  ///
  /// In en, this message translates to:
  /// **'Time corrected.'**
  String get timesCorrectedDone;

  /// No description provided for @timesRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get timesRemove;

  /// No description provided for @timesRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this time?'**
  String get timesRemoveTitle;

  /// No description provided for @timesRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'For one made by mistake. It counts nowhere, and stays under Removed.'**
  String get timesRemoveBody;

  /// No description provided for @timesRemovedDone.
  ///
  /// In en, this message translates to:
  /// **'Time removed.'**
  String get timesRemovedDone;

  /// No description provided for @timesChanges.
  ///
  /// In en, this message translates to:
  /// **'What changed'**
  String get timesChanges;

  /// No description provided for @timesChangeRecorded.
  ///
  /// In en, this message translates to:
  /// **'Recorded {times}.'**
  String timesChangeRecorded(String times);

  /// No description provided for @timesChangeRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed; it was {times}.'**
  String timesChangeRemoved(String times);

  /// No description provided for @timesChangeCorrected.
  ///
  /// In en, this message translates to:
  /// **'Changed {before} into {after}.'**
  String timesChangeCorrected(String before, String after);

  /// No description provided for @timesPerson.
  ///
  /// In en, this message translates to:
  /// **'Staff member'**
  String get timesPerson;

  /// No description provided for @timesDay.
  ///
  /// In en, this message translates to:
  /// **'Day they came'**
  String get timesDay;

  /// No description provided for @timesCame.
  ///
  /// In en, this message translates to:
  /// **'Came at'**
  String get timesCame;

  /// No description provided for @timesWent.
  ///
  /// In en, this message translates to:
  /// **'Went at'**
  String get timesWent;

  /// No description provided for @timesChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose the time'**
  String get timesChoose;

  /// No description provided for @timesWentHelp.
  ///
  /// In en, this message translates to:
  /// **'Leave it out if they are still in. Earlier than when they came means the next morning.'**
  String get timesWentHelp;

  /// No description provided for @timesReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get timesReason;

  /// No description provided for @timesReasonHint.
  ///
  /// In en, this message translates to:
  /// **'Forgot to clock out'**
  String get timesReasonHint;

  /// No description provided for @timesOpen.
  ///
  /// In en, this message translates to:
  /// **'When they came and went'**
  String get timesOpen;

  /// No description provided for @timesStillInShort.
  ///
  /// In en, this message translates to:
  /// **'still in'**
  String get timesStillInShort;

  /// No description provided for @timesNoneSuch.
  ///
  /// In en, this message translates to:
  /// **'No such times.'**
  String get timesNoneSuch;

  /// No description provided for @timesReasonKept.
  ///
  /// In en, this message translates to:
  /// **'It is kept with the time.'**
  String get timesReasonKept;

  /// No description provided for @timesCheckShift.
  ///
  /// In en, this message translates to:
  /// **'They forgot to clock out, so it was closed at the end of their shift. Correct it if they left at another time.'**
  String get timesCheckShift;

  /// No description provided for @timesCheckUnknown.
  ///
  /// In en, this message translates to:
  /// **'They forgot to clock out, so it was closed without hours. Correct it with when they left.'**
  String get timesCheckUnknown;

  /// No description provided for @hoursNone.
  ///
  /// In en, this message translates to:
  /// **'No shifts or hours in this month'**
  String get hoursNone;

  /// No description provided for @myPayTitle.
  ///
  /// In en, this message translates to:
  /// **'My pay'**
  String get myPayTitle;

  /// No description provided for @myPayOpen.
  ///
  /// In en, this message translates to:
  /// **'Open my pay'**
  String get myPayOpen;

  /// No description provided for @myPayMonths.
  ///
  /// In en, this message translates to:
  /// **'Months you were paid for'**
  String get myPayMonths;

  /// No description provided for @myPayNone.
  ///
  /// In en, this message translates to:
  /// **'Nothing paid yet. A month shows here once it is paid.'**
  String get myPayNone;

  /// No description provided for @myPayAdvanceLeft.
  ///
  /// In en, this message translates to:
  /// **'You have {amount} of an advance left to give back.'**
  String myPayAdvanceLeft(String amount);

  /// No description provided for @payslipTitle.
  ///
  /// In en, this message translates to:
  /// **'Payslip'**
  String get payslipTitle;

  /// No description provided for @payslipOpen.
  ///
  /// In en, this message translates to:
  /// **'Open the payslip'**
  String get payslipOpen;

  /// No description provided for @payslipGone.
  ///
  /// In en, this message translates to:
  /// **'This payslip isn\'t here. The month may no longer be marked paid.'**
  String get payslipGone;

  /// No description provided for @payslipPrint.
  ///
  /// In en, this message translates to:
  /// **'To print it, open My pay in the staff panel.'**
  String get payslipPrint;

  /// No description provided for @staffPayTitle.
  ///
  /// In en, this message translates to:
  /// **'Staff pay'**
  String get staffPayTitle;

  /// No description provided for @staffPayOpen.
  ///
  /// In en, this message translates to:
  /// **'Open staff pay'**
  String get staffPayOpen;

  /// No description provided for @staffPayTopic.
  ///
  /// In en, this message translates to:
  /// **'Pay'**
  String get staffPayTopic;

  /// No description provided for @staffPayNobody.
  ///
  /// In en, this message translates to:
  /// **'Nobody\'s pay to show for this month.'**
  String get staffPayNobody;

  /// No description provided for @staffPayNobodyWith.
  ///
  /// In en, this message translates to:
  /// **'Nobody\'s pay stands so this month.'**
  String get staffPayNobodyWith;

  /// No description provided for @staffPayGone.
  ///
  /// In en, this message translates to:
  /// **'They aren\'t paid here in this month.'**
  String get staffPayGone;

  /// No description provided for @staffPayPeople.
  ///
  /// In en, this message translates to:
  /// **'People'**
  String get staffPayPeople;

  /// No description provided for @staffPayEarned.
  ///
  /// In en, this message translates to:
  /// **'Earned'**
  String get staffPayEarned;

  /// No description provided for @staffPayDeductions.
  ///
  /// In en, this message translates to:
  /// **'Deductions'**
  String get staffPayDeductions;

  /// No description provided for @staffPayToPay.
  ///
  /// In en, this message translates to:
  /// **'To pay'**
  String get staffPayToPay;

  /// No description provided for @staffPayPaid.
  ///
  /// In en, this message translates to:
  /// **'Paid'**
  String get staffPayPaid;

  /// No description provided for @staffPayApprovedOf.
  ///
  /// In en, this message translates to:
  /// **'{count} of {all}'**
  String staffPayApprovedOf(int count, int all);

  /// No description provided for @staffPayIncomeTax.
  ///
  /// In en, this message translates to:
  /// **'Income tax'**
  String get staffPayIncomeTax;

  /// No description provided for @staffPayPension.
  ///
  /// In en, this message translates to:
  /// **'Pension'**
  String get staffPayPension;

  /// No description provided for @staffPayGymPension.
  ///
  /// In en, this message translates to:
  /// **'The gym\'s part of the pension'**
  String get staffPayGymPension;

  /// No description provided for @staffPayGymAdds.
  ///
  /// In en, this message translates to:
  /// **'The gym adds {amount} to their pension.'**
  String staffPayGymAdds(String amount);

  /// No description provided for @payslipGymAdds.
  ///
  /// In en, this message translates to:
  /// **'The gym adds {amount} to your pension.'**
  String payslipGymAdds(String amount);

  /// No description provided for @staffPayPreparing.
  ///
  /// In en, this message translates to:
  /// **'Preparing'**
  String get staffPayPreparing;

  /// No description provided for @staffPayWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for approval'**
  String get staffPayWaiting;

  /// No description provided for @staffPayApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get staffPayApproved;

  /// No description provided for @staffPayNotSet.
  ///
  /// In en, this message translates to:
  /// **'Pay not set'**
  String get staffPayNotSet;

  /// No description provided for @staffPayNotSetHelp.
  ///
  /// In en, this message translates to:
  /// **'What someone is paid is set in the staff panel.'**
  String get staffPayNotSetHelp;

  /// No description provided for @staffPayToDecide.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 to decide} other{{count} to decide}}'**
  String staffPayToDecide(int count);

  /// No description provided for @staffPayClockOuts.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 clock-out to check} other{{count} clock-outs to check}}'**
  String staffPayClockOuts(int count);

  /// No description provided for @staffPayOverAThird.
  ///
  /// In en, this message translates to:
  /// **'Over a third off'**
  String get staffPayOverAThird;

  /// No description provided for @staffPaySalaryExpense.
  ///
  /// In en, this message translates to:
  /// **'Salary expense: {amount}'**
  String staffPaySalaryExpense(String amount);

  /// No description provided for @staffPayToDecideLong.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 suggestion isn\'t decided yet, so it doesn\'t count.} other{{count} suggestions aren\'t decided yet, so they don\'t count.}}'**
  String staffPayToDecideLong(int count);

  /// No description provided for @staffPayClockOutsLong.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 clock-out still needs checking, so the hours may change.} other{{count} clock-outs still need checking, so the hours may change.}}'**
  String staffPayClockOutsLong(int count);

  /// No description provided for @staffPayOverAThirdLong.
  ///
  /// In en, this message translates to:
  /// **'The gym takes more than a third of the pay off. That needs the person\'s agreement in writing.'**
  String get staffPayOverAThirdLong;

  /// No description provided for @staffPaySalaryExpenseLong.
  ///
  /// In en, this message translates to:
  /// **'Salary expenses this month already name them, for {amount}. Check they aren\'t paid twice.'**
  String staffPaySalaryExpenseLong(String amount);

  /// No description provided for @staffPayNothing.
  ///
  /// In en, this message translates to:
  /// **'There is nothing to pay for this month.'**
  String get staffPayNothing;

  /// No description provided for @staffPayTooMuchOff.
  ///
  /// In en, this message translates to:
  /// **'More is taken off than the pay comes to. Leave some of it for next month, in the staff panel.'**
  String get staffPayTooMuchOff;

  /// No description provided for @staffPaySuggested.
  ///
  /// In en, this message translates to:
  /// **'Suggested, not counted'**
  String get staffPaySuggested;

  /// No description provided for @staffPaySuggestedHelp.
  ///
  /// In en, this message translates to:
  /// **'Decide on them in the staff panel, before the pay is approved.'**
  String get staffPaySuggestedHelp;

  /// No description provided for @staffPayLeftOut.
  ///
  /// In en, this message translates to:
  /// **'Left out'**
  String get staffPayLeftOut;

  /// No description provided for @staffPayDecideAgain.
  ///
  /// In en, this message translates to:
  /// **'Changed: decide again'**
  String get staffPayDecideAgain;

  /// No description provided for @staffPaySentBy.
  ///
  /// In en, this message translates to:
  /// **'Sent by {name}, {when}'**
  String staffPaySentBy(String name, String when);

  /// No description provided for @staffPayApprovedBy.
  ///
  /// In en, this message translates to:
  /// **'Approved by {name}, {when}'**
  String staffPayApprovedBy(String name, String when);

  /// No description provided for @staffPayPaidOn.
  ///
  /// In en, this message translates to:
  /// **'Paid on {date}'**
  String staffPayPaidOn(String date);

  /// No description provided for @staffPayAgreed.
  ///
  /// In en, this message translates to:
  /// **'They agreed to it in writing'**
  String get staffPayAgreed;

  /// No description provided for @staffPayApproveTitle.
  ///
  /// In en, this message translates to:
  /// **'Approve the pay of {name} for {month}'**
  String staffPayApproveTitle(String name, String month);

  /// No description provided for @staffPayApproveBody.
  ///
  /// In en, this message translates to:
  /// **'This fixes the amounts, and they can be paid. What changes in the month afterwards is suggested in the next one.'**
  String get staffPayApproveBody;

  /// No description provided for @staffPayApproveEarly.
  ///
  /// In en, this message translates to:
  /// **'This month isn\'t over. Approving fixes the amounts now; what still changes is suggested in the next month.'**
  String get staffPayApproveEarly;

  /// No description provided for @staffPayApproveDone.
  ///
  /// In en, this message translates to:
  /// **'Approved: {amount} for {name}.'**
  String staffPayApproveDone(String amount, String name);

  /// No description provided for @staffPayMarkPaid.
  ///
  /// In en, this message translates to:
  /// **'Mark paid'**
  String get staffPayMarkPaid;

  /// No description provided for @staffPayMarkTitle.
  ///
  /// In en, this message translates to:
  /// **'Pay {name} for {month}'**
  String staffPayMarkTitle(String name, String month);

  /// No description provided for @staffPayMarkBody.
  ///
  /// In en, this message translates to:
  /// **'{amount} to pay. It is recorded as a Salaries expense of the whole gym, without their name. No money is sent from here.'**
  String staffPayMarkBody(String amount);

  /// No description provided for @staffPayMarkNothing.
  ///
  /// In en, this message translates to:
  /// **'Nothing is left to pay out: an advance took it all. It is only marked paid, with no expense.'**
  String get staffPayMarkNothing;

  /// No description provided for @staffPayMarkDone.
  ///
  /// In en, this message translates to:
  /// **'Marked paid: {amount} to {name}.'**
  String staffPayMarkDone(String amount, String name);

  /// No description provided for @staffPayHow.
  ///
  /// In en, this message translates to:
  /// **'How you paid'**
  String get staffPayHow;

  /// No description provided for @staffPayPerMonth.
  ///
  /// In en, this message translates to:
  /// **'{amount} a month'**
  String staffPayPerMonth(String amount);

  /// No description provided for @staffPayPerHour.
  ///
  /// In en, this message translates to:
  /// **'{amount} an hour'**
  String staffPayPerHour(String amount);

  /// No description provided for @staffPaySessionsOnly.
  ///
  /// In en, this message translates to:
  /// **'Sessions only'**
  String get staffPaySessionsOnly;

  /// No description provided for @staffPayNotPaidHere.
  ///
  /// In en, this message translates to:
  /// **'Not paid here'**
  String get staffPayNotPaidHere;

  /// No description provided for @payLineSalary.
  ///
  /// In en, this message translates to:
  /// **'Salary'**
  String get payLineSalary;

  /// No description provided for @payLineHours.
  ///
  /// In en, this message translates to:
  /// **'Hours worked'**
  String get payLineHours;

  /// No description provided for @payLineSessions.
  ///
  /// In en, this message translates to:
  /// **'Training sessions'**
  String get payLineSessions;

  /// No description provided for @payLineExtraHours.
  ///
  /// In en, this message translates to:
  /// **'Extra hours'**
  String get payLineExtraHours;

  /// No description provided for @payLineCarried.
  ///
  /// In en, this message translates to:
  /// **'Changes to the month before'**
  String get payLineCarried;

  /// No description provided for @payLineAllowance.
  ///
  /// In en, this message translates to:
  /// **'Allowance'**
  String get payLineAllowance;

  /// No description provided for @payLineAddition.
  ///
  /// In en, this message translates to:
  /// **'Addition'**
  String get payLineAddition;

  /// No description provided for @payLineMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed shifts'**
  String get payLineMissed;

  /// No description provided for @payLineLate.
  ///
  /// In en, this message translates to:
  /// **'Late or gone early'**
  String get payLineLate;

  /// No description provided for @payLineUnpaid.
  ///
  /// In en, this message translates to:
  /// **'Unpaid leave'**
  String get payLineUnpaid;

  /// No description provided for @payLineRepeatingDeduction.
  ///
  /// In en, this message translates to:
  /// **'Repeating deduction'**
  String get payLineRepeatingDeduction;

  /// No description provided for @payLineDeduction.
  ///
  /// In en, this message translates to:
  /// **'Deduction'**
  String get payLineDeduction;

  /// No description provided for @payLineAdvance.
  ///
  /// In en, this message translates to:
  /// **'Advance taken back'**
  String get payLineAdvance;

  /// No description provided for @payFromDays.
  ///
  /// In en, this message translates to:
  /// **'{days} of the month\'s {all} days'**
  String payFromDays(int days, int all);

  /// No description provided for @payFromHours.
  ///
  /// In en, this message translates to:
  /// **'{time} at {amount} an hour'**
  String payFromHours(String time, String amount);

  /// No description provided for @payFromSessions.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{None marked yet} =1{1 session} other{{count} sessions}}'**
  String payFromSessions(int count);

  /// No description provided for @payFromExtra.
  ///
  /// In en, this message translates to:
  /// **'{time} past their shifts, at {percent}% of an hour\'s pay'**
  String payFromExtra(String time, int percent);

  /// No description provided for @payFromMissed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 shift, {time}} other{{count} shifts, {time}}}'**
  String payFromMissed(int count, String time);

  /// No description provided for @payFromLate.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 time, {time}} other{{count} times, {time} in all}}'**
  String payFromLate(int count, String time);

  /// No description provided for @payFromUnpaid.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day, {time}} other{{count} days, {time}}}'**
  String payFromUnpaid(int count, String time);

  /// No description provided for @payFromAdvance.
  ///
  /// In en, this message translates to:
  /// **'{amount} was left to take back'**
  String payFromAdvance(String amount);

  /// No description provided for @payFromTax.
  ///
  /// In en, this message translates to:
  /// **'On {amount}'**
  String payFromTax(String amount);

  /// No description provided for @payFromPension.
  ///
  /// In en, this message translates to:
  /// **'{percent}% of {amount}'**
  String payFromPension(int percent, String amount);

  /// No description provided for @payFromUntaxed.
  ///
  /// In en, this message translates to:
  /// **'{amount} untaxed'**
  String payFromUntaxed(String amount);

  /// No description provided for @payChangeSessions.
  ///
  /// In en, this message translates to:
  /// **'sessions {change}'**
  String payChangeSessions(String change);

  /// No description provided for @payChangeWorked.
  ///
  /// In en, this message translates to:
  /// **'hours worked {change}'**
  String payChangeWorked(String change);

  /// No description provided for @payChangeExtra.
  ///
  /// In en, this message translates to:
  /// **'extra hours {change}'**
  String payChangeExtra(String change);

  /// No description provided for @payChangeMissed.
  ///
  /// In en, this message translates to:
  /// **'missed shifts {change}'**
  String payChangeMissed(String change);

  /// No description provided for @payChangeLate.
  ///
  /// In en, this message translates to:
  /// **'late or gone early {change}'**
  String payChangeLate(String change);

  /// No description provided for @payChangeUnpaid.
  ///
  /// In en, this message translates to:
  /// **'unpaid leave {change}'**
  String payChangeUnpaid(String change);

  /// No description provided for @payAccountTitle.
  ///
  /// In en, this message translates to:
  /// **'Bank account'**
  String get payAccountTitle;

  /// No description provided for @payAccountBody.
  ///
  /// In en, this message translates to:
  /// **'Where your pay is sent, when the gym pays by bank transfer.'**
  String get payAccountBody;

  /// No description provided for @payAccountInUse.
  ///
  /// In en, this message translates to:
  /// **'Pay goes to'**
  String get payAccountInUse;

  /// No description provided for @payAccountNone.
  ///
  /// In en, this message translates to:
  /// **'None yet'**
  String get payAccountNone;

  /// No description provided for @payAccountWaiting.
  ///
  /// In en, this message translates to:
  /// **'Waiting for an owner to confirm'**
  String get payAccountWaiting;

  /// No description provided for @payAccountRefusedFor.
  ///
  /// In en, this message translates to:
  /// **'Refused: {reason}'**
  String payAccountRefusedFor(String reason);

  /// No description provided for @payAccountEnter.
  ///
  /// In en, this message translates to:
  /// **'Enter account'**
  String get payAccountEnter;

  /// No description provided for @payAccountChange.
  ///
  /// In en, this message translates to:
  /// **'Change account'**
  String get payAccountChange;

  /// No description provided for @payAccountRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove account'**
  String get payAccountRemove;

  /// No description provided for @payAccountRemoveTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove this account?'**
  String get payAccountRemoveTitle;

  /// No description provided for @payAccountRemoveBody.
  ///
  /// In en, this message translates to:
  /// **'Your pay isn\'t sent to it any more. You can enter another one.'**
  String get payAccountRemoveBody;

  /// No description provided for @payAccountRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed.'**
  String get payAccountRemoved;

  /// No description provided for @payAccountSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'The account you are paid to'**
  String get payAccountSheetTitle;

  /// No description provided for @payAccountSheetBody.
  ///
  /// In en, this message translates to:
  /// **'An owner confirms it before pay goes to it. Until then the one before is used.'**
  String get payAccountSheetBody;

  /// No description provided for @payAccountSheetOwner.
  ///
  /// In en, this message translates to:
  /// **'It is used from now on, instead of the one before.'**
  String get payAccountSheetOwner;

  /// No description provided for @payAccountBank.
  ///
  /// In en, this message translates to:
  /// **'Bank'**
  String get payAccountBank;

  /// No description provided for @payAccountOtherBank.
  ///
  /// In en, this message translates to:
  /// **'Name of the bank'**
  String get payAccountOtherBank;

  /// No description provided for @payAccountHolder.
  ///
  /// In en, this message translates to:
  /// **'Name on the account'**
  String get payAccountHolder;

  /// No description provided for @payAccountHolderHelp.
  ///
  /// In en, this message translates to:
  /// **'As the bank has it, or the transfer may come back.'**
  String get payAccountHolderHelp;

  /// No description provided for @payAccountNumber.
  ///
  /// In en, this message translates to:
  /// **'Account number'**
  String get payAccountNumber;

  /// No description provided for @payAccountNumberAgain.
  ///
  /// In en, this message translates to:
  /// **'Account number again'**
  String get payAccountNumberAgain;

  /// No description provided for @payAccountNotTheSame.
  ///
  /// In en, this message translates to:
  /// **'The two numbers aren\'t the same.'**
  String get payAccountNotTheSame;

  /// No description provided for @payAccountSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved. It waits for an owner to confirm it.'**
  String get payAccountSaved;

  /// No description provided for @payAccountsTitle.
  ///
  /// In en, this message translates to:
  /// **'Bank accounts to confirm'**
  String get payAccountsTitle;

  /// No description provided for @payAccountsOpen.
  ///
  /// In en, this message translates to:
  /// **'Open the bank accounts'**
  String get payAccountsOpen;

  /// No description provided for @payAccountsWaiting.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 bank account to confirm} other{{count} bank accounts to confirm}}'**
  String payAccountsWaiting(int count);

  /// No description provided for @payAccountsNone.
  ///
  /// In en, this message translates to:
  /// **'No bank account waits for you to confirm it.'**
  String get payAccountsNone;

  /// No description provided for @payAccountEnteredBy.
  ///
  /// In en, this message translates to:
  /// **'Entered by {name}, {when}'**
  String payAccountEnteredBy(String name, String when);

  /// No description provided for @payAccountNow.
  ///
  /// In en, this message translates to:
  /// **'Now it goes to'**
  String get payAccountNow;

  /// No description provided for @payAccountConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Pay {name} to this account?'**
  String payAccountConfirmTitle(String name);

  /// No description provided for @payAccountAt.
  ///
  /// In en, this message translates to:
  /// **'{number} at {bank}, in the name of {holder}.'**
  String payAccountAt(String number, String bank, String holder);

  /// No description provided for @payAccountInstead.
  ///
  /// In en, this message translates to:
  /// **'Now it goes to: {account}'**
  String payAccountInstead(String account);

  /// No description provided for @payAccountAsk.
  ///
  /// In en, this message translates to:
  /// **'Ask them yourself if you are not sure they entered it.'**
  String get payAccountAsk;

  /// No description provided for @payAccountConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed. {name}\'s pay goes to it from now on.'**
  String payAccountConfirmed(String name);

  /// No description provided for @payAccountRefuseTitle.
  ///
  /// In en, this message translates to:
  /// **'Refuse {name}\'s account?'**
  String payAccountRefuseTitle(String name);

  /// No description provided for @payAccountRefuseBody.
  ///
  /// In en, this message translates to:
  /// **'They are told, and read why under My pay. The account in use stays.'**
  String get payAccountRefuseBody;

  /// No description provided for @payAccountRefuseHelp.
  ///
  /// In en, this message translates to:
  /// **'Such as: the name isn\'t theirs'**
  String get payAccountRefuseHelp;

  /// No description provided for @payAccountRefusedDone.
  ///
  /// In en, this message translates to:
  /// **'Refused.'**
  String get payAccountRefusedDone;

  /// No description provided for @payAccountChanged.
  ///
  /// In en, this message translates to:
  /// **'This account no longer waits: it was changed or answered since. Look again.'**
  String get payAccountChanged;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @planTitle.
  ///
  /// In en, this message translates to:
  /// **'Your plan'**
  String get planTitle;

  /// No description provided for @daysLeftWord.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{day left} other{days left}}'**
  String daysLeftWord(int count);

  /// No description provided for @daysLeftPausedWord.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{day left, paused} other{days left, paused}}'**
  String daysLeftPausedWord(int count);

  /// No description provided for @daysToGoWord.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{day to go} other{days to go}}'**
  String daysToGoWord(int count);

  /// No description provided for @daysLeftOf.
  ///
  /// In en, this message translates to:
  /// **'{left} of {total} days left'**
  String daysLeftOf(int left, int total);

  /// No description provided for @statusEndsSoon.
  ///
  /// In en, this message translates to:
  /// **'Ends soon'**
  String get statusEndsSoon;

  /// No description provided for @backOnDay.
  ///
  /// In en, this message translates to:
  /// **'Back on {date}'**
  String backOnDay(String date);

  /// No description provided for @backEarly.
  ///
  /// In en, this message translates to:
  /// **'I\'m back early'**
  String get backEarly;

  /// No description provided for @frozenForDays.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{Frozen for 1 day} other{Frozen for {days} days}}'**
  String frozenForDays(int days);

  /// No description provided for @endsWord.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get endsWord;

  /// No description provided for @fromTo.
  ///
  /// In en, this message translates to:
  /// **'{from} to {to}'**
  String fromTo(String from, String to);

  /// No description provided for @visitsThisWeek.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No visits this week yet} =1{1 visit this week} other{{count} visits this week}}'**
  String visitsThisWeek(int count);

  /// No description provided for @visitsInMonth.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{visit in\n{month}} other{visits in\n{month}}}'**
  String visitsInMonth(int count, String month);

  /// No description provided for @visitsDialHint.
  ///
  /// In en, this message translates to:
  /// **'One mark a day, coloured when you came.'**
  String get visitsDialHint;

  /// No description provided for @visitsInMonthLabel.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 visit in {month}} other{{count} visits in {month}}}'**
  String visitsInMonthLabel(int count, String month);

  /// No description provided for @visitDeniedFor.
  ///
  /// In en, this message translates to:
  /// **'Not let in. {reason}'**
  String visitDeniedFor(String reason);

  /// No description provided for @qrShowAtDesk.
  ///
  /// In en, this message translates to:
  /// **'Show this at the front desk'**
  String get qrShowAtDesk;

  /// No description provided for @qrSecondsLeft.
  ///
  /// In en, this message translates to:
  /// **'Seconds to a new code'**
  String get qrSecondsLeft;

  /// No description provided for @qrNoScreenshots.
  ///
  /// In en, this message translates to:
  /// **'Screenshots won\'t work'**
  String get qrNoScreenshots;

  /// No description provided for @nextClassTitle.
  ///
  /// In en, this message translates to:
  /// **'{name}, {time}'**
  String nextClassTitle(String name, String time);

  /// No description provided for @measureNow.
  ///
  /// In en, this message translates to:
  /// **'{measure}, {value}'**
  String measureNow(String measure, String value);

  /// No description provided for @goalToGo.
  ///
  /// In en, this message translates to:
  /// **'{amount} to your goal'**
  String goalToGo(String amount);

  /// No description provided for @classesNext.
  ///
  /// In en, this message translates to:
  /// **'Next: {name}, {when}'**
  String classesNext(String name, String when);

  /// No description provided for @planStarted.
  ///
  /// In en, this message translates to:
  /// **'Started'**
  String get planStarted;

  /// No description provided for @planStarts.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get planStarts;

  /// No description provided for @planVisits.
  ///
  /// In en, this message translates to:
  /// **'Visits'**
  String get planVisits;

  /// No description provided for @freezeShort.
  ///
  /// In en, this message translates to:
  /// **'Freeze'**
  String get freezeShort;

  /// No description provided for @notificationsNew.
  ///
  /// In en, this message translates to:
  /// **'Notifications, {count} new'**
  String notificationsNew(int count);

  /// No description provided for @planBranches.
  ///
  /// In en, this message translates to:
  /// **'Branches'**
  String get planBranches;

  /// No description provided for @fromTogether.
  ///
  /// In en, this message translates to:
  /// **'{first}, {second}'**
  String fromTogether(String first, String second);

  /// No description provided for @invoiceWord.
  ///
  /// In en, this message translates to:
  /// **'Invoice'**
  String get invoiceWord;

  /// No description provided for @perDay.
  ///
  /// In en, this message translates to:
  /// **'{price} a day'**
  String perDay(String price);

  /// No description provided for @classGiveUpShort.
  ///
  /// In en, this message translates to:
  /// **'Give up'**
  String get classGiveUpShort;

  /// No description provided for @classesNoneOnDay.
  ///
  /// In en, this message translates to:
  /// **'No classes this day.'**
  String get classesNoneOnDay;

  /// No description provided for @plansNone.
  ///
  /// In en, this message translates to:
  /// **'No plans to buy in the app. Ask at the front desk.'**
  String get plansNone;

  /// No description provided for @classLeaveShort.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get classLeaveShort;

  /// No description provided for @trainingLeftWord.
  ///
  /// In en, this message translates to:
  /// **'left to book'**
  String get trainingLeftWord;

  /// No description provided for @trainingDates.
  ///
  /// In en, this message translates to:
  /// **'Dates'**
  String get trainingDates;

  /// No description provided for @languageSwitchTo.
  ///
  /// In en, this message translates to:
  /// **'Switch to Amharic'**
  String get languageSwitchTo;

  /// No description provided for @resendSeconds.
  ///
  /// In en, this message translates to:
  /// **'Seconds to resend'**
  String get resendSeconds;

  /// No description provided for @resendHint.
  ///
  /// In en, this message translates to:
  /// **'The SMS can take a moment'**
  String get resendHint;

  /// No description provided for @onboardingPage.
  ///
  /// In en, this message translates to:
  /// **'Page {page} of {count}'**
  String onboardingPage(int page, int count);

  /// No description provided for @progressLess.
  ///
  /// In en, this message translates to:
  /// **'{amount} less since {date}'**
  String progressLess(String amount, String date);

  /// No description provided for @progressMoreSince.
  ///
  /// In en, this message translates to:
  /// **'{amount} more since {date}'**
  String progressMoreSince(String amount, String date);

  /// No description provided for @progressSame.
  ///
  /// In en, this message translates to:
  /// **'No change since {date}'**
  String progressSame(String date);

  /// No description provided for @progressGoalLine.
  ///
  /// In en, this message translates to:
  /// **'Goal {target}'**
  String progressGoalLine(String target);

  /// No description provided for @progressGoalLineBy.
  ///
  /// In en, this message translates to:
  /// **'Goal {target} by {date}'**
  String progressGoalLineBy(String target, String date);

  /// No description provided for @progressBmiWord.
  ///
  /// In en, this message translates to:
  /// **'BMI'**
  String get progressBmiWord;

  /// No description provided for @progressAtHeight.
  ///
  /// In en, this message translates to:
  /// **'At {height}'**
  String progressAtHeight(String height);

  /// No description provided for @clockSince.
  ///
  /// In en, this message translates to:
  /// **'Since {time}'**
  String clockSince(String time);

  /// No description provided for @deskOtherDay.
  ///
  /// In en, this message translates to:
  /// **'Another day'**
  String get deskOtherDay;

  /// No description provided for @numbersTurnedAway.
  ///
  /// In en, this message translates to:
  /// **'{count} turned away'**
  String numbersTurnedAway(int count);

  /// No description provided for @numbersNewCount.
  ///
  /// In en, this message translates to:
  /// **'{count} new'**
  String numbersNewCount(int count);

  /// No description provided for @leadsToFollowUp.
  ///
  /// In en, this message translates to:
  /// **'To follow up today'**
  String get leadsToFollowUp;

  /// No description provided for @requestsYours.
  ///
  /// In en, this message translates to:
  /// **'Your requests'**
  String get requestsYours;

  /// No description provided for @leaveLeftTitle.
  ///
  /// In en, this message translates to:
  /// **'Annual leave left'**
  String get leaveLeftTitle;

  /// No description provided for @leaveLeftUntil.
  ///
  /// In en, this message translates to:
  /// **'{left} of {allowed} days, until {day}'**
  String leaveLeftUntil(int left, int allowed, String day);

  /// No description provided for @clockLeftToday.
  ///
  /// In en, this message translates to:
  /// **'{time} left of today\'s shift'**
  String clockLeftToday(String time);

  /// No description provided for @memberUntil.
  ///
  /// In en, this message translates to:
  /// **'{plan} · until {day}'**
  String memberUntil(String plan, String day);

  /// No description provided for @memberJoined.
  ///
  /// In en, this message translates to:
  /// **'Member since'**
  String get memberJoined;

  /// No description provided for @memberHomeBranch.
  ///
  /// In en, this message translates to:
  /// **'Home branch'**
  String get memberHomeBranch;

  /// No description provided for @cashShouldHold.
  ///
  /// In en, this message translates to:
  /// **'Your drawer should hold'**
  String get cashShouldHold;

  /// No description provided for @whatDueOn.
  ///
  /// In en, this message translates to:
  /// **'{what}, due {date}'**
  String whatDueOn(String what, String date);

  /// No description provided for @whatOverdue.
  ///
  /// In en, this message translates to:
  /// **'{what}, overdue'**
  String whatOverdue(String what);

  /// No description provided for @whatWasDue.
  ///
  /// In en, this message translates to:
  /// **'{what}, was due {date}'**
  String whatWasDue(String what, String date);

  /// No description provided for @whatDueToday.
  ///
  /// In en, this message translates to:
  /// **'{what}, due today'**
  String whatDueToday(String what);

  /// No description provided for @paymentDueOn.
  ///
  /// In en, this message translates to:
  /// **'Payment due {date}'**
  String paymentDueOn(String date);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['am', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'am':
      return AppLocalizationsAm();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
