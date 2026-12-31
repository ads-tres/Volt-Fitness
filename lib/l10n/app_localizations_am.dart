// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Amharic (`am`).
class AppLocalizationsAm extends AppLocalizations {
  AppLocalizationsAm([String locale = 'am']) : super(locale);

  @override
  String get appTitle => 'Volt';

  @override
  String get back => 'ተመለስ';

  @override
  String get language => 'ቋንቋ';

  @override
  String get languageSystem => 'የስልኩን ቋንቋ ተጠቀም';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageAmharic => 'አማርኛ';

  @override
  String get welcomeTitle => 'እንኳን ወደ Volt በደህና መጡ';

  @override
  String get welcomeSubtitle => 'ጂምዎ በመዘገበው ስልክ ቁጥር ይግቡ።';

  @override
  String get phoneLabel => 'ስልክ ቁጥር';

  @override
  String get continueButton => 'ቀጥል';

  @override
  String get smsNotice => 'ባለ 6 አሃዝ ኮድ በአጭር መልዕክት እንልክልዎታለን።';

  @override
  String testModeNotice(String code) {
    return 'የሙከራ ሁነታ · ኮድ $code';
  }

  @override
  String get phoneInvalid => 'እንደ 0911 23 45 67 ያለ የኢትዮጵያ ሞባይል ቁጥር ያስገቡ።';

  @override
  String get otpTitle => 'ኮዱን ያስገቡ';

  @override
  String otpSubtitle(String phone) {
    return 'ባለ 6 አሃዝ ኮድ ወደ $phone ልከናል።';
  }

  @override
  String get verifyButton => 'አረጋግጥ';

  @override
  String resendIn(String time) {
    return 'ኮዱን በ$time ውስጥ እንደገና መላክ ይችላሉ';
  }

  @override
  String get resendCode => 'ኮዱን እንደገና ላክ';

  @override
  String get codeResent => 'አዲስ ኮድ ልከንልዎታል።';

  @override
  String get otpInvalid => 'ኮዱ ትክክል አይደለም። መልዕክቱን አረጋግጠው እንደገና ይሞክሩ።';

  @override
  String get otpExpired => 'ኮዱ ጊዜው አልፎበታል። አዲስ ኮድ ይጠይቁ።';

  @override
  String get otpTooManyAttempts =>
      'ብዙ የተሳሳቱ ኮዶች ገብተዋል። ለአንድ ደቂቃ ቆይተው አዲስ ኮድ ይጠይቁ።';

  @override
  String get selectGymTitle => 'ጂምዎን ይምረጡ';

  @override
  String get selectGymSubtitle =>
      'ቁጥርዎ ከአንድ በላይ ጂም ተመዝግቧል። በኋላ ከመገለጫዎ መቀየር ይችላሉ።';

  @override
  String get noGymTitle => 'ጂም አልተገኘም';

  @override
  String noGymMessage(String phone) {
    return 'ለ$phone የተመዘገበ አባልነት አላገኘንም። ይህን ቁጥር እንዲመዘግቡ የጂምዎን እንግዳ መቀበያ ይጠይቁ።';
  }

  @override
  String get useAnotherNumber => 'ሌላ ቁጥር ተጠቀም';

  @override
  String get onboardingTrainTitle => 'ጂምዎ\nበኪስዎ ውስጥ';

  @override
  String get onboardingTrainBody => 'አባልነትዎ፣ መግቢያዎችዎ እና ክፍያዎችዎ በአንድ መተግበሪያ።';

  @override
  String get onboardingCheckInTitle => 'በአንድ ስካን\nይግቡ';

  @override
  String get onboardingCheckInBody => 'QR ኮድዎን በእንግዳ መቀበያው ያሳዩ። የሚረሳ ካርድ የለም።';

  @override
  String get onboardingRenewTitle => 'ያለ ሰልፍ\nያድሱ';

  @override
  String get onboardingRenewBody =>
      'ያለብዎትን ይመልከቱ፣ በስልክዎ ይክፈሉ እና ዕቅድዎ ከማለቁ በፊት ማስታወሻ ያግኙ።';

  @override
  String get next => 'ቀጣይ';

  @override
  String get getStarted => 'እንጀምር';

  @override
  String get skip => 'ዝለል';

  @override
  String get navHome => 'መነሻ';

  @override
  String get navMembership => 'ዕቅድ';

  @override
  String get navQr => 'የእኔ QR';

  @override
  String get navPayments => 'ክፍያዎች';

  @override
  String get navProfile => 'መገለጫ';

  @override
  String greeting(String name) {
    return 'ሰላም፣ $name';
  }

  @override
  String get greetingNoName => 'ሰላም';

  @override
  String get showQrTitle => 'QR ኮዴን አሳይ';

  @override
  String get showQrSubtitle => 'ለመግባት በእንግዳ መቀበያው ያስቃኙት።';

  @override
  String get quickAccess => 'ፈጣን መዳረሻ';

  @override
  String get frontDesk => 'እንግዳ መቀበያ';

  @override
  String get switchGym => 'ቀይር';

  @override
  String get signOut => 'ውጣ';

  @override
  String appVersion(String version, String build) {
    return 'Volt $version ($build)';
  }

  @override
  String gaugeDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ቀናት',
      one: '1 ቀን',
    );
    return '$_temp0';
  }

  @override
  String gaugeEnds(String date) {
    return '$date ያበቃል';
  }

  @override
  String gaugeEnded(String date) {
    return '$date አብቅቷል';
  }

  @override
  String gaugeStarts(String date) {
    return '$date ይጀምራል';
  }

  @override
  String get gaugeLastDay => 'የመጨረሻ ቀን';

  @override
  String get gaugeEndsToday => 'ዛሬ ያበቃል';

  @override
  String get gaugeCancelled => 'ተሰርዟል';

  @override
  String get gaugeNoPlan => 'ዕቅድ የለም';

  @override
  String get gaugeNoPlanHint => 'ጂምዎ ዕቅድ እንዲጀምርልዎ ይጠይቁ';

  @override
  String get renew => 'አድስ';

  @override
  String get recentVisits => 'የቅርብ ጊዜ ጉብኝቶች';

  @override
  String get seeAll => 'ሁሉንም ይመልከቱ';

  @override
  String get today => 'ዛሬ';

  @override
  String get yesterday => 'ትናንት';

  @override
  String get visitCheckedIn => 'ገብተዋል';

  @override
  String get visitDenied => 'አልገቡም';

  @override
  String get noVisitsYet => 'እስካሁን ጉብኝት የለም። መግቢያዎችዎ እዚህ ይታያሉ።';

  @override
  String get offlineNotice => 'ከኢንተርኔት ውጭ ነዎት። ይህ ለመጨረሻ ጊዜ ያየነው ነው።';

  @override
  String get loadFailed => 'ይህንን መጫን አልቻልንም።';

  @override
  String get reasonMembershipExpired => 'አባልነቱ አብቅቷል';

  @override
  String get reasonMembershipFrozen => 'አባልነቱ ለጊዜው ቆሟል';

  @override
  String get reasonOutsideHours => 'ከዕቅድዎ ሰዓት ውጭ';

  @override
  String get reasonBranchNotAllowed => 'ይህ ቅርንጫፍ በዕቅድዎ ውስጥ የለም';

  @override
  String get reasonNoVisitsRemaining => 'የቀረ ጉብኝት የለም';

  @override
  String get reasonAlreadyCheckedIn => 'ቀድመው ገብተዋል';

  @override
  String get reasonOther => 'መግባት አልተፈቀደም';

  @override
  String get visitsTitle => 'ጉብኝቶች';

  @override
  String get statusActive => 'ንቁ';

  @override
  String get statusFrozen => 'ለጊዜው የቆመ';

  @override
  String get statusExpired => 'ያበቃ';

  @override
  String get statusPending => 'በቅርቡ የሚጀምር';

  @override
  String get statusCancelled => 'የተሰረዘ';

  @override
  String get statusUnknown => 'ያልታወቀ';

  @override
  String daysLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ቀናት ቀርተዋል',
      one: '1 ቀን ቀርቷል',
    );
    return '$_temp0';
  }

  @override
  String visitsLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ጉብኝቶች ቀርተዋል',
      one: '1 ጉብኝት ቀርቷል',
    );
    return '$_temp0';
  }

  @override
  String get allowedBranches => 'መጠቀም የሚችሏቸው ቅርንጫፎች';

  @override
  String frozenNotice(String date) {
    return 'አባልነትዎ እስከ $date ድረስ ለጊዜው ቆሟል።';
  }

  @override
  String graceNotice(String date) {
    return 'ዕቅድዎ አብቅቷል፤ ሆኖም ጂሙ እስከ $date ድረስ ያስገባዎታል።';
  }

  @override
  String get noPlanTitle => 'ንቁ ዕቅድ የለም';

  @override
  String get noPlanBody => 'ዕቅድ እንዲጀምሩልዎ የጂምዎን እንግዳ መቀበያ ይጠይቁ።';

  @override
  String get renewPlan => 'ዕቅድ አድስ';

  @override
  String qrNewCodeIn(int seconds) {
    return 'አዲስ ኮድ በ$seconds ሰከንድ';
  }

  @override
  String get qrWorksOffline => 'ያለ ኢንተርኔት ይሰራል።';

  @override
  String get qrImageLabel => 'ለመግቢያ የሚሆን QR ኮድ';

  @override
  String get qrSetupTitle => 'QR ኮድዎን ለማዘጋጀት ከኢንተርኔት ጋር ይገናኙ';

  @override
  String get qrSetupBody =>
      'QR ኮድዎ ለመጀመሪያ ጊዜ የሚዘጋጀው በኢንተርኔት ነው። ከዚያ በኋላ ያለ ኢንተርኔት ይሰራል።';

  @override
  String get qrReplacedTitle => 'QR ኮድዎ በሌላ ስልክ ላይ ነው';

  @override
  String get qrReplacedBody =>
      'በሌላ ስልክ ስላዘጋጁት እዚህ ያለው ኮድ መስራት አቁሟል። ወደዚህ ስልክ ይመልሱት?';

  @override
  String get qrUseThisPhone => 'ይህን ስልክ ተጠቀም';

  @override
  String get qrRevokedTitle => 'QR ኮድዎ ጠፍቷል';

  @override
  String get qrRevokedBody => 'እንደገና እንዲያበሩት የጂምዎን እንግዳ መቀበያ ይጠይቁ።';

  @override
  String get settings => 'ቅንብሮች';

  @override
  String get calendar => 'የቀን አቆጣጠር';

  @override
  String get calendarAuto => 'እንደ ቋንቋው';

  @override
  String get calendarGregorian => 'ጎርጎርዮሳዊ';

  @override
  String get calendarEthiopian => 'ኢትዮጵያዊ';

  @override
  String get calendarBoth => 'ሁለቱም';

  @override
  String get devices => 'የገቡባቸው መሣሪያዎች';

  @override
  String get thisPhone => 'ይህ ስልክ';

  @override
  String lastActive(String date) {
    return 'ለመጨረሻ ጊዜ የታየው $date';
  }

  @override
  String signOutDeviceTitle(String device) {
    return 'ከ$device ይውጡ?';
  }

  @override
  String get signOutDeviceBody =>
      'እንደገና ለመግባት አዲስ የኤስኤምኤስ ኮድ ያስፈልገዋል፤ የሱ QR ኮድም መስራት ያቆማል።';

  @override
  String get cancel => 'ይቅር';

  @override
  String get amountDue => 'የሚከፈል መጠን';

  @override
  String dueOn(String date) {
    return 'እስከ $date';
  }

  @override
  String get dueDate => 'የመክፈያ ቀን';

  @override
  String get paymentDue => 'ያልተከፈለ ክፍያ';

  @override
  String get payNow => 'አሁን ክፈል';

  @override
  String get pay => 'ክፈል';

  @override
  String payAmount(String amount) {
    return '$amount ክፈል';
  }

  @override
  String get plansTitle => 'ዕቅድዎን ያድሱ ወይም ይቀይሩ';

  @override
  String get choosePlan => 'ምረጥ';

  @override
  String get historyTitle => 'ታሪክ';

  @override
  String get noInvoices => 'እስካሁን ክፍያ የለም።';

  @override
  String get invoiceStatusOpen => 'ያልተከፈለ';

  @override
  String get invoiceStatusPaid => 'የተከፈለ';

  @override
  String get invoiceStatusVoid => 'የተሰረዘ';

  @override
  String invoiceTitle(String number) {
    return 'የክፍያ መጠየቂያ $number';
  }

  @override
  String get issuedOn => 'የወጣበት';

  @override
  String get total => 'ጠቅላላ';

  @override
  String get receiptTitle => 'ደረሰኝ';

  @override
  String get paidOn => 'የተከፈለበት';

  @override
  String get paymentMethod => 'የክፍያ መንገድ';

  @override
  String get paymentReference => 'መለያ ቁጥር';

  @override
  String get openReceipt => 'ደረሰኙን ክፈት';

  @override
  String get invoicesTitle => 'የክፍያ መጠየቂያዎች';

  @override
  String get invoicesSubtitle => 'ጂምዎ ያስከፈለዎት፣ እንደ ቁም ሳጥን ያሉ';

  @override
  String get invoiceStatusPartPaid => 'በከፊል የተከፈለ';

  @override
  String get invoiceOverdue => 'የመክፈያ ጊዜው ያለፈ';

  @override
  String get invoiceRepeating => 'የሚደጋገም የክፍያ መጠየቂያ';

  @override
  String get invoicePaidSoFar => 'እስካሁን የተከፈለ';

  @override
  String get invoiceBalanceDue => 'ቀሪ ዕዳ';

  @override
  String get invoiceBranch => 'ቅርንጫፍ';

  @override
  String get invoiceNote => 'ማስታወሻ';

  @override
  String invoiceLineQuantity(int quantity, String price) {
    return '$quantity × $price';
  }

  @override
  String get invoicePayHint => 'እዚህ በቻፓ ወይም በእንግዳ መቀበያው ይክፈሉ።';

  @override
  String receiptNumberTitle(String number) {
    return 'ደረሰኝ $number';
  }

  @override
  String get securedByChapa => 'በቻፓ የተጠበቀ ክፍያ፦ ቴሌብር፣ ሲቢኢ ብር፣ ካርዶች';

  @override
  String get checkoutTitle => 'በቻፓ ይክፈሉ';

  @override
  String get leaveCheckoutTitle => 'ክፍያውን ትተው ይወጣሉ?';

  @override
  String get leaveCheckoutBody => 'ቀድመው ከፍለው ከሆነ አሁንም እናረጋግጠዋለን።';

  @override
  String get leave => 'ውጣ';

  @override
  String get stay => 'ቆይ';

  @override
  String get resultConfirming => 'ክፍያዎን እያረጋገጥን ነው';

  @override
  String get resultConfirmingBody => 'ብዙውን ጊዜ ጥቂት ሰከንዶች ይወስዳል።';

  @override
  String get resultSucceeded => 'ክፍያው ደርሷል';

  @override
  String resultSucceededUntil(String date) {
    return 'አባልነትዎ እስከ $date ድረስ ንቁ ነው።';
  }

  @override
  String get resultSucceededBody => 'እናመሰግናለን። ደረሰኝዎ ዝግጁ ነው።';

  @override
  String get resultFailed => 'ክፍያው አልተሳካም';

  @override
  String get resultFailedBody => 'ቻፓ ክፍያውን ማጠናቀቅ አልቻለም። እንደገና መሞከር ይችላሉ።';

  @override
  String get resultNotFinished => 'ክፍያው አልተጠናቀቀም';

  @override
  String get resultNotFinishedBody => 'ከመክፈልዎ በፊት ስለወጡ ዕቅድዎ አልተቀየረም።';

  @override
  String get resultStillConfirming => 'አሁንም እያረጋገጥን ነው';

  @override
  String get resultStillConfirmingBody =>
      'ቻፓ ክፍያውን እስካሁን አላረጋገጠም። ይህን ገጽ መተው ይችላሉ፤ እንዳረጋገጠ አባልነትዎ ይዘመናል።';

  @override
  String get viewReceipt => 'ደረሰኝ ይመልከቱ';

  @override
  String get backToPayments => 'ወደ ክፍያዎች ተመለስ';

  @override
  String get done => 'ጨርስ';

  @override
  String get notificationsTitle => 'ማሳወቂያዎች';

  @override
  String get markAllRead => 'ሁሉንም እንደተነበቡ ምልክት አድርግ';

  @override
  String get unread => 'ያልተነበበ';

  @override
  String get noNotifications => 'እስካሁን ምንም የለም';

  @override
  String get noNotificationsBody =>
      'ዕቅድዎ ሊያበቃ ሲቃረብ፣ ክፍያ ሲደርስ ወይም ጂምዎ ዜና ሲኖረው እዚህ እናሳውቅዎታለን።';

  @override
  String get pushPromptTitle => 'ማሳወቂያዎችን ያብሩ';

  @override
  String get pushPromptBody => 'ዕቅድዎ ከማለቁ በፊት ማስታወሻ ያግኙ፤ ክፍያዎ ሲፈጸምም ይወቁ።';

  @override
  String get turnOn => 'አብራ';

  @override
  String get notNow => 'አሁን አይደለም';

  @override
  String get pushBlockedTitle => 'ማሳወቂያዎች ጠፍተዋል';

  @override
  String get pushBlockedBody =>
      'ማስታወሻዎችን ለማግኘት በስልክዎ ቅንብሮች ውስጥ ለVolt ማሳወቂያዎችን ይፍቀዱ።';

  @override
  String get openSettings => 'ቅንብሮችን ክፈት';

  @override
  String get pushUnavailable =>
      'ይህ የመተግበሪያው ስሪት እስካሁን ወደ ስልክዎ ማሳወቂያ መላክ አይችልም። ሆኖም በመነሻ ገጹ ላይ ካለው ደወል ማንበብ ይችላሉ።';

  @override
  String get notifyMeAbout => 'ስለሚከተሉት አሳውቀኝ';

  @override
  String get topicMembership => 'ዕቅዴ';

  @override
  String get topicMembershipHint => 'ሊያበቃ ሲል፣ ሲያበቃ ወይም ሲታደስ';

  @override
  String get topicPayments => 'ክፍያዎች';

  @override
  String get topicPaymentsHint => 'አዲስ የክፍያ መጠየቂያዎች፣ የመክፈያ ቀኖች እና ደረሰኞች';

  @override
  String get topicVisits => 'መግቢያዎች';

  @override
  String get topicVisitsHint => 'መግቢያ ተቀባይነት ሳያገኝ ሲቀር';

  @override
  String get topicAnnouncements => 'የጂምዎ ዜናዎች';

  @override
  String get topicAnnouncementsHint => 'የስራ ሰዓት፣ የመዘጋት ቀኖች እና ዝግጅቶች';

  @override
  String get inboxKeepsAll =>
      'አንድን ርዕስ ማጥፋት በስልክዎ ላይ የሚመጡ ማሳወቂያዎችን ብቻ ያቆማል። ሁሉንም አሁንም በመነሻ ገጹ ላይ ካለው ደወል ማንበብ ይችላሉ።';

  @override
  String get retry => 'እንደገና ሞክር';

  @override
  String get errorNetwork => 'የኢንተርኔት ግንኙነት የለም። ግንኙነትዎን አረጋግጠው እንደገና ይሞክሩ።';

  @override
  String get errorSessionExpired => 'ክፍለ ጊዜዎ አብቅቷል። እባክዎ እንደገና ይግቡ።';

  @override
  String get errorForbidden => 'ይህንን ለማግኘት ፈቃድ የለዎትም።';

  @override
  String get errorNotFound => 'የፈለጉትን ማግኘት አልቻልንም።';

  @override
  String get errorConflict => 'ይህ በመሃል ተቀይሯል። አድሰው እንደገና ይሞክሩ።';

  @override
  String get errorValidation => 'አንዳንድ መረጃዎች መስተካከል አለባቸው። አረጋግጠው እንደገና ይሞክሩ።';

  @override
  String get errorRateLimited =>
      'በጣም ብዙ ሙከራዎች ተደርገዋል። እባክዎ ትንሽ ቆይተው እንደገና ይሞክሩ።';

  @override
  String get errorUpdateRequired =>
      'ይህ የመተግበሪያው ስሪት ከአሁን በኋላ አይደገፍም። ለመቀጠል እባክዎ ያዘምኑ።';

  @override
  String get errorServer => 'በእኛ በኩል ችግር ተፈጥሯል። እባክዎ ቆይተው እንደገና ይሞክሩ።';

  @override
  String get errorUnexpected => 'የሆነ ችግር ተፈጥሯል። እባክዎ እንደገና ይሞክሩ።';

  @override
  String get deskTitle => 'ቮልት ዴስክ';

  @override
  String get deskSignInTitle => 'ወደ መቀበያ ዴስክ ይግቡ';

  @override
  String get deskSignInBody => 'ከጂሙ በመጣው ኤስኤምኤስ ያዘጋጁትን ስልክ ቁጥርና የይለፍ ቃል ይጠቀሙ።';

  @override
  String get deskPassword => 'የይለፍ ቃል';

  @override
  String get deskSignIn => 'ግባ';

  @override
  String get deskNoGym => 'ይህ ቁጥር በየትኛውም ጂም ሠራተኛ አይደለም።';

  @override
  String get deskChooseGym => 'ጂሙን ይምረጡ';

  @override
  String get deskChooseBranch => 'ይህ ዴስክ በየትኛው ቅርንጫፍ ነው?';

  @override
  String get deskNoBranches =>
      'በዚህ ጂም በየትኛውም ቅርንጫፍ ገና አልተመደቡም። የጂሙን ባለቤት ይጠይቁ።';

  @override
  String get deskChangeBranch => 'ቅርንጫፍ ቀይር';

  @override
  String get deskMenu => 'ምናሌ';

  @override
  String get deskPointCamera => 'ካሜራውን ወደ አባሉ QR ኮድ ያዙሩ';

  @override
  String get deskCameraDenied =>
      'ለቮልት ዴስክ ካሜራ ጠፍቷል። ለመቃኘት በስልኩ ቅንብሮች ውስጥ ይፍቀዱ።';

  @override
  String get deskCameraFailed =>
      'ካሜራው መጀመር አልቻለም። ካሜራውን የሚጠቀሙ ሌሎች መተግበሪያዎችን ዝግተው እንደገና ይሞክሩ።';

  @override
  String get deskLetIn => 'ገብቷል';

  @override
  String get deskTurnedAway => 'አልገባም';

  @override
  String deskPlanUntil(String plan, String date) {
    return '$plan · እስከ $date';
  }

  @override
  String deskOwes(String amount) {
    return 'ዕዳ $amount';
  }

  @override
  String get deskTapToContinue => 'ቀጣዩን አባል ለመቃኘት ይንኩ';

  @override
  String get deskReasonCredentialInvalid => 'የአባል ኮድ አይደለም፣ ወይም የሌላ ጂም ኮድ ነው';

  @override
  String get deskReasonCredentialRevoked =>
      'የዚህ ስልክ ኮድ ተተክቷል። አባሉ መተግበሪያውን እንዲከፍት ይጠይቁ።';

  @override
  String get deskReasonCodeExpired =>
      'ኮዱ ጊዜው አልፎበታል። የአባሉ ስልክ ሰዓት ትክክል ላይሆን ይችላል።';

  @override
  String get deskReasonCodeAlreadyUsed =>
      'ይህ ኮድ ቀድሞ ተቃኝቷል። መተግበሪያው አሁን የሚያሳየውን ኮድ ይጠይቁ።';

  @override
  String get deskReasonOutsideHours => 'ቅርንጫፉ አሁን ዝግ ነው';

  @override
  String get deskReasonMembershipNone => 'ለዛሬ አባልነት የለም';

  @override
  String get deskReasonMembershipExpired => 'አባልነቱ አልቋል';

  @override
  String get deskReasonMembershipFrozen => 'አባልነቱ ዛሬ ታግዷል';

  @override
  String get deskReasonBranchNotAllowed => 'አባልነቱ በዚህ ቅርንጫፍ አይሰራም';

  @override
  String get deskReasonVisitsUsedUp =>
      'የጥቅሉ ጉብኝቶች በሙሉ ተጠቅመዋል ወይም ለተያዙ የቡድን ስልጠናዎች ተይዘዋል';

  @override
  String get deskReasonAlreadyCheckedIn => 'ከጥቂት ጊዜ በፊት ገብቷል';

  @override
  String get deskReasonOther => 'አልገባም';

  @override
  String get deskTabScan => 'ቃኝ';

  @override
  String get deskTabDesk => 'ዴስክ';

  @override
  String get deskTabToday => 'ዛሬ';

  @override
  String get deskSearchMembers => 'ስም ወይም ስልክ ቁጥር';

  @override
  String get deskSearchHint => 'ያለ ስልካቸው የመጡ አባልን ይፈልጉና ያስገቡ።';

  @override
  String get deskNoMembersFound => 'የሚመሳሰል የዚህ ጂም አባል የለም።';

  @override
  String get deskCheckIn => 'አስገባ';

  @override
  String get deskTodayTitle => 'ዛሬ በዚህ ቅርንጫፍ';

  @override
  String get deskTodayEmpty => 'ዛሬ እዚህ እስካሁን የገባ የለም።';

  @override
  String get deskUnknownMember => 'ያልታወቀ ኮድ';

  @override
  String get freezeDays => 'የማቆሚያ ቀናት';

  @override
  String freezeDaysLeftOf(int left, int allowed) {
    return 'ከ$allowed $left ቀርቷል';
  }

  @override
  String get freezeMembership => 'አባልነቴን ለጊዜው አቁም';

  @override
  String get freezeSheetTitle => 'አባልነትዎን ለጊዜው ያቁሙ';

  @override
  String get freezeSheetBody =>
      'ዕቅድዎ በእነዚህ ቀናት ይቆማል፤ የሚያልቅበት ቀንም በዚያው ልክ ይራዘማል።';

  @override
  String get freezeFirstDay => 'የመጀመሪያ ቀን';

  @override
  String get freezeLastDay => 'የመጨረሻ ቀን';

  @override
  String freezeSummary(int days, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days ቀናት',
      one: '1 ቀን',
    );
    return '$_temp0 · ዕቅድዎ $date ላይ ያልቃል';
  }

  @override
  String freezeTooManyDays(int left) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: 'የቀሩት $left የማቆሚያ ቀናት ብቻ ናቸው።',
      one: 'የቀረው 1 የማቆሚያ ቀን ብቻ ነው።',
    );
    return '$_temp0';
  }

  @override
  String get freezeReason => 'ምክንያት (አማራጭ)';

  @override
  String get freezeReasonHint => 'ጉዞ፣ ሕመም…';

  @override
  String get freezeConfirm => 'አቁም';

  @override
  String freezeDone(String from, String to) {
    return 'ከ$from እስከ $to ቆሟል።';
  }

  @override
  String freezeCurrent(String from, String to) {
    return 'ከ$from እስከ $to ቆሟል';
  }

  @override
  String freezeComing(String from, String to) {
    return 'ከ$from እስከ $to ይቆማል';
  }

  @override
  String freezeLength(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days ቀናት',
      one: '1 ቀን',
    );
    return '$_temp0';
  }

  @override
  String get freezeBack => 'ተመልሻለሁ';

  @override
  String get freezeCancel => 'ማቆሙን ሰርዝ';

  @override
  String get freezeBackTitle => 'ማቆሙን ዛሬ ይጨርሱ?';

  @override
  String get freezeBackBody =>
      'ከዛሬ ጀምሮ ጂሙን መጠቀም ይችላሉ። ያልተጠቀሙባቸው የማቆሚያ ቀናት ይመለሱልዎታል፤ ዕቅድዎም ቀድሞ ያልቃል።';

  @override
  String get freezeCancelTitle => 'ይህን ማቆም ይሰርዙ?';

  @override
  String get freezeCancelBody =>
      'የማቆሚያ ቀናቱ ይመለሱልዎታል፤ ዕቅድዎ የሚያልቅበት ቀንም ወደ ቀድሞው ይመለሳል።';

  @override
  String get freezeKeep => 'ይቆይ';

  @override
  String get freezeEnded => 'እንኳን ደህና መጡ! ማቆሙ አብቅቷል።';

  @override
  String get freezeCancelled => 'ማቆሙ ተሰርዟል።';

  @override
  String get deskSavedOffline => 'ተቀምጧል፤ ኢንተርኔት ሲመለስ ይረጋገጣል';

  @override
  String get deskSavedOfflineBody =>
      'አሁን ኢንተርኔት የለም። እርግጠኛ ከሆኑ ያስገቡ፤ ስካኑ ሲላክ ውጤቱ በዛሬ ገጽ ላይ ይታያል።';

  @override
  String deskWaitingBadge(int count) {
    return '$count በመጠባበቅ ላይ';
  }

  @override
  String get deskWaitingBody => 'ያለ ኢንተርኔት የተስካኑ። ዴስኩ ኢንተርኔት እንዳገኘ ይላካሉ።';

  @override
  String deskWaitingRow(String time) {
    return '$time ላይ የተስካነ';
  }

  @override
  String get deskSendNow => 'አሁን ላክ';

  @override
  String get deskOfflineChip => 'ያለ ኢንተርኔት የተስካነ';

  @override
  String deskDroppedNotice(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ስካኖች ከአንድ ቀን በላይ ስለቆዩ መላክ አልተቻለም።',
      one: '1 ስካን ከአንድ ቀን በላይ ስለቆየ መላክ አልተቻለም።',
    );
    return '$_temp0';
  }

  @override
  String get deskDismiss => 'ዝጋ';

  @override
  String get deskInboxTitle => 'መልዕክቶች';

  @override
  String get deskMarkAllRead => 'ሁሉንም እንደተነበበ ምልክት አድርግ';

  @override
  String get deskInboxEmpty =>
      'እስካሁን መልዕክት የለም። የኦንላይን ክፍያዎች፣ የሚመለሱ ገንዘቦች፣ በመተግበሪያው የቆሙ አባልነቶች እና የሚደወልላቸው አባላት እዚህ ይታያሉ።';

  @override
  String get deskOpenPanel => 'በሰራተኞች ፓነል ክፈት';

  @override
  String get deskViewMessage => 'ይመልከቱ';

  @override
  String get deskNotificationSettings => 'ማሳወቂያዎች';

  @override
  String get deskTopicOnlinePayments => 'የኦንላይን ክፍያዎች';

  @override
  String get deskTopicRefunds => 'የሚመለሱ ገንዘቦች';

  @override
  String get deskTopicAppFreezes => 'በመተግበሪያው የቆሙ አባልነቶች';

  @override
  String get deskTopicMembersToCall => 'የሚደወልላቸው አባላት';

  @override
  String get deskChannelPush => 'ፑሽ';

  @override
  String get deskChannelSms => 'ኤስኤምኤስ';

  @override
  String get deskQuietHours => 'ከምሽቱ 3:00 እስከ ጠዋቱ 1:00 ኤስኤምኤስ አይላክም።';

  @override
  String get promoCodeAsk => 'የቅናሽ ኮድ አለዎት?';

  @override
  String get promoCodeHint => 'የቅናሽ ኮድ';

  @override
  String get promoCodeApply => 'ተግብር';

  @override
  String promoCodeApplied(String code) {
    return '$code ተተግብሯል';
  }

  @override
  String get promoCodeRemove => 'ኮዱን አስወግድ';

  @override
  String get branchesTitle => 'ቅርንጫፎች እና የስራ ሰዓታት';

  @override
  String get branchAlwaysOpen => 'ሁልጊዜ ክፍት';

  @override
  String branchOpenUntil(String time) {
    return 'አሁን ክፍት · እስከ $time';
  }

  @override
  String branchClosedOpensAt(String time) {
    return 'ዝግ · $time ይከፈታል';
  }

  @override
  String get branchClosed => 'ዝግ';

  @override
  String get branchOnYourPlan => 'የእርስዎ ዕቅድ';

  @override
  String get yourOtherPlans => 'ሌሎች እቅዶችዎ';

  @override
  String planDates(String from, String to) {
    return '$from – $to';
  }

  @override
  String planPaidOf(String paid, String price) {
    return 'ከ$price $paid ተከፍሏል';
  }

  @override
  String get freezeByYou => 'በመተግበሪያው እርስዎ ያቆሙት';

  @override
  String get freezeByGym => 'ጂሙ ያቆመው';

  @override
  String get numbersTitle => 'ቁጥሮች';

  @override
  String get numbersToday => 'ዛሬ';

  @override
  String get numbersWeek => '7 ቀናት';

  @override
  String get numbersMonth => '30 ቀናት';

  @override
  String get numbersAllBranches => 'ሁሉም ቅርንጫፎቼ';

  @override
  String get numbersCheckIns => 'መግቢያዎች';

  @override
  String get numbersMoney => 'ገንዘብ';

  @override
  String get numbersTaken => 'የተሰበሰበ';

  @override
  String get numbersReceived => 'የተቀበልነው';

  @override
  String get numbersRefunded => 'የተመለሰ';

  @override
  String numbersOpenLinks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ክፍት የክፍያ ሊንኮች',
      one: '1 ክፍት የክፍያ ሊንክ',
    );
    return '$_temp0';
  }

  @override
  String numbersRefundsNeeded(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count የሚመለሱ ገንዘቦች',
      one: '1 የሚመለስ ገንዘብ',
    );
    return '$_temp0';
  }

  @override
  String get numbersOwed => 'ዕዳ';

  @override
  String numbersOwedMembers(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'በ$count አባላት',
      one: 'በ1 አባል',
    );
    return '$_temp0';
  }

  @override
  String get numbersMembers => 'አባላት';

  @override
  String get numbersActive => 'ንቁ';

  @override
  String get numbersNew => 'አዲስ';

  @override
  String get numbersSoldAtDesk => 'በዴስክ የተሸጡ እቅዶች';

  @override
  String get numbersSoldInApp => 'በመተግበሪያው የተሸጡ እቅዶች';

  @override
  String get numbersBusyHours => 'የተጨናነቁ ሰዓታት';

  @override
  String get numbersToCall => 'የሚደወልላቸው አባላት';

  @override
  String get numbersNoOneToCall => 'የሚደወልለት የለም፤ በሚቀጥሉት ቀናት የሚያልቅ ዕቅድ የለም።';

  @override
  String numbersEnds(String date) {
    return '$date ያልቃል';
  }

  @override
  String numbersCall(String phone) {
    return 'ወደ $phone ይደውሉ';
  }

  @override
  String get deskDecidedOffline => 'ያለ ኢንተርኔት የተወሰነ';

  @override
  String get deskReasonNoDoorList => 'ኢንተርኔት የለም፤ ለማረጋገጥ የበር ዝርዝርም የለም';

  @override
  String deskOfflineRefused(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ሰርቨሩ $count ያለ ኢንተርኔት የተስካኑ አልመዘገበም።',
      one: 'ሰርቨሩ 1 ያለ ኢንተርኔት የተስካነ አልመዘገበም።',
    );
    return '$_temp0';
  }

  @override
  String deskOfflineToReview(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'በፓነሉ የሚታዩ $count ያለ ኢንተርኔት የገቡ።',
      one: 'በፓነሉ የሚታይ 1 ያለ ኢንተርኔት የገባ።',
    );
    return '$_temp0';
  }

  @override
  String get deskNoInternetDemo => 'ኢንተርኔት የለም (ሙከራ)';

  @override
  String deskServerDisagrees(String reason) {
    return 'ሰርቨር፦ $reason፤ በፓነሉ ይመልከቱ';
  }

  @override
  String branchClosedToday(String reason) {
    return 'ዛሬ ዝግ ነው፦ $reason';
  }

  @override
  String branchOtherHoursToday(String hours, String reason) {
    return 'ዛሬ ሌላ ሰዓት፦ $hours · $reason';
  }

  @override
  String branchHoursNextDay(String hours) {
    return '$hours (በማግስቱ)';
  }

  @override
  String get branchClosuresComing => 'የሚዘጋባቸው ቀናት እና ሌላ ሰዓት';

  @override
  String get branchEveryYear => 'በየዓመቱ';

  @override
  String get photoChange => 'ፎቶዎን ይቀይሩ';

  @override
  String get photoTitle => 'የእርስዎ ፎቶ';

  @override
  String get photoBody => 'ሲገቡ ዴስኩ ያየዋል፤ ቁጥርዎ በተመዘገበባቸው ጂሞች ሁሉ።';

  @override
  String get photoTake => 'ፎቶ አንሳ';

  @override
  String get photoChoose => 'ከጋለሪ ምረጥ';

  @override
  String get photoRemove => 'ፎቶውን አስወግድ';

  @override
  String get photoSaved => 'ፎቶዎ ተቀምጧል።';

  @override
  String get photoRemoved => 'ፎቶዎ ተወግዷል።';

  @override
  String deskMemberPhoto(String name) {
    return 'የ$name ፎቶ';
  }

  @override
  String deskPhotoSaved(String name) {
    return 'የ$name ፎቶ ተቀምጧል።';
  }

  @override
  String deskPhotoRemoved(String name) {
    return 'የ$name ፎቶ ተወግዷል።';
  }

  @override
  String get deskTakePayment => 'ክፍያ ተቀበል';

  @override
  String payTitle(String name) {
    return 'ከ$name ክፍያ';
  }

  @override
  String get payBody =>
      'አባሉ በዴስኩ የከፈለውን ገንዘብ ይመዝግቡ፣ ወይም በመስመር ላይ እንዲከፍሉ ሊንክ በኤስኤምኤስ ይላኩ።';

  @override
  String get payWhat => 'የሚከፍሉት ለምን እንደሆነ';

  @override
  String get payAmountLabel => 'መጠን';

  @override
  String payAmountHelp(String due) {
    return 'እስከ $due ይቀራል';
  }

  @override
  String get payAmountInvalid => 'እንደ 500 ወይም 500.50 ያለ መጠን ያስገቡ።';

  @override
  String get payMethod => 'እንዴት ከፈሉ';

  @override
  String get payCash => 'ጥሬ ገንዘብ';

  @override
  String get payTelebirr => 'ቴሌብር';

  @override
  String get payCbeBirr => 'ሲቢኢ ብር';

  @override
  String get payBankTransfer => 'የባንክ ዝውውር';

  @override
  String get payReference => 'የግብይት ቁጥር';

  @override
  String get payReferenceHelp => 'ከክፍያ ማረጋገጫው';

  @override
  String get payPaidOn => 'የተከፈለበት ቀን';

  @override
  String get payToday => 'ዛሬ';

  @override
  String paySummary(String amount, String method, String name, String left) {
    return '$amount በ$method ከ$name · $left ይቀራል';
  }

  @override
  String paySummaryPaidOff(String amount, String method, String name) {
    return '$amount በ$method ከ$name · ሙሉ በሙሉ ተከፍሏል';
  }

  @override
  String get payRecord => 'ክፍያውን መዝግብ';

  @override
  String payRecorded(String receipt, String amount) {
    return 'ደረሰኝ $receipt · $amount';
  }

  @override
  String get payTextLink => 'በምትኩ የክፍያ ሊንክ ላክ';

  @override
  String get payTextAgain => 'የክፍያ ሊንኩን እንደገና ላክ';

  @override
  String get payLinkOpen => 'ለዚህ የተከፈተ የክፍያ ሊንክ አለ።';

  @override
  String payLinkTexted(String phone) {
    return 'የክፍያ ሊንክ ወደ $phone ተልኳል';
  }

  @override
  String payNothingDue(String name) {
    return '$name እዚህ የሚከፍሉት ነገር የለም። ዕዳቸው በሌላ ቅርንጫፍ ሊሆን ይችላል።';
  }

  @override
  String get deskSellPlan => 'ዕቅድ ሽጥ';

  @override
  String get deskRenew => 'አድስ';

  @override
  String sellTitle(String name) {
    return 'ዕቅድ ለ$name';
  }

  @override
  String get sellBody => 'አባሉን ያድሱ ወይም ሌላ ዕቅድ ይሽጡላቸው። ክፍያው ቀጥሎ ይመጣል።';

  @override
  String get sellPlan => 'ዕቅድ';

  @override
  String get sellCurrentPlan => 'የአሁኑ ዕቅድ';

  @override
  String get sellNoPlans => 'ይህ ጂም የሚሸጥ ዕቅድ የለውም። በሰራተኞች ፓነል ላይ ይጨምሩ።';

  @override
  String sellLengthDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ቀናት',
      one: '1 ቀን',
    );
    return '$_temp0';
  }

  @override
  String sellLengthWeeks(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ሳምንታት',
      one: '1 ሳምንት',
    );
    return '$_temp0';
  }

  @override
  String sellLengthMonths(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ወራት',
      one: '1 ወር',
    );
    return '$_temp0';
  }

  @override
  String sellLengthYears(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ዓመታት',
      one: '1 ዓመት',
    );
    return '$_temp0';
  }

  @override
  String sellVisits(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ጉብኝቶች',
      one: '1 ጉብኝት',
    );
    return '$_temp0';
  }

  @override
  String get sellStarts => 'የሚጀምርበት';

  @override
  String get sellFirstFreeDay => 'የመጀመሪያው ክፍት ቀን';

  @override
  String get sellStartsHelp => 'ዛሬ፣ ወይም የአሁኑ ዕቅዳቸው ካለቀ በኋላ ባለው ቀን።';

  @override
  String get sellPrice => 'ዋጋ';

  @override
  String get sellPromoCode => 'የፕሮሞ ኮድ';

  @override
  String get sellPromoCodeHint => 'ካላቸው';

  @override
  String get sellDiscount => 'ቅናሽ';

  @override
  String get sellDiscountHint => '500 ወይም 10%';

  @override
  String get sellDiscountHelp => 'በፕሮሞ ኮድ ምትክ፤ ለባለቤቶችና ለአስተዳዳሪዎች ብቻ።';

  @override
  String get sellDiscountReason => 'የቅናሹ ምክንያት';

  @override
  String sellSummary(String plan, String name, String price) {
    return '$plan ለ$name · $price፣ ወይም በቅናሽ ቡድናቸው ወይም በፕሮሞ ኮድ ያነሰ';
  }

  @override
  String sellSummaryDiscount(String plan, String name, String price) {
    return '$plan ለ$name · $price፣ ቅናሽዎ ተቀንሶ';
  }

  @override
  String get sellConfirm => 'ዕቅዱን ሽጥ';

  @override
  String sellDone(
    String plan,
    String name,
    String from,
    String to,
    String price,
  ) {
    return '$plan ለ$name ተሽጧል · $from – $to · $price';
  }

  @override
  String get deskAddMember => 'አባል ጨምር';

  @override
  String get newMemberTitle => 'አዲስ አባል';

  @override
  String newMemberBody(String branch) {
    return 'ዋና ቅርንጫፋቸው $branch ይሆናል። ዕቅድና ክፍያ ቀጥሎ ይመጣሉ።';
  }

  @override
  String get newMemberWho => 'ማን ናቸው';

  @override
  String get newMemberWhoHelp => 'ስማቸውና ስልካቸው ያስፈልጋል፤ በዚህ ስልክ ወደ መተግበሪያው ይገባሉ።';

  @override
  String get newMemberName => 'ሙሉ ስም';

  @override
  String get newMemberPhone => 'ስልክ';

  @override
  String get newMemberPhoneHelp => 'እንደ 0911 234 567';

  @override
  String get newMemberFindThem => 'በምትኩ ፈልጋቸው';

  @override
  String get newMemberFemale => 'ሴት';

  @override
  String get newMemberMale => 'ወንድ';

  @override
  String get newMemberBirthday => 'የትውልድ ቀን';

  @override
  String get newMemberOptional => 'አማራጭ';

  @override
  String get newMemberMessages => 'መልዕክቶች';

  @override
  String get newMemberMessagesHelp => 'የኤስኤምኤስና የመተግበሪያ ማሳወቂያዎቻቸው ቋንቋ።';

  @override
  String get newMemberEmail => 'ኢሜይል';

  @override
  String get newMemberEmergency => 'የአደጋ ጊዜ ተጠሪ';

  @override
  String get newMemberEmergencyHelp => 'አማራጭ፤ ሁለቱንም ይሙሉ ወይም አንዱንም አይሙሉ።';

  @override
  String get newMemberContactName => 'የተጠሪው ስም';

  @override
  String get newMemberContactPhone => 'የተጠሪው ስልክ';

  @override
  String get newMemberAdd => 'አባል ጨምር';

  @override
  String newMemberAdded(String name) {
    return '$name አሁን አባል ናቸው።';
  }

  @override
  String get welcomeBody => 'ቀጥሎ፦ ዴስኩ እንዲያውቃቸው ፎቶአቸው፣ እና ለመግባት ዕቅድ።';

  @override
  String get welcomePhotoHelp => 'ሲገቡ ይታያል።';

  @override
  String get welcomePhotoTaken => 'ፎቶ ተነስቷል';

  @override
  String get welcomePlanHelp => 'ከዚያ ክፍያውን ይቀበሉ።';

  @override
  String get welcomeLater => 'በኋላ';

  @override
  String get deskMembershipAction => 'አባልነት';

  @override
  String deskMembershipTitle(String name) {
    return 'የ$name አባልነት';
  }

  @override
  String get deskMembershipBody =>
      'ዕቅዱን ይቀይሩ፣ በሌሉበት ጊዜ ያቁሙት፣ ማቆሙን ያንሱ፣ ወይም ይሰርዙት።';

  @override
  String get deskNoRunningMembership =>
      'እየሄደ ያለ ወይም የሚመጣ አባልነት የለም። ዕቅድ ይሽጡላቸው።';

  @override
  String get deskStatusActive => 'ንቁ';

  @override
  String get deskStatusFrozen => 'የቆመ';

  @override
  String get deskStatusUpcoming => 'በኋላ ይጀምራል';

  @override
  String deskFreezeDaysUsed(int used, int allowed) {
    return 'የማቆሚያ ቀናት፦ ከ$allowed $used ጥቅም ላይ ውለዋል';
  }

  @override
  String deskFrozenFrom(String from, String to) {
    return 'የቆመ $from – $to';
  }

  @override
  String get deskEndFreeze => 'ማቆሙን አንሳ';

  @override
  String get deskRemoveFreeze => 'ማቆሙን ሰርዝ';

  @override
  String get deskKeepFreeze => 'ይቆይ';

  @override
  String get deskEndFreezeTitle => 'ማቆሙ ዛሬ ይነሳ?';

  @override
  String deskEndFreezeBody(String to) {
    return 'ከዛሬ ጀምሮ መግባት ይችላሉ፣ ዕቅዱም እስከ $to በቀሩት ቀናት ቀድሞ ያልቃል።';
  }

  @override
  String get deskRemoveFreezeTitle => 'ይህ ማቆሚያ ይሰረዝ?';

  @override
  String deskRemoveFreezeBody(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'ዕቅዱ $days ቀናት ቀድሞ ያልቃል።',
      one: 'ዕቅዱ 1 ቀን ቀድሞ ያልቃል።',
    );
    return '$_temp0';
  }

  @override
  String get deskFreezeEnded => 'ማቆሙ ተነስቷል።';

  @override
  String get deskFreezeRemoved => 'ማቆሙ ተሰርዟል።';

  @override
  String deskFreezeTitle(String plan) {
    return '$plan አቁም';
  }

  @override
  String get deskFreezeBody =>
      'በእነዚህ ቀናት መግባት አይችሉም፣ ዕቅዱም በዚያው ቁጥር ቀናት ዘግይቶ ያልቃል።';

  @override
  String deskFreezeSummary(int days, String date) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days ቀናት',
      one: '1 ቀን',
    );
    return '$_temp0 · ዕቅዱ አሁን $date ያልቃል';
  }

  @override
  String deskFreezeDaysLeft(int left) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: 'በዚህ ዕቅድ $left የማቆሚያ ቀናት ቀርተዋል።',
      one: 'በዚህ ዕቅድ 1 የማቆሚያ ቀን ቀርቷል።',
      zero: 'በዚህ ዕቅድ የቀረ የማቆሚያ ቀን የለም።',
    );
    return '$_temp0';
  }

  @override
  String deskFreezeOverAllowanceOwner(int left) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: 'ከቀሩት $left የማቆሚያ ቀናት ይበልጣል፤ እንደ ባለቤት ወይም አስተዳዳሪ አሁንም ማቆም ይችላሉ።',
      one: 'ከቀረው 1 የማቆሚያ ቀን ይበልጣል፤ እንደ ባለቤት ወይም አስተዳዳሪ አሁንም ማቆም ይችላሉ።',
    );
    return '$_temp0';
  }

  @override
  String get deskFreezeReason => 'ለምን';

  @override
  String get deskFrozen => 'አባልነቱ ቆሟል።';

  @override
  String get deskCancelMembership => 'አባልነቱን ሰርዝ';

  @override
  String get deskKeepMembership => 'ይቆይ';

  @override
  String deskCancelTitle(String plan) {
    return '$plan ይሰረዝ?';
  }

  @override
  String get deskCancelBody =>
      'ከእንግዲህ በዚህ አይገቡም። ተመላሽ ገንዘብ ካለ በሰራተኞች ፓነል ይሰጣል።';

  @override
  String get deskCancelReason => 'የተሰረዘበት ምክንያት';

  @override
  String get deskCancelled => 'አባልነቱ ተሰርዟል።';

  @override
  String get deskEndFreezeAction => 'ማቆሙን አንሳ';

  @override
  String get errorGymPaused => 'ይህ ጂም ለጊዜው ቆሟል።';

  @override
  String get gymPausedTag => 'የቆመ';

  @override
  String get gymPausedMember => 'ይህ ጂም ለጊዜው ቆሟል። ጂሙን ይጠይቁ።';

  @override
  String get gymPausedStaff =>
      'ይህ ጂም ቆሟል። እንደገና እንዲከፈት መድረኩን ያነጋግሩ። አሁን የሚደረጉ ስካኖች ተቀምጠው ሲመለስ ይላካሉ።';

  @override
  String get paymentMethodCash => 'ጥሬ ገንዘብ';

  @override
  String get paymentMethodTelebirr => 'ቴሌብር';

  @override
  String get paymentMethodCbeBirr => 'ሲቢኢ ብር';

  @override
  String get paymentMethodBankTransfer => 'የባንክ ዝውውር';

  @override
  String get paymentMethodChapa => 'ቻፓ';

  @override
  String get paymentMethodBroughtIn => 'ከዚህ በፊት የተከፈለ';

  @override
  String get deskPauseDemo => 'ጂሙን አቁም (ሙከራ)';

  @override
  String get memberPageTitle => 'አባል';

  @override
  String get memberStatusEnded => 'ያለቀ';

  @override
  String get memberStatusCancelled => 'የተሰረዘ';

  @override
  String get memberStatusNoPlan => 'ዕቅድ የለም';

  @override
  String get memberMemberships => 'አባልነቶች';

  @override
  String get memberNoMemberships => 'ገና አባልነት የለም።';

  @override
  String get memberPayments => 'ክፍያዎች';

  @override
  String get memberNoPayments => 'ገና ክፍያ የለም።';

  @override
  String get memberRefund => 'ተመላሽ';

  @override
  String get memberVoided => 'የተሰረዘ';

  @override
  String get memberVisits => 'ጉብኝቶች';

  @override
  String get memberNoVisits => 'ገና ጉብኝት የለም።';

  @override
  String get memberLoadMore => 'ተጨማሪ አሳይ';

  @override
  String get memberDetails => 'ዝርዝሮች';

  @override
  String get memberGender => 'ጾታ';

  @override
  String get memberLanguage => 'የመልዕክት ቋንቋ';

  @override
  String get memberOpenPage => 'የአባሉ ገጽ';

  @override
  String get editMember => 'አስተካክል';

  @override
  String editMemberTitle(String name) {
    return '$nameን አስተካክል';
  }

  @override
  String get editMemberBody => 'ዝርዝሮቻቸውን ያስተካክሉ። ባዶ የሆነ መስክ ይሰረዛል።';

  @override
  String get editMemberSave => 'ለውጦቹን አስቀምጥ';

  @override
  String get editMemberSaved => 'ተቀምጧል።';

  @override
  String get editMemberPhoneNote =>
      'በዚህ ቁጥር ወደ መተግበሪያው ይገባሉ፣ ስለዚህ ለእነሱም ይቀየራል።';

  @override
  String get editMemberHomeBranch => 'ዋና ቅርንጫፍ';

  @override
  String get editMemberHomeBranchHelp => 'ብዙውን ጊዜ የሚመጡበት።';

  @override
  String editMemberPhoneTaken(String phone) {
    return '$phone የሌላ አባል ቁጥር ነው። በዴስክ ፍለጋ ያግኟቸው።';
  }

  @override
  String get numbersMonthByMonth => 'በየወሩ';

  @override
  String get insightsTitle => 'በየወሩ';

  @override
  String get insightsTabMoney => 'ገንዘብ';

  @override
  String get insightsTabRenewals => 'እድሳቶች';

  @override
  String get insightsTabBusyHours => 'የተጨናነቁ ሰዓታት';

  @override
  String get insightsTabMembers => 'አባላት';

  @override
  String insightsMonths(int count) {
    return '$count ወራት';
  }

  @override
  String insightsMoneyTotal(int count) {
    return 'ባለፉት $count ወራት የተቀበለ፣ ተመላሽ ተቀንሶ';
  }

  @override
  String get insightsByPlan => 'በዕቅድ';

  @override
  String get insightsByMethod => 'በከፈሉበት መንገድ';

  @override
  String get insightsRenewalRate => 'የእድሳት መጠን';

  @override
  String get insightsRenewedMeans => 'የታደሰ፦ የቀድሞው ካለቀ በ14 ቀናት ውስጥ አዲስ ዕቅድ።';

  @override
  String get insightsRenewed => 'የታደሰ';

  @override
  String get insightsLapsed => 'ያላደሰ';

  @override
  String get insightsWaiting => 'ገና ያልተወሰነ';

  @override
  String insightsCheckIns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count የተፈቀዱ መግቢያዎች',
      one: '1 የተፈቀደ መግቢያ',
    );
    return '$_temp0';
  }

  @override
  String insightsBusiest(String day, String hour) {
    return 'በጣም የተጨናነቀው፦ $day $hour';
  }

  @override
  String get insightsActive => 'በወሩ መጨረሻ ያሉ አባላት';

  @override
  String get insightsNew => 'አዲስ አባላት';

  @override
  String get insightsNewUnder => 'ከእያንዳንዱ አምድ ስር፦ በዚያ ወር የተመዘገቡ አዲስ አባላት።';

  @override
  String get insightsPacks => 'ያለቁ የጉብኝት ጥቅሎች';

  @override
  String get insightsPacksEnded => 'ያለቁ ጥቅሎች';

  @override
  String get insightsVisitsUsed => 'ከተገዙት ጥቅም ላይ የዋሉ ጉብኝቶች';

  @override
  String get insightsPacksLeft => 'ጉብኝት ቀርቶ ያለቁ';

  @override
  String get insightsNone => 'በእነዚህ ወራት ገና ምንም የለም።';

  @override
  String get insightsCsvInPanel =>
      'እነዚህን አሃዞች ለማውረድ በሰራተኞች ፓነል ሪፖርቶች › ግንዛቤዎች ይክፈቱ።';

  @override
  String get errorGymClosed => 'ይህ ጂም ከመተግበሪያው ወጥቷል።';

  @override
  String get deviceStaffApp => 'የሰራተኞች መተግበሪያ';

  @override
  String get gymClosedMember =>
      'ይህ ጂም ከመተግበሪያው ወጥቷል። በዚያ ያለዎት ታሪክ በጂሙ ዘንድ ይቀመጣል።';

  @override
  String get gymClosedTag => 'የተዘጋ';

  @override
  String get myData => 'መረጃዬን አውርድ';

  @override
  String get myDataHint =>
      'ይህ ጂም ስለእርስዎ የያዘው ሁሉ፣ ለማስቀመጥ ወይም ለማጋራት እንደ ZIP ፋይል።';

  @override
  String get myDataReady => 'መረጃዎ ለማስቀመጥ ወይም ለማጋራት ዝግጁ ነው።';

  @override
  String get gymClosedStaff =>
      'ይህ ጂም ከመድረኩ ወጥቷል። ባለቤቶቹ መረጃውን ከሰራተኞች ፓነል ማውረድ ይችላሉ። አሁን የሚደረጉ ስካኖች አይቀመጡም።';

  @override
  String get numbersInsideNow => 'አሁን ውስጥ ያሉ';

  @override
  String numbersInsideNowHint(int minutes) {
    return 'ባለፉት $minutes ደቂቃዎች የገቡ';
  }

  @override
  String get deskTopicTurnedAway => 'በበሩ የተመለሱ አባላት';

  @override
  String get memberData => 'የአባሉ መረጃ';

  @override
  String get memberDataPreparing => 'የአባሉን መረጃ በማምጣት ላይ…';

  @override
  String memberDataReady(String name) {
    return 'የ$name መረጃ ለመስጠት ዝግጁ ነው።';
  }

  @override
  String get cashMenu => 'ጥሬ ገንዘብ';

  @override
  String get cashTitle => 'ጥሬ ገንዘብ';

  @override
  String get cashCloseTitle => 'ጥሬ ገንዘቤን ዝጋ';

  @override
  String get cashCloseBody =>
      'ከመጨረሻው ቆጠራዎ ጀምሮ በእያንዳንዱ ቅርንጫፍ የተቀበሉትን ጥሬ ገንዘብ ይቁጠሩ። ቴሌብር፣ ሲቢኢ ብር እና የባንክ ዝውውሮች አይቆጠሩም።';

  @override
  String get cashCounted => 'የተቆጠረ';

  @override
  String get cashMatches => 'ይዛመዳል';

  @override
  String cashShort(String amount) {
    return '$amount ጎድሏል';
  }

  @override
  String cashOver(String amount) {
    return '$amount በልጧል';
  }

  @override
  String get cashNote => 'ማስታወሻ';

  @override
  String get cashNoteNeeded => 'ለምን እንደተለየ (ያስፈልጋል)';

  @override
  String get cashClose => 'ጥሬ ገንዘቤን ዝጋ';

  @override
  String cashClosed(String counted, String difference) {
    return 'ተዘግቷል፦ $counted ተቆጥሯል · $difference';
  }

  @override
  String get cashCountsTitle => 'ቆጠራዎች';

  @override
  String get cashAll => 'ሁሉም';

  @override
  String get cashToCheck => 'የሚመረመሩ';

  @override
  String get cashNoCounts => 'ገና ቆጠራ የለም።';

  @override
  String cashCountedOf(String counted, String expected) {
    return 'ከ$expected $counted ተቆጥሯል';
  }

  @override
  String get cashChecked => 'ተመርምሯል';

  @override
  String cashCheckTitle(String name) {
    return 'የ$name ቆጠራ ይመርመር?';
  }

  @override
  String get cashCheckNote => 'ማስታወሻ (አማራጭ)';

  @override
  String get cashCheck => 'እንደተመረመረ ምልክት አድርግ';

  @override
  String get trainingTitle => 'የግል ስልጠና';

  @override
  String get trainingNoneBody => 'ከጂሙ አሰልጣኝ ጋር አንድ ለአንድ ይሰልጥኑ።';

  @override
  String get trainingBuy => 'የግል ስልጠና ይግዙ';

  @override
  String get trainingShopSubtitle =>
      'በመረጡት ቅርንጫፍ ከመረጡት አሰልጣኝ ጋር የሚያደርጓቸው ክፍለ ጊዜዎች።';

  @override
  String trainingWith(String trainer) {
    return 'ከ$trainer ጋር';
  }

  @override
  String trainingLeftToBook(int left, int count) {
    return 'ከ$count ክፍለ ጊዜ $left ለመያዝ ቀርተዋል';
  }

  @override
  String trainingUsedBooked(int used, int booked) {
    return '$used ተጠቅመዋል · $booked ተይዘዋል';
  }

  @override
  String get trainingStatusUpcoming => 'የሚጀምር';

  @override
  String get trainingStatusActive => 'ንቁ';

  @override
  String get trainingStatusUsedUp => 'ያለቀ';

  @override
  String get trainingStatusExpired => 'ያበቃ';

  @override
  String trainingOwes(String amount) {
    return '$amount ቀሪ ዕዳ';
  }

  @override
  String get trainingAsk => 'ክፍለ ጊዜ ይጠይቁ';

  @override
  String trainingAskTitle(String trainer) {
    return '$trainerን ክፍለ ጊዜ ይጠይቁ';
  }

  @override
  String get trainingAskLength => 'ርዝመት';

  @override
  String trainingMinutes(int minutes) {
    return '$minutes ደቂቃ';
  }

  @override
  String get trainingAskDay => 'ቀን';

  @override
  String get trainingAskTime => 'ሰዓት';

  @override
  String trainingNoFreeTime(String trainer) {
    return '$trainer በዚያ ቀን ነፃ ሰዓት የለውም። ሌላ ቀን ይሞክሩ።';
  }

  @override
  String get trainingPickTime => 'ሰዓት ይምረጡ';

  @override
  String trainingAskSend(String day, String time) {
    return '$day፣ $time ይጠይቁ';
  }

  @override
  String trainingAsked(String trainer) {
    return 'ተጠይቋል። $trainer ያረጋግጣል ወይም ውድቅ ያደርጋል።';
  }

  @override
  String get trainingSessionsTitle => 'ክፍለ ጊዜዎች';

  @override
  String get trainingNoSessions => 'እስካሁን ክፍለ ጊዜ የለም።';

  @override
  String get sessionRequested => 'አሰልጣኙን በመጠበቅ ላይ';

  @override
  String get sessionBooked => 'ተይዟል';

  @override
  String get sessionDone => 'ተጠናቋል';

  @override
  String get sessionNoShow => 'አልመጣም';

  @override
  String get sessionDeclined => 'ተቀባይነት አላገኘም';

  @override
  String sessionWhen(String day, String time, int minutes) {
    return '$day · $time · $minutes ደቂቃ';
  }

  @override
  String get sessionCancelTitle => 'ይህን ክፍለ ጊዜ ይሰርዙ?';

  @override
  String get sessionCancelConfirm => 'ክፍለ ጊዜውን ሰርዝ';

  @override
  String get sessionKeep => 'ተው';

  @override
  String get sessionCancelled => 'ክፍለ ጊዜው ተሰርዟል።';

  @override
  String trainingPackageSummary(int sessions, int days) {
    return '$sessions ክፍለ ጊዜ · በ$days ቀን ውስጥ';
  }

  @override
  String trainingPerSession(String price) {
    return 'በክፍለ ጊዜ $price';
  }

  @override
  String get trainingPickBranch => 'ቅርንጫፍ';

  @override
  String get trainingPickTrainer => 'አሰልጣኝ';

  @override
  String get trainingNoTrainers => 'በዚህ ቅርንጫፍ እስካሁን አሰልጣኝ የለም።';

  @override
  String get trainingBuyAtDesk =>
      'ይህ ጂም እስካሁን በመተግበሪያው ክፍያ አይቀበልም። ስልጠናውን በእንግዳ መቀበያው ይግዙ።';

  @override
  String get trainingStartsWhenPaid => 'ስልጠናዎ የሚጀምረው በከፈሉበት ቀን ነው።';

  @override
  String get topicTraining => 'የግል ስልጠና';

  @override
  String get topicTrainingHint =>
      'የተያዙ፣ ውድቅ የተደረጉ ወይም የተሰረዙ ክፍለ ጊዜዎች፣ ማስታወሻዎች እና የተሳኩ ግቦች';

  @override
  String get classesTitle => 'የቡድን ስልጠናዎች';

  @override
  String get classesTimetableHint => 'በሚቀጥሉት ሁለት ሳምንታት ባለ ስልጠና ቦታ ይያዙ።';

  @override
  String get classesNone => 'በሚቀጥሉት ሁለት ሳምንታት የቡድን ስልጠና የለም።';

  @override
  String classPlacesLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ቦታ ቀርቷል',
    );
    return '$_temp0';
  }

  @override
  String get classFull => 'ሞልቷል';

  @override
  String classWaitingCount(int count) {
    return '$count በተጠባባቂ';
  }

  @override
  String get classBook => 'ቦታ ያዝ';

  @override
  String get classJoinWaitlist => 'ተጠባባቂ ዝርዝሩን ተቀላቀል';

  @override
  String classUsesPass(String pass) {
    return 'የ$pass ካርድዎን ይጠቀማል';
  }

  @override
  String get classYouAreBooked => 'ቦታዎ ተይዟል';

  @override
  String get classYouAreWaiting => 'በተጠባባቂ ዝርዝሩ ላይ ነዎት';

  @override
  String get classYouCame => 'መጥተዋል';

  @override
  String get classGiveUp => 'ቦታውን ልቀቅ';

  @override
  String get classLeaveWaitlist => 'ከተጠባባቂ ዝርዝሩ ውጣ';

  @override
  String get classGiveUpTitle => 'ቦታውን ይለቃሉ?';

  @override
  String get classLeaveTitle => 'ከተጠባባቂ ዝርዝሩ ይወጣሉ?';

  @override
  String get classBooked => 'ቦታዎ ተይዟል።';

  @override
  String get classWaiting => 'በተጠባባቂ ዝርዝሩ ላይ ነዎት። ቦታ ከተለቀቀ እናሳውቅዎታለን።';

  @override
  String get classGivenUp => 'ቦታውን ለቀዋል።';

  @override
  String get classLeftWaitlist => 'ከተጠባባቂ ዝርዝሩ ወጥተዋል።';

  @override
  String visitsHeld(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ለተያዙ ስልጠናዎች ተይዟል',
    );
    return '$_temp0';
  }

  @override
  String get topicClasses => 'የቡድን ስልጠናዎች';

  @override
  String get topicClassesHint =>
      'ከተጠባባቂ ዝርዝር የተገኘ ቦታ፣ የተዛወሩ ወይም የተሰረዙ ስልጠናዎች፣ ማስታወሻዎች እና ካርዶች';

  @override
  String get classPassesTitle => 'የቡድን ስልጠና ካርዶች';

  @override
  String get classPassBuy => 'የቡድን ስልጠና ካርድ ይግዙ';

  @override
  String get classPassNoneBody => 'እቅድዎ የማያካትታቸውን ስልጠናዎች ይያዙ።';

  @override
  String get classPassShopSubtitle =>
      'በመረጡት ቅርንጫፍ በተወሰኑ ቀናት ውስጥ የሚይዟቸው ስልጠናዎች።';

  @override
  String classPassSummary(int classes, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      classes,
      locale: localeName,
      other: '$classes ስልጠና',
    );
    return '$_temp0 · በ$days ቀን ውስጥ';
  }

  @override
  String classPassPerClass(String price) {
    return 'በስልጠና $price';
  }

  @override
  String classPassOnly(String classes) {
    return '$classes ብቻ';
  }

  @override
  String get classPassEveryClass => 'ሁሉም ስልጠናዎች';

  @override
  String get classPassBuyAtDesk =>
      'ይህ ጂም እስካሁን በመተግበሪያው ክፍያ አይቀበልም። ካርዱን በእንግዳ መቀበያው ይግዙ።';

  @override
  String get classPassStartsWhenPaid => 'ካርድዎ የሚጀምረው በከፈሉበት ቀን ነው።';

  @override
  String classPassLeftToBook(int left, int count) {
    return 'ከ$count ስልጠና $left ለመያዝ ቀርተዋል';
  }

  @override
  String classPassBooked(int count) {
    return '$count ተይዟል';
  }

  @override
  String get promoYourCodes => 'የእርስዎ ኮዶች';

  @override
  String promoOff(String discount) {
    return '$discount ቅናሽ';
  }

  @override
  String promoUntil(String date) {
    return 'እስከ $date';
  }

  @override
  String get progressTitle => 'እድገት';

  @override
  String get progressCardEmpty => 'ክብደትዎን፣ ወገብዎንና ሌሎችንም ይከታተሉ፤ ግቦችም ያስቀምጡ።';

  @override
  String get progressRecord => 'ልኬቶችን መዝግብ';

  @override
  String get progressDay => 'ቀን';

  @override
  String get progressNote => 'ማስታወሻ (አማራጭ)';

  @override
  String get progressSave => 'አስቀምጥ';

  @override
  String get progressSaved => 'ልኬቶቹ ተመዝግበዋል።';

  @override
  String get progressMore => 'ሌሎች ልኬቶች';

  @override
  String get progressGoals => 'ግቦች';

  @override
  String get progressSetGoal => 'ግብ አስቀምጥ';

  @override
  String get progressStopGoal => 'ግቡን አቁም';

  @override
  String get progressStopGoalTitle => 'ይህን ግብ መከታተል ያቆማሉ?';

  @override
  String get progressGoalStopped => 'ግቡ ቆሟል።';

  @override
  String get progressGoalSet => 'ግቡ ተቀምጧል።';

  @override
  String progressGoalBy(String date) {
    return 'እስከ $date';
  }

  @override
  String progressGoalSetBy(String name) {
    return 'በ$name የተቀመጠ';
  }

  @override
  String get progressGoalActive => 'በሂደት ላይ';

  @override
  String get progressGoalReached => 'ግቡ ተሳክቷል';

  @override
  String get progressGoalMissed => 'አልተሳካም';

  @override
  String get progressGoalStatusStopped => 'ቆሟል';

  @override
  String get progressGoalMeasure => 'ልኬት';

  @override
  String get progressGoalTarget => 'ዒላማ';

  @override
  String get progressGoalByOptional => 'እስከ ቀን (አማራጭ)';

  @override
  String get progressGoalNoDay => 'ቀን የለም';

  @override
  String get progressGoalNeedsMeasurement => 'መጀመሪያ ልኬት ይመዝግቡ፤ ግቡ ከእሱ ይጀምራል።';

  @override
  String get progressMeasurements => 'ልኬቶች';

  @override
  String get progressNoMeasurements => 'እስካሁን ምንም ልኬት የለም።';

  @override
  String progressRecordedBy(String name) {
    return 'በ$name የተመዘገበ';
  }

  @override
  String get progressDelete => 'አጥፋ';

  @override
  String get progressDeleteTitle => 'ይህን ልኬት ያጠፋሉ?';

  @override
  String get progressDeleted => 'ልኬቱ ጠፍቷል።';

  @override
  String get deskRaiseInvoice => 'የክፍያ መጠየቂያ ላክ';

  @override
  String deskInvoiceFor(String name) {
    return 'የክፍያ መጠየቂያ ለ$name';
  }

  @override
  String get deskInvoiceBody =>
      'ከዕቅዶች ውጪ ላለ ነገር፦ ቁም ሳጥን፣ ፎጣ፣ የጠፋ ቁልፍ። ለአባሉ ይነገራል፤ እዚህ ወይም በመተግበሪያው ይከፍላሉ።';

  @override
  String get deskInvoicePriceList => 'ከዋጋ ዝርዝሩ';

  @override
  String get deskInvoiceSomethingElse => 'ሌላ ነገር';

  @override
  String get deskInvoiceLineFor => 'ለምን እንደሆነ';

  @override
  String get deskInvoiceLinePrice => 'የአንዱ ዋጋ';

  @override
  String get deskInvoiceMore => 'አንድ ጨምር';

  @override
  String get deskInvoiceFewer => 'አንድ ቀንስ';

  @override
  String get deskInvoiceRemoveLine => 'አስወግድ';

  @override
  String get deskInvoiceNoDueDate => 'የመክፈያ ቀን የለም';

  @override
  String get deskInvoiceNoteHelp => 'ከክፍያ መጠየቂያው ጋር ለአባሉ ይታያል';

  @override
  String deskInvoiceRaised(String number, String total) {
    return 'የ$total የክፍያ መጠየቂያ $number ተልኳል።';
  }

  @override
  String get deskInvoiceLineMissing => 'እያንዳንዱ መስመር ለምን እንደሆነና ዋጋውን ይጻፉ።';

  @override
  String get deskInvoiceNone => 'እስካሁን የክፍያ መጠየቂያ የለም።';

  @override
  String get deskInvoicesNoneHere => 'እዚህ የክፍያ መጠየቂያ የለም።';

  @override
  String get deskCancelInvoice => 'የክፍያ መጠየቂያውን ሰርዝ';

  @override
  String deskCancelInvoiceTitle(String number) {
    return 'የክፍያ መጠየቂያ $number ይሰረዝ?';
  }

  @override
  String get deskCancelInvoiceBody =>
      'ከዚያ በኋላ ምንም አይጠየቅበትም፤ አባሉም የሚከፈል ሆኖ አያዩትም።';

  @override
  String get deskInvoiceCancelled => 'የክፍያ መጠየቂያው ተሰርዟል።';

  @override
  String numbersOverdueInvoices(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'የመክፈያ ጊዜያቸው ያለፈ $count የክፍያ መጠየቂያዎች',
      one: 'የመክፈያ ጊዜው ያለፈ 1 የክፍያ መጠየቂያ',
    );
    return '$_temp0';
  }

  @override
  String get numbersSeeInvoices => 'የክፍያ መጠየቂያዎችን እይ';

  @override
  String receiptShopSale(String number) {
    return 'የሱቅ ሽያጭ $number';
  }

  @override
  String deskClassPlaces(int booked, int capacity) {
    return 'ከ$capacity ቦታ $booked ተይዟል';
  }

  @override
  String deskClassCameCount(int came, int booked) {
    return 'ከ$booked $came መጥተዋል';
  }

  @override
  String get deskClassNoTrainer => 'አሰልጣኝ ገና አልተመደበም';

  @override
  String get deskClassesNoneThisDay => 'በዚህ ቀን በዚህ ቅርንጫፍ የቡድን ስልጠና የለም።';

  @override
  String get deskClassTitle => 'የቡድን ስልጠና';

  @override
  String get deskClassMembers => 'ቦታ የያዙ አባላት';

  @override
  String get deskClassNobody => 'እስካሁን ቦታ የያዘ የለም።';

  @override
  String get deskClassWaitingList => 'ተጠባባቂ ዝርዝር';

  @override
  String get deskClassInTheApp => 'በመተግበሪያው የተያዘ';

  @override
  String get deskClassMarkHint => 'የመጡትን ምልክት ማድረግ የሚቻለው ስልጠናው ከጀመረ በኋላ ነው።';

  @override
  String get deskClassCame => 'መጥቷል';

  @override
  String get deskClassNoShow => 'አልመጣም';

  @override
  String get deskClassNotMarked => 'ምልክት አልተደረገም';

  @override
  String get deskClassMarkRest => 'የቀሩትን «አልመጣም» በል';

  @override
  String get deskClassBookMember => 'ለአባል ቦታ ያዝ';

  @override
  String deskClassBookTitle(String name) {
    return 'ለአባል ቦታ ያዝ፦ $name';
  }

  @override
  String get deskClassBookBody => 'ዕቅዳቸው ወይም ካርዳቸው ይህን ስልጠና ማካተት አለበት።';

  @override
  String get deskClassBookFull => 'ሞልቷል። ወደ ተጠባባቂ ዝርዝር ይገባሉ፤ ቦታ ከተለቀቀ ያገኛሉ።';

  @override
  String get deskClassBook => 'ያዝ';

  @override
  String get deskClassAlreadyIn => 'በዚህ ስልጠና አስቀድሞ አለ';

  @override
  String deskClassMemberBooked(String name) {
    return 'ለ$name ቦታ ተይዟል።';
  }

  @override
  String deskClassMemberWaiting(String name) {
    return '$name ወደ ተጠባባቂ ዝርዝሩ ገብተዋል።';
  }

  @override
  String get deskClassGiveUp => 'ቦታውን ልቀቅ';

  @override
  String deskClassGiveUpTitle(String name) {
    return 'የ$name ቦታ ይለቀቅ?';
  }

  @override
  String get deskClassGiveUpBody =>
      'ቦታው ለሌላ አባል ይከፈታል። በተጠባባቂ ዝርዝሩ ላይ ቀዳሚ የሆነው ያገኘዋል።';

  @override
  String get deskClassTakeOffList => 'ከዝርዝሩ አውጣ';

  @override
  String deskClassTakeOffTitle(String name) {
    return '$name ከተጠባባቂ ዝርዝሩ ይውጡ?';
  }

  @override
  String get deskClassTakeOffBody => 'ቦታ ቢለቀቅም ከእንግዲህ አያገኙም።';

  @override
  String deskClassGivenUp(String name) {
    return 'የ$name ቦታ ተለቋል።';
  }

  @override
  String deskClassPassedOn(String name, String next) {
    return 'የ$name ቦታ ለ$next ተሰጥቷል።';
  }

  @override
  String deskClassTakenOff(String name) {
    return '$name ከተጠባባቂ ዝርዝሩ ወጥተዋል።';
  }

  @override
  String get deskCancelClass => 'ስልጠናውን ሰርዝ';

  @override
  String get deskCancelClassTitle => 'ይህ ስልጠና ይሰረዝ?';

  @override
  String get deskCancelClassBody =>
      'ቦታ ለያዙና ለሚጠባበቁ ሁሉ ይነገራቸዋል። የተሰረዘ ስልጠና መመለስ አይቻልም።';

  @override
  String get deskClassCancelled => 'ስልጠናው ተሰርዟል።';

  @override
  String deskClassCancelledBecause(String reason) {
    return 'ተሰርዟል፦ $reason';
  }

  @override
  String get deskOpenClass => 'ስልጠናውን ክፈት';

  @override
  String get deskTopicClasses => 'አሰልጣኝ ያጡ የቡድን ስልጠናዎች';

  @override
  String get deskSellClassPass => 'ካርድ ሽጥ';

  @override
  String deskSellClassPassTitle(String name) {
    return 'የቡድን ስልጠና ካርድ ለ$name';
  }

  @override
  String get deskSellClassPassBody =>
      'ዕቅዳቸው የማያካትታቸው የቡድን ስልጠናዎች። ክፍያው ቀጥሎ ይመጣል።';

  @override
  String get deskNoClassPasses =>
      'በዚህ ቅርንጫፍ የሚሸጥ የቡድን ስልጠና ካርድ የለም። በሰራተኞች ፓነል ላይ ይጨምሩ።';

  @override
  String get deskClassPass => 'የቡድን ስልጠና ካርድ';

  @override
  String get deskClassPassCovers => 'የሚሸፍናቸው';

  @override
  String get deskClassPassLeft => 'ለመያዝ የቀሩ ስልጠናዎች';

  @override
  String get deskClassPassUse => 'የተጠቀሙበትና የተያዘ';

  @override
  String get deskClassPassRuns => 'የሚሰራበት ጊዜ';

  @override
  String get deskCancelClassPass => 'ካርዱን ሰርዝ';

  @override
  String get deskCancelClassPassBody =>
      'ከእንግዲህ ስልጠና አይያዝበትም፤ ዕዳም አይኖረውም። አስቀድሞ የተያዙ ቦታዎች ይቆያሉ። ተመላሽ ገንዘብ ካለ በሰራተኞች ፓነል ይሰጣል።';

  @override
  String get deskClassPassCancelled => 'ካርዱ ተሰርዟል።';

  @override
  String get deskMembersTraining => 'የአባላት ስልጠና';

  @override
  String get deskMembersTrainingNone =>
      'አሁን የሚሰራ ስልጠና ያለው አባል የለም። ከአባል ገጽ ስልጠና ይሽጡ።';

  @override
  String get deskSessionsAsked => 'በመተግበሪያው የተጠየቁ';

  @override
  String get deskSessionsToMark => 'ባለፉት ሁለት ሳምንታት ምልክት ያልተደረገባቸው';

  @override
  String get deskSessionsNoneThisDay => 'በዚህ ቀን ክፍለ ጊዜ የለም።';

  @override
  String get deskSessionMarkDone => 'ተጠናቋል በል';

  @override
  String get deskSessionMarkNoShow => 'አልመጣም በል';

  @override
  String deskSessionDoneTitle(String name) {
    return 'የ$name ክፍለ ጊዜ ተጠናቋል?';
  }

  @override
  String deskSessionNoShowTitle(String name) {
    return '$name «አልመጣም» ይባል?';
  }

  @override
  String get deskSessionMarkBody =>
      'ከክፍለ ጊዜዎቻቸው አንዱን ይጠቀማል፤ ከዚያ በኋላ ሊቀየር አይችልም።';

  @override
  String get deskSessionMarkedDone => 'ተጠናቋል ተብሏል።';

  @override
  String get deskSessionMarkedNoShow => 'አልመጣም ተብሏል።';

  @override
  String get deskSessionConfirm => 'አረጋግጥ';

  @override
  String get deskSessionConfirmed => 'ክፍለ ጊዜው ተረጋግጧል። ለአባሉ ተነግሯል።';

  @override
  String get deskSessionDecline => 'ውድቅ አድርግ';

  @override
  String deskSessionDeclineTitle(String name) {
    return 'የ$name ክፍለ ጊዜ ውድቅ ይደረግ?';
  }

  @override
  String deskSessionDeclineBody(String trainer) {
    return '$trainer ክፍለ ጊዜውን መውሰድ እንደማይችል ለአባሉ ይነገራል፤ አባሉም ሌላ ሰዓት ይጠይቃል።';
  }

  @override
  String get deskSessionWasDeclined => 'ክፍለ ጊዜው ውድቅ ተደርጓል። ለአባሉ ተነግሯል።';

  @override
  String get deskSessionCancelBody => 'ክፍለ ጊዜው ወደ ስልጠናው ይመለሳል፤ ለአባሉም ይነገራል።';

  @override
  String deskWithTrainer(String trainer) {
    return 'ከ$trainer ጋር';
  }

  @override
  String get deskSessionsLeft => 'ለመያዝ የቀሩ ክፍለ ጊዜዎች';

  @override
  String get deskBookSession => 'ክፍለ ጊዜ ያዝ';

  @override
  String deskBookSessionTitle(String name, String trainer) {
    return 'ክፍለ ጊዜ ለ$name ከ$trainer ጋር';
  }

  @override
  String get deskBookOtherDay => 'ሌላ ቀን';

  @override
  String get deskSessionNote => 'ለአሰልጣኙ ማስታወሻ፤ ለምሳሌ ምን ላይ እንደሚሰራ';

  @override
  String deskBookSessionAt(String day, String time) {
    return '$day፣ $time ያዝ';
  }

  @override
  String deskSessionBookedFor(String day, String time) {
    return 'ክፍለ ጊዜ ለ$day፣ $time ተይዟል። ለአባሉ ተነግሯል።';
  }

  @override
  String get deskSellTraining => 'ስልጠና ሽጥ';

  @override
  String deskSellTrainingTitle(String name) {
    return 'የግል ስልጠና ለ$name';
  }

  @override
  String get deskSellTrainingBody =>
      'ከዚህ ቅርንጫፍ አሰልጣኝ ጋር የሚደረጉ ክፍለ ጊዜዎች። ክፍያው ቀጥሎ ነው።';

  @override
  String get deskNoTrainingPackages =>
      'በዚህ ቅርንጫፍ የሚሸጥ ስልጠና የለም። በሰራተኞች ፓነል ላይ ጥቅል ይጨምሩ።';

  @override
  String get deskTrainingPackage => 'ጥቅል';

  @override
  String get deskPickTrainer => 'አሰልጣኝ ይምረጡ';

  @override
  String get deskTrainersKnownHere =>
      'በዚህ ቅርንጫፍ ስልጠና ያላቸው አሰልጣኞች። ሌሎቹን ባለቤት ወይም ስራ አስኪያጅ ያያል።';

  @override
  String get deskCancelTraining => 'ስልጠናውን ሰርዝ';

  @override
  String get deskCancelTrainingBody =>
      'ከዚህ በኋላ ምንም ዕዳ አይኖርበትም፤ አዲስ ክፍለ ጊዜም አይያዝም። አስቀድሞ የተያዙ ክፍለ ጊዜዎች ይቆያሉ። ተመላሽ ገንዘብ ካለ በሰራተኞች ፓነል ይሰጣል።';

  @override
  String get deskTrainingCancelled => 'ስልጠናው ተሰርዟል።';

  @override
  String get deskOpenTraining => 'ስልጠናውን ክፈት';

  @override
  String get deskTopicOffers => 'የተሰጡ የታቀዱ የቅናሽ ዘመቻዎች';

  @override
  String get deskTrainerHours => 'የአሰልጣኞች የስራ ሰዓት';

  @override
  String get deskMyHours => 'የእኔ የስራ ሰዓት';

  @override
  String get deskMyHoursNone => 'በዚህ ቅርንጫፍ ስልጠና ሲኖርዎት የስራ ሰዓትዎ እዚህ ይታያል።';

  @override
  String get deskHoursWeek => 'በየሳምንቱ';

  @override
  String get deskHoursAlways => 'ቅርንጫፉ ክፍት በሆነበት ጊዜ ሁሉ';

  @override
  String get deskHoursOff => 'እረፍት';

  @override
  String get deskSetHours => 'የስራ ሰዓት ወስን';

  @override
  String deskSetHoursTitle(String name) {
    return 'የ$name የስራ ሰዓት';
  }

  @override
  String get deskSetHoursBody =>
      'ክፍለ ጊዜዎች የሚያዙት በእነዚህ ሰዓታት ብቻ ነው። ቅርንጫፉ ክፍት በሆነበት በማንኛውም ጊዜ እንዲያዙ ሁሉንም ቀን ባዶ ይተዉት።';

  @override
  String get deskHoursAdd => 'የስራ ሰዓት አክል';

  @override
  String get deskHoursRemove => 'ይህን የስራ ሰዓት አስወግድ';

  @override
  String get deskHoursFrom => 'ከ';

  @override
  String get deskHoursTo => 'እስከ';

  @override
  String get deskHoursSave => 'የስራ ሰዓቱን አስቀምጥ';

  @override
  String deskHoursSaved(String name) {
    return 'የ$name የስራ ሰዓት ተቀምጧል።';
  }

  @override
  String get deskTimeOffAhead => 'የሚመጣ እረፍት';

  @override
  String get deskTimeOffNone => 'የሚመጣ እረፍት የለም።';

  @override
  String get deskTimeOffAdd => 'እረፍት አክል';

  @override
  String deskTimeOffTitle(String name) {
    return 'እረፍት ለ$name';
  }

  @override
  String get deskTimeOffBody =>
      'በእነዚህ ቀናት የተያዙ ወይም የተጠየቁ ክፍለ ጊዜዎች ይሰረዛሉ፤ ለአባላቱም ይነገራል። የቡድን ስልጠናዎች ያለ አሰልጣኝ ይቀራሉ።';

  @override
  String get deskTimeOffFirstDay => 'የመጀመሪያ ቀን';

  @override
  String get deskTimeOffLastDay => 'የመጨረሻ ቀን';

  @override
  String get deskTimeOffReason => 'ምክንያት፤ ለምሳሌ ህመም (ከፈለጉ)';

  @override
  String deskTimeOffSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'በእነዚያ ቀናት $count ክፍለ ጊዜ ይሰረዛል።',
      one: 'በእነዚያ ቀናት 1 ክፍለ ጊዜ ይሰረዛል።',
      zero: 'በእነዚያ ቀናት የተያዘ ክፍለ ጊዜ የለም።',
    );
    return '$_temp0';
  }

  @override
  String deskTimeOffAdded(String name) {
    return 'ለ$name እረፍት ተጨምሯል።';
  }

  @override
  String deskTimeOffAddedCancelled(int count, String name) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ለ$name እረፍት ተጨምሯል። $count ክፍለ ጊዜ ተሰርዟል።',
      one: 'ለ$name እረፍት ተጨምሯል። 1 ክፍለ ጊዜ ተሰርዟል።',
    );
    return '$_temp0';
  }

  @override
  String get deskTimeOffRemove => 'እረፍቱን አስወግድ';

  @override
  String get deskTimeOffRemoveBody =>
      'ቀናቱ እንደገና የስራ ቀናት ይሆናሉ። ለእነሱ የተሰረዙ ክፍለ ጊዜዎች እንደተሰረዙ ይቆያሉ።';

  @override
  String get deskTimeOffRemoved => 'እረፍቱ ተወግዷል።';

  @override
  String get leadsTitle => 'ተጠባባቂ ደንበኞች';

  @override
  String get leadAdd => 'ተጠባባቂ ደንበኛ አክል';

  @override
  String get leadAddBody =>
      'አባል ስለመሆን የጠየቀ ሰው። በስልክ ቁጥሩ የተመዘገበ ተጠባባቂ ደንበኛ ካለ፣ ይህ በእሱ ላይ ይጨመራል።';

  @override
  String get leadAdded => 'ተጠባባቂ ደንበኛው ተጨምሯል።';

  @override
  String leadAskedAgain(String name) {
    return '$name በዚህ ስልክ ቁጥር አስቀድሞ ተመዝግቧል። ይህ በታሪኩ ላይ ተጨምሯል።';
  }

  @override
  String leadAskedElsewhere(String name) {
    return '$name በሌላ ቅርንጫፍ አስቀድሞ ተመዝግቧል። ይህ በዚያ ባለው ታሪኩ ላይ ተጨምሯል።';
  }

  @override
  String get leadsDue => 'ዛሬ';

  @override
  String get leadsOpen => 'ክፍት';

  @override
  String get leadsNone => 'እዚህ ተጠባባቂ ደንበኛ የለም።';

  @override
  String get leadsNoneDue => 'ዛሬ ክትትል የሚፈልግ ተጠባባቂ ደንበኛ የለም።';

  @override
  String get leadStatusNew => 'አዲስ';

  @override
  String get leadStatusContacted => 'ተገናኝተናል';

  @override
  String get leadStatusTrial => 'በሙከራ ላይ';

  @override
  String get leadStatusJoined => 'አባል ሆኗል';

  @override
  String get leadStatusLost => 'ተትቷል';

  @override
  String get leadSource => 'ከየት እንደመጣ';

  @override
  String get leadSourceDesk => 'በመስተንግዶ';

  @override
  String get leadSourcePhoneCall => 'የስልክ ጥሪ';

  @override
  String get leadSourceSocialMedia => 'ማህበራዊ ሚዲያ';

  @override
  String get leadSourceReferral => 'በሌላ ሰው የተጠቆመ';

  @override
  String get leadSourceOther => 'ሌላ';

  @override
  String get leadSourceOnlineForm => 'የኦንላይን ምዝገባ';

  @override
  String get leadKindCall => 'ጥሪ';

  @override
  String get leadKindVisit => 'ጉብኝት';

  @override
  String get leadKindNote => 'ማስታወሻ';

  @override
  String get leadKindSms => 'የጽሑፍ መልዕክት';

  @override
  String get leadKindSignedUp => 'በኦንላይን ተመዝግቧል';

  @override
  String get leadKindTrial => 'ሙከራ ተጀምሯል';

  @override
  String get leadKindReopened => 'እንደገና ተከፍቷል';

  @override
  String get leadBranchUnsure => 'ገና አልታወቀም';

  @override
  String get leadInterest => 'የሚፈልገው';

  @override
  String get leadInterestHint => 'ወርሃዊ ዕቅድ፣ ጠዋት፤ ስለ ቡድን ስልጠናዎች ጠይቋል።';

  @override
  String get leadFollowUp => 'ክትትል';

  @override
  String get leadFollowUpOn => 'የክትትል ቀን';

  @override
  String leadFollowUpDay(String day) {
    return 'የክትትል ቀን፦ $day';
  }

  @override
  String get leadNoDay => 'ቀን አልተወሰነም';

  @override
  String get leadAssignedTo => 'የሚከታተለው';

  @override
  String leadAssignedToName(String name) {
    return 'የሚከታተለው፦ $name';
  }

  @override
  String get leadNobody => 'ማንም';

  @override
  String get leadAddedOn => 'የተመዘገበው';

  @override
  String leadDayBy(String day, String name) {
    return '$day በ$name';
  }

  @override
  String get leadSentBy => 'የጋበዛቸው';

  @override
  String get leadWhyLost => 'የተተወበት ምክንያት';

  @override
  String get leadLog => 'ጥሪ ወይም ማስታወሻ መዝግብ';

  @override
  String leadLogBody(String name) {
    return '$name ያለውን እና ቀጣዩን የክትትል ቀን።';
  }

  @override
  String get leadLogWhat => 'ምን ተደረገ';

  @override
  String leadLogDayStays(String day) {
    return '$day እንዲቆይ ባዶ ይተዉት።';
  }

  @override
  String get leadLogSave => 'መዝግብ';

  @override
  String get leadLogged => 'ተመዝግቧል።';

  @override
  String get leadFollowUpBody =>
      'ይህን ተጠባባቂ ደንበኛ ማን እና በየትኛው ቀን እንደሚከታተል። ክትትል ከሌለ ቀኑን ባዶ ይተዉት።';

  @override
  String get leadFollowUpDayBody =>
      'ይህን ተጠባባቂ ደንበኛ የሚከታተሉበት ቀን። ክትትል ከሌለ ባዶ ይተዉት።';

  @override
  String get leadFollowUpSave => 'ክትትሉን አስቀምጥ';

  @override
  String get leadFollowUpSaved => 'ክትትሉ ተቀምጧል።';

  @override
  String get leadChange => 'ዝርዝሩን ቀይር';

  @override
  String get leadChangeBody => 'ስልክ ቁጥሩ አይቀየርም፤ ሌላ ቁጥር ማለት ሌላ ተጠባባቂ ደንበኛ ነው።';

  @override
  String get leadChanged => 'ተጠባባቂ ደንበኛው ተቀይሯል።';

  @override
  String get leadStartTrial => 'ሙከራ ጀምር';

  @override
  String leadStartTrialTitle(String name) {
    return 'ነፃ ሙከራ ለ$name';
  }

  @override
  String leadStartTrialBody(String name) {
    return '$nameን ከዛሬ ጀምሮ ነፃ አባልነት ያለው አባል አድርጎ ይመዘግባል፤ ስለዚህ መስተንግዶውና በሩ ያስገቡታል። ለአንድ ስልክ ቁጥር አንድ ሙከራ ብቻ ይፈቀዳል።';
  }

  @override
  String leadOnTrialNow(String name, String branch) {
    return '$name ከዛሬ ጀምሮ በ$branch ሙከራ ላይ ነው።';
  }

  @override
  String get leadSellPlan => 'መዝግብና ዕቅድ ሽጥ';

  @override
  String get leadMarkLost => 'እንደተተወ ምልክት አድርግ';

  @override
  String leadLostTitle(String name) {
    return '$name እንደተተወ ምልክት ይደረግ?';
  }

  @override
  String get leadLostBody => 'አባል ስለማይሆን ማንም አይከታተለውም። በኋላ እንደገና ሊከፍቱት ይችላሉ።';

  @override
  String get leadLostReason => 'አባል የማይሆንበት ምክንያት';

  @override
  String get leadKeep => 'መከታተሉን ቀጥል';

  @override
  String get leadMarkedLost => 'ተጠባባቂ ደንበኛው ተትቷል።';

  @override
  String get leadReopen => 'እንደገና ክፈት';

  @override
  String get leadReopened => 'ተጠባባቂ ደንበኛው እንደገና ተከፍቷል።';

  @override
  String get leadHistory => 'ታሪክ';

  @override
  String get leadHistoryNone => 'እስካሁን የተመዘገበ ነገር የለም።';

  @override
  String get leadOpen => 'ተጠባባቂ ደንበኛውን ክፈት';

  @override
  String get deskTopicLeads => 'የኦንላይን ምዝገባዎች';

  @override
  String get numbersTrials => 'ሙከራዎች';

  @override
  String get numbersJoined => 'አባል ሆነዋል';

  @override
  String get numbersShareJoined => 'ከአዲሶቹ አባል የሆኑ';

  @override
  String get numbersSeeLeads => 'ተጠባባቂ ደንበኞችን እይ';

  @override
  String get cashFloat => 'የመነሻ ዝርዝር ገንዘብ';

  @override
  String get cashTaken => 'የተቀበሉት ጥሬ ገንዘብ';

  @override
  String get cashPaidOut => 'ከመሳቢያው የወጣ';

  @override
  String get cashHandedOver => 'የተላለፈ';

  @override
  String cashCountParts(String float, String paidOut, String handedOver) {
    return 'መነሻ ዝርዝር $float፣ ከመሳቢያው የወጣ $paidOut፣ የተላለፈ $handedOver';
  }

  @override
  String cashDrawerHolds(String branch, String amount) {
    return 'በ$branch ያለው የገንዘብ መሳቢያዎ አሁን $amount ሊይዝ ይገባል።';
  }

  @override
  String get cashMoreThanHeld => 'ይህ ከዚያ ይበልጣል፤ ቆጠራው ጎድሎ ያሳያል።';

  @override
  String get cashPay => 'ከገንዘብ መሳቢያው ክፈል';

  @override
  String cashPayBody(String branch) {
    return 'ዛሬ በ$branch ካለው የራስዎ የገንዘብ መሳቢያ በጥሬ ገንዘብ የከፈሉት። ከቀጣዩ የጥሬ ገንዘብ ቆጠራዎ ይቀነሳል።';
  }

  @override
  String get cashPayFor => 'ዓይነት';

  @override
  String get cashNoCategories =>
      'ጂሙ የወጪ ዓይነቶች የሉትም። ባለቤት ወይም የሂሳብ ሰራተኛ በፓነሉ ውስጥ ያክላቸዋል።';

  @override
  String get cashPayee => 'የተከፈለው ለ (አማራጭ)';

  @override
  String get cashNoteOptional => 'ማስታወሻ (አማራጭ)';

  @override
  String get cashReceiptPhoto => 'የደረሰኙ ፎቶ (አማራጭ)';

  @override
  String get cashSlipPhoto => 'የገቢ ደረሰኙ ፎቶ (አማራጭ)';

  @override
  String get cashPhotoAdded => 'ፎቶ ተጨምሯል';

  @override
  String get cashRecordExpense => 'ወጪ መዝግብ';

  @override
  String cashExpenseRecorded(String amount) {
    return 'ወጪው ተመዝግቧል፦ $amount።';
  }

  @override
  String get cashHandOver => 'ጥሬ ገንዘብ አስረክብ';

  @override
  String cashHandOverBody(String branch) {
    return 'በ$branch ካለው የገንዘብ መሳቢያዎ የወጣ፣ ለባለቤት፣ ለሥራ አስኪያጅ ወይም ለሂሳብ ሰራተኛ የተላለፈ ወይም ባንክ ገቢ የተደረገ ጥሬ ገንዘብ። ከቀጣዩ የጥሬ ገንዘብ ቆጠራዎ ይቀነሳል።';
  }

  @override
  String get cashHandOverTo => 'ወዴት';

  @override
  String get cashToAPerson => 'ሰው';

  @override
  String get cashToTheBank => 'ባንክ';

  @override
  String get cashHandedTo => 'የተረከበው';

  @override
  String get cashRecipientsKnown =>
      'ከዚህ በፊት ጥሬ ገንዘብ የተረከቡ ሰዎች እዚህ ይታያሉ። ለአዲስ ሰው የመጀመሪያውን ርክክብ በፓነሉ ውስጥ ያድርጉ።';

  @override
  String get cashNobodyToHandTo =>
      'ጥሬ ገንዘቡን የሚረከብ ሌላ ባለቤት፣ ሥራ አስኪያጅ ወይም የሂሳብ ሰራተኛ የለም።';

  @override
  String get cashBankReference => 'የባንክ ማጣቀሻ';

  @override
  String get cashHandOverSave => 'አስረክብ';

  @override
  String get cashBankSave => 'ባንክ ገቢ አድርግ';

  @override
  String cashHandOverDone(String amount, String name) {
    return 'ተላልፏል፦ $amount። $name እንዲያረጋግጡ ተጠይቀዋል።';
  }

  @override
  String cashBankDone(String amount) {
    return 'ባንክ ገቢ ተደርጓል፦ $amount።';
  }

  @override
  String get cashHandovers => 'ርክክቦች';

  @override
  String get cashHandoversNone => 'እዚህ ርክክብ የለም።';

  @override
  String cashToConfirm(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ርክክብ የእርስዎን ማረጋገጫ ይጠብቃል',
      one: '1 ርክክብ የእርስዎን ማረጋገጫ ይጠብቃል',
    );
    return '$_temp0';
  }

  @override
  String get cashWaiting => 'ገና አልተረጋገጠም';

  @override
  String get cashLate => 'በአንድ ቀን ውስጥ አልተረጋገጠም';

  @override
  String get cashConfirmedStatus => 'ተረጋግጧል';

  @override
  String get cashBankedStatus => 'ባንክ ገቢ የተደረገ';

  @override
  String get cashGivenBy => 'ያስረከበው';

  @override
  String get cashWhen => 'መቼ';

  @override
  String get cashInACount => 'በተዘጋ ቆጠራ ውስጥ';

  @override
  String get cashYes => 'አዎ';

  @override
  String get cashConfirmGotIt => 'መረከቤን አረጋግጥ';

  @override
  String cashConfirmTitle(String amount, String name) {
    return 'ከ$name $amount ተረክበዋል?';
  }

  @override
  String get cashConfirmBody => 'ከተረጋገጠ በኋላ መመለስ አይቻልም።';

  @override
  String get cashConfirmed => 'ተረጋግጧል።';

  @override
  String get cashCancelHandover => 'ርክክቡን ሰርዝ';

  @override
  String get cashCancelTitle => 'ይህን ርክክብ ይሰርዙ?';

  @override
  String get cashCancelBody =>
      'ከእንግዲህ ከጥሬ ገንዘብ ቆጠራው አይቀነስም። በገንዘብ መዝገቡ ላይ ምልክት ተደርጎበት ይቆያል።';

  @override
  String get cashCancelled => 'ርክክቡ ተሰርዟል።';

  @override
  String get cashViewSlip => 'ደረሰኙን ይመልከቱ';

  @override
  String get cashOpenHandover => 'ርክክቡን ክፈት';

  @override
  String get cashSpent => 'በጥሬ ገንዘብ የወጡ ወጪዎች';

  @override
  String get cashSpentNone => 'እስካሁን በጥሬ ገንዘብ የወጣ ወጪ የለም።';

  @override
  String get cashFromDrawer => 'ከገንዘብ መሳቢያው';

  @override
  String cashPaidTo(String name) {
    return 'የተከፈለው ለ$name';
  }

  @override
  String get cashViewReceipt => 'ደረሰኙን ይመልከቱ';

  @override
  String get cashVoid => 'ውድቅ አድርግ';

  @override
  String get cashVoidTitle => 'ይህ ወጪ ውድቅ ይደረግ?';

  @override
  String get cashVoidBody => 'በዝርዝሩ ውስጥ ይቆያል፤ ግን ከእንግዲህ አይቆጠርም።';

  @override
  String get cashVoidReason => 'ውድቅ የሚደረግበት ምክንያት';

  @override
  String get cashVoidDone => 'ወጪው ውድቅ ተደርጓል።';

  @override
  String cashVoided(String reason) {
    return 'ውድቅ የተደረገ፦ $reason';
  }

  @override
  String get deskTopicCash => 'የተረከቡት ጥሬ ገንዘብ';

  @override
  String get shopTitle => 'ሱቅ';

  @override
  String get shopSales => 'ሽያጮች';

  @override
  String get shopStock => 'ክምችት';

  @override
  String get shopSell => 'ዕቃዎችን ይሽጡ';

  @override
  String shopSellBody(String branch) {
    return 'ከሱቁ ዕቃዎችን ለአባል ወይም ለድንገተኛ ጎብኚ ይሽጡ። በ$branch ያለው ክምችት ይቀንሳል።';
  }

  @override
  String shopSellToBody(String name, String branch) {
    return 'ለ$name ከሱቁ ዕቃዎችን ይሽጡ። በ$branch ያለው ክምችት ይቀንሳል።';
  }

  @override
  String shopLeft(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ቀርቷል',
      zero: 'ምንም አልቀረም',
    );
    return '$_temp0';
  }

  @override
  String get shopNoProducts =>
      'እስካሁን ዕቃ የለም። መስተንግዶው የሚሸጣቸውን ባለቤቱ በፓነሉ ውስጥ ያክላል።';

  @override
  String get shopBuyer => 'የሚገዛው';

  @override
  String get shopWalkIn => 'ድንገተኛ ጎብኚ';

  @override
  String get shopChooseMember => 'አባል ይምረጡ';

  @override
  String get shopHowPaid => 'የተከፈለበት መንገድ';

  @override
  String get shopPayLater => 'በክፍያ መጠየቂያ ላይ፣ በኋላ የሚከፈል';

  @override
  String shopSold(String sale, String total) {
    return 'የ$total ሽያጭ $sale ተመዝግቧል።';
  }

  @override
  String shopSoldLater(String sale, String total, String name) {
    return 'የ$total ሽያጭ $sale ተመዝግቧል። $name በኋላ እንዲከፍል በክፍያ መጠየቂያ ላይ ነው።';
  }

  @override
  String shopSaleTitle(String sale) {
    return 'ሽያጭ $sale';
  }

  @override
  String get shopWalkIns => 'ድንገተኛ ጎብኚዎች';

  @override
  String get shopVoided => 'ውድቅ የተደረገ';

  @override
  String get shopSalesNone => 'እዚህ የሱቅ ሽያጭ የለም።';

  @override
  String shopOnInvoice(String number) {
    return 'በክፍያ መጠየቂያ $number ላይ';
  }

  @override
  String get shopSoldTo => 'የገዛው';

  @override
  String get shopSoldBy => 'የሸጠው';

  @override
  String get shopSoldOn => 'የተሸጠበት ቀን';

  @override
  String get shopVoid => 'ሽያጩን ውድቅ አድርግ';

  @override
  String shopVoidTitle(String sale) {
    return 'ሽያጭ $sale ውድቅ ይደረግ?';
  }

  @override
  String get shopVoidPaidBody => 'ክፍያው ውድቅ ይደረጋል፣ ዕቃዎቹም ወደ ክምችት ይመለሳሉ።';

  @override
  String get shopVoidLaterBody =>
      'የክፍያ መጠየቂያው ይሰረዛል፣ ዕቃዎቹም ወደ ክምችት ይመለሳሉ። በክፍያ መጠየቂያው ላይ ምንም ያልተከፈለ ሲሆን ብቻ።';

  @override
  String get shopVoidDone => 'ሽያጩ ውድቅ ተደርጓል። ዕቃዎቹ ወደ ክምችት ተመልሰዋል።';

  @override
  String get shopRunningLow => 'እያለቀ ያለ';

  @override
  String get shopNothingLow => 'እያለቀ ያለ ዕቃ የለም።';

  @override
  String get shopReceive => 'ገቢ ይመዝግቡ';

  @override
  String shopReceiveBody(String branch) {
    return 'በ$branch ከእያንዳንዱ ዕቃ የገባውን ብዛት ያስገቡ። ክምችቱ በዚያው ልክ ይጨምራል።';
  }

  @override
  String get shopReceiveNote => 'አቅራቢ፣ የደረሰኝ ቁጥር (አማራጭ)';

  @override
  String get shopReceiveNothing => 'ቢያንስ አንድ ዕቃና የመጣውን ብዛት ያክሉ።';

  @override
  String shopReceived(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'የ$count ዕቃዎች ገቢ ተመዝግቧል።',
      one: 'የ1 ዕቃ ገቢ ተመዝግቧል።',
    );
    return '$_temp0';
  }

  @override
  String get shopCount => 'ቆጠራ';

  @override
  String shopCountTitle(String product) {
    return 'የ$product ቆጠራ';
  }

  @override
  String shopCountBody(String branch, String expected) {
    return 'በ$branch በመደርደሪያው ላይ ያለውን ብዛት ያስገቡ። ከሚጠበቀው $expected ያለው ልዩነት ይመዘገባል፣ በገንዘብ መዝገቡም ይገባል፤ ጉድለት ምልክት ይደረግበታል።';
  }

  @override
  String get shopCountInvalid => 'ስንት እንዳለ ያስገቡ፤ ለምሳሌ 12።';

  @override
  String shopCountShort(int count) {
    return '$count ጎድሏል';
  }

  @override
  String shopCountOver(int count) {
    return 'ከሚጠበቀው በ$count በልጧል';
  }

  @override
  String shopCountDone(int count, String difference) {
    return '$count ተቆጥሯል · $difference';
  }

  @override
  String get numbersShop => 'ከዚያ ውስጥ በሱቅ የተገኘ';

  @override
  String get numbersLowStock => 'እያለቁ ያሉ ዕቃዎች';

  @override
  String get numbersSeeShop => 'ሱቁን እይ';

  @override
  String get paymentMethodMoved => 'ከዕቅድ ወደ ዕቅድ የተዛወረ';

  @override
  String planChangedTo(String plan) {
    return 'ወደ $plan ተቀይሯል';
  }

  @override
  String planChangedFrom(String plan) {
    return 'ከ$plan የተቀየረ';
  }

  @override
  String planUnusedOff(String amount) {
    return 'ያልተጠቀሙበት $amount ተቀንሷል።';
  }

  @override
  String planGiveBack(String amount) {
    return 'ጂሙ $amount ይመልስልዎታል።';
  }

  @override
  String receiptMovedOff(String plan) {
    return '$plan፦ ወደ አዲሱ ዕቅድዎ የተዛወረ';
  }

  @override
  String receiptMovedOnto(String plan) {
    return '$plan፦ ከቀድሞ ዕቅድዎ የተዛወረ';
  }

  @override
  String get deskChangePlan => 'ዕቅድ ቀይር';

  @override
  String deskChangePlanTitle(String name) {
    return 'የ$nameን ዕቅድ ቀይር';
  }

  @override
  String deskChangePlanBody(String plan, String date) {
    return 'ከ$plan፣ እስከ $date። ከፍለው ያልተጠቀሙበት ከአዲሱ ዕቅድ ዋጋ ይቀነሳል።';
  }

  @override
  String get deskNewPlan => 'አዲስ ዕቅድ';

  @override
  String get deskChangeNone => 'ሊቀየርበት የሚችል ሌላ የሚሸጥ ዕቅድ የለም።';

  @override
  String get deskChangeComesTo => 'ማጠቃለያ';

  @override
  String deskChangeUnused(String plan) {
    return 'በ$plan ያልተጠቀሙበት';
  }

  @override
  String deskChangeUnusedDays(int left, int days) {
    return 'ከ$days ቀን $left';
  }

  @override
  String deskChangeUnusedVisits(int left, int visits) {
    return 'ከ$visits ጉብኝት $left';
  }

  @override
  String get deskChangeCredit => 'ቀድሞ የተከፈለ፣ ከዋጋው የሚቀነስ';

  @override
  String get deskChangeToPay => 'የሚከፈል';

  @override
  String get deskChangeToGiveBack => 'የሚመለስ';

  @override
  String deskChangeStillOwed(String plan) {
    return 'በ$plan ላይ ለተጠቀሙበት ያልተከፈለ';
  }

  @override
  String deskChangeQueued(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ቀጣዮቹ $count አባልነቶቻቸው ከእሱ በኋላ እንዲጀምሩ ይዛወራሉ።',
      one: 'ቀጣዩ አባልነታቸው ከእሱ በኋላ እንዲጀምር ይዛወራል።',
    );
    return '$_temp0';
  }

  @override
  String get deskChangePlacesLost => 'በአዲሱ ዕቅድ ስለማይካተቱ እነዚህ ቦታዎች ይለቀቃሉ፦';

  @override
  String get deskChangeNeedsManager =>
      'የሚመለስ ገንዘብ ስለሚያስቀር ይህን ለውጥ ባለቤት ወይም ሥራ አስኪያጅ ሊያደርገው ይገባል።';

  @override
  String deskChangeDone(String plan, String date) {
    return 'ወደ $plan ተቀይሯል፣ እስከ $date።';
  }

  @override
  String deskChangeUnusedValue(String amount) {
    return 'ያልተጠቀሙበት፦ $amount';
  }

  @override
  String deskLeftToGiveBack(String amount) {
    return 'የሚመለስ ቀሪ፦ $amount';
  }

  @override
  String get deskGiveBack => 'ገንዘብ መልስ';

  @override
  String deskGiveBackTitle(String name) {
    return 'ለ$name ገንዘብ መልስ';
  }

  @override
  String deskGiveBackBody(String plan) {
    return 'ለ$plan ተከፍሎ ያልተጠቀሙበትና ከአዲሱ ዕቅድ ዋጋ የተረፈ። ከመለሱ በኋላ እዚህ ይመዝግቡ። ጥሬ ገንዘብ ከሆነ ከገንዘብ መሳቢያዎ ይቀነሳል።';
  }

  @override
  String get deskGiveBackHow => 'የሚመለስበት መንገድ';

  @override
  String get deskGiveBackSave => 'መዝግብ';

  @override
  String deskGivenBack(String amount, String receipt) {
    return '$amount ተመልሷል · ደረሰኝ $receipt';
  }

  @override
  String get partsTitle => 'በዙር የሚከፈል';

  @override
  String get partPaid => 'የተከፈለ';

  @override
  String get partLate => 'የመክፈያ ጊዜው ያለፈ';

  @override
  String get partDueToday => 'ዛሬ የሚከፈል';

  @override
  String get partUpcoming => 'ቀኑ ገና ያልደረሰ';

  @override
  String partLeft(String amount) {
    return '$amount ይቀራል';
  }

  @override
  String partNextFor(String name) {
    return 'የ$name ቀጣይ ዙር';
  }

  @override
  String partLateFor(String name) {
    return 'የመክፈያ ጊዜው ያለፈ የ$name ዙር';
  }

  @override
  String get partsDueNow => 'አሁን የሚከፈል';

  @override
  String partsInAll(String amount) {
    return 'በጠቅላላ $amount';
  }

  @override
  String payDueNow(String amount) {
    return 'አሁን $amount ክፈል';
  }

  @override
  String payAllOfIt(String amount) {
    return 'ሁሉንም ክፈል፦ $amount';
  }

  @override
  String get deskAgreeParts => 'በዙር ለመክፈል ተስማማ';

  @override
  String get deskChangeParts => 'ዙሮቹን ቀይር';

  @override
  String deskAgreePartsTitle(String name) {
    return '$name በዙር ይከፍላሉ';
  }

  @override
  String deskAgreePartsBody(String sale, String owed) {
    return 'የ$sale ቀሪ ዕዳ፦ $owed። ለአባሉ ይነገራቸዋል፣ ከእያንዳንዱ ቀን በፊትና በኋላም ማስታወሻ ይላክላቸዋል።';
  }

  @override
  String deskPartsLimit(int count, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ቢበዛ $count ዙሮችን፣ የመጨረሻውን በ$days ቀን ውስጥ መስማማት ይችላሉ።',
      one: 'ቢበዛ 1 ዙር በ$days ቀን ውስጥ መስማማት ይችላሉ።',
    );
    return '$_temp0';
  }

  @override
  String get deskPartsNotYours =>
      'እዚህ በዙር ለመክፈል የሚስማሙት ባለቤቶችና ሥራ አስኪያጆች ብቻ ናቸው።';

  @override
  String get deskPartsReplace => 'እነዚህ ዙሮች ከዚህ በፊት የተስማሙባቸውን ይተካሉ።';

  @override
  String get deskPartsHowMany => 'የዙሮች ብዛት';

  @override
  String deskPartNumber(int number) {
    return 'ዙር $number';
  }

  @override
  String get deskPartsEven => 'የዙሮቹ ድምር ከዕዳው ጋር እኩል ነው።';

  @override
  String deskPartsUnder(String amount) {
    return 'ያልተከፋፈለ $amount ይቀራል።';
  }

  @override
  String deskPartsOver(String amount) {
    return 'ከዕዳው በ$amount ይበልጣል።';
  }

  @override
  String get deskPartsFill => 'ሁሉንም መጠኖች ይሙሉ።';

  @override
  String get deskPartsNoteHelp => 'ለሰራተኞች ብቻ፤ አባሉ በመተግበሪያው አያዩትም።';

  @override
  String get deskPartsSave => 'ተስማማ';

  @override
  String deskPartsAgreed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'በ$count ዙሮች ለመክፈል ስምምነት ተደርጓል። ለአባሉ ይነገራቸዋል።',
      one: 'በ1 ዙር ለመክፈል ስምምነት ተደርጓል። ለአባሉ ይነገራቸዋል።',
    );
    return '$_temp0';
  }

  @override
  String deskPartsAgreedBy(String name, String date) {
    return 'በ$name በ$date የተስማሙበት';
  }

  @override
  String get deskEndParts => 'ስምምነቱን አቋርጥ';

  @override
  String get deskEndPartsTitle => 'በዙር መክፈሉ ይቋረጥ?';

  @override
  String get deskEndPartsBody =>
      'ዕዳው እንዳለ ይቆያል፤ የመክፈያ ቀን አይኖረውም፣ ለአባሉም ከእንግዲህ ማስታወሻ አይላክም።';

  @override
  String get deskEndPartsReason => 'የሚቋረጥበት ምክንያት';

  @override
  String get deskPartsEnded => 'ስምምነቱ ተቋርጧል።';

  @override
  String deskLateWith(String amount, String sale, String date) {
    return 'የ$sale ክፍያ $amount የመክፈያ ጊዜው አልፏል፤ የመክፈያ ቀኑ $date ነበር';
  }

  @override
  String deskNextPart(String amount, String date) {
    return 'ቀጣይ ዙር $amount፣ የመክፈያ ቀን $date';
  }

  @override
  String numbersLateParts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'የመክፈያ ጊዜያቸው ያለፈ ዙሮች ያሏቸው $count ሽያጮች',
      one: 'የመክፈያ ጊዜው ያለፈ ዙር ያለው 1 ሽያጭ',
    );
    return '$_temp0';
  }

  @override
  String get deskPartsLateOwners =>
      'የመክፈያ ጊዜው ያለፈ ዙር አለ፤ ስለዚህ አዲስ ቀኖችን መስማማት የሚችሉት ባለቤት ወይም ሥራ አስኪያጅ ብቻ ናቸው።';

  @override
  String get referTitle => 'ጓደኛ ይጋብዙ';

  @override
  String get referYouGet => 'እርስዎ የሚያገኙት';

  @override
  String get referFriendGets => 'ጓደኛዎ የሚያገኘው';

  @override
  String referYouGetWhen(int days) {
    return 'የጓደኛዎ የመጀመሪያ ዕቅድ ሙሉ በሙሉ ሲከፈል ኮድ ያገኛሉ። ለአባልነት፣ ለግል ስልጠና እና ለቡድን ስልጠና ካርድ ያገለግላል፤ ለ$days ቀን ይቆያል።';
  }

  @override
  String referFriendGetsWhen(int days) {
    return 'ጂሙ ሲመዘግባቸው ኮድ ያገኛሉ። ለአባልነት ያገለግላል፤ ለ$days ቀን ይቆያል።';
  }

  @override
  String get referYourCode => 'የግብዣ ኮድዎ';

  @override
  String get referHow => 'ሊንክዎን ያጋሩ፣ ወይም ጓደኛዎ ይህን ኮድ በመስተንግዶ እንዲናገር ያድርጉ።';

  @override
  String get referCopyCode => 'ኮዱን ይቅዱ';

  @override
  String get referCopyLink => 'ሊንኩን ይቅዱ';

  @override
  String get referCopied => 'ተቀድቷል';

  @override
  String get referShare => 'ሊንክዎን ያጋሩ';

  @override
  String referShareText(String gym, String link, String code) {
    return 'በ$gym ስፖርት እሰራለሁ። እርስዎም ይቀላቀሉ፦ $link\nወይም ይህን የግብዣ ኮዴን በመስተንግዶ ይናገሩ፦ $code';
  }

  @override
  String referShareTextOff(
    String gym,
    String discount,
    String link,
    String code,
  ) {
    return 'በ$gym ስፖርት እሰራለሁ። በዚህ ሊንክ ተመዝግበው በአባልነት ላይ $discount ቅናሽ ያግኙ፦ $link\nወይም ይህን የግብዣ ኮዴን በመስተንግዶ ይናገሩ፦ $code';
  }

  @override
  String get referYourFriends => 'ጓደኞችዎ';

  @override
  String get referInvited => 'የተጋበዙ';

  @override
  String get referJoined => 'አባል የሆኑ';

  @override
  String get referEarned => 'ያገኟቸው ኮዶች';

  @override
  String get referSeeCodes => 'ኮዶችዎን ይመልከቱ';

  @override
  String referOff(String gym) {
    return '$gym በአሁኑ ጊዜ ጓደኛ ለመጋበዝ ቅናሽ አይሰጥም።';
  }

  @override
  String get deskInviteCode => 'የግብዣ ኮድ';

  @override
  String get deskSentByNobody => 'ማንም';

  @override
  String get deskSentByHelp => 'የጋበዛቸው አባል ካለ። በግብዣ ኮድ፣ በስም ወይም በስልክ ይፈልጉ።';

  @override
  String get deskSentBySearch => 'የግብዣ ኮድ፣ ስም ወይም ስልክ';

  @override
  String get deskSentByTitle => 'ማን ጋበዛቸው?';

  @override
  String deskUseInviteCode(String code) {
    return 'በግብዣ ኮድ $code መዝግብ';
  }

  @override
  String deskSentByCode(String code) {
    return 'የግብዣ ኮዱ $code የሆነው አባል';
  }

  @override
  String get deskSentByClear => 'ማንም አልጋበዛቸውም';

  @override
  String get deskFriendsSent => 'የጋበዟቸው ጓደኞች';

  @override
  String deskFriendsCounts(int sent, int joined) {
    return '$sent ተጋብዘዋል፣ $joined አባል ሆነዋል';
  }

  @override
  String get deskSetSender => 'የጋበዛቸውን መዝግብ';

  @override
  String deskSetSenderBody(String name) {
    return 'ስለ ጂሙ ለ$name የነገረው አባል። ከመጀመሪያ ዕቅዳቸው በፊት ይመዝግቡ፤ ከዚያ በኋላ ሊቀየር አይችልም።';
  }

  @override
  String deskSenderSet(String member, String friend) {
    return '$member $friendን ጋብዘዋል።';
  }

  @override
  String get deskReferHelp =>
      'ሊንኩን ወይም ኮዱን ያጋራሉ፣ ወይም ጓደኛው በመስተንግዶ ስማቸውን ይናገራል።';

  @override
  String get deskProgressWho =>
      'የሰውነት ልኬቶች እና ግቦች፤ የሚያዩት አባሉ፣ አሰልጣኞቻቸው፣ ባለቤቶች እና ሥራ አስኪያጆች ብቻ ናቸው።';

  @override
  String get deskProgressSee => 'የአባሉን እድገት እይ';

  @override
  String get deskProgressEmpty =>
      'እስካሁን የተለካ ነገር የለም። ግቦች ከመጀመሪያዎቹ ልኬቶች ይጀምራሉ።';

  @override
  String get deskProgressNoGoals => 'እስካሁን ግብ የለም።';

  @override
  String deskProgressRecordHelp(String name) {
    return 'ለ$name የተለካውን ይሙሉ፤ የቀረውን ባዶ ይተዉ። የተሳካ ግብ ምልክት ይደረግበታል፣ አባሉም ይነገራቸዋል።';
  }

  @override
  String get deskProgressGoalHelp =>
      'ለአንድ ልኬት ከመጨረሻው ዋጋው የሚጀምር ዒላማ፣ ከፈለጉ በአንድ ቀን። ልኬት ሲደርስበት አባሉ ይነገራቸዋል።';

  @override
  String get deskProgressStopHelp => 'ግቡ ከእንግዲህ አይከታተልም። በአባሉ ታሪክ ውስጥ ይቀራል።';

  @override
  String get deskProgressByMember => 'በአባሉ የተመዘገበ';

  @override
  String get deskProgressGoalByMember => 'በአባሉ የተቀመጠ';

  @override
  String get payAtDesk => 'እባክዎ በመስተንግዶ ይክፈሉ።';

  @override
  String referShareCodeText(String gym, String code) {
    return 'በ$gym ስፖርት እሰራለሁ። እርስዎም ይቀላቀሉ፤ ይህን የግብዣ ኮዴን በመስተንግዶ ይናገሩ፦ $code';
  }

  @override
  String referShareCodeTextOff(String gym, String discount, String code) {
    return 'በ$gym ስፖርት እሰራለሁ። እርስዎም ይቀላቀሉና በአባልነት ላይ $discount ቅናሽ ያግኙ፤ ይህን የግብዣ ኮዴን በመስተንግዶ ይናገሩ፦ $code';
  }

  @override
  String get referHowCode => 'ጓደኛዎ ሲመዘገብ ይህን ኮድ በመስተንግዶ እንዲናገር ያድርጉ።';

  @override
  String get referShareCode => 'ኮድዎን ያጋሩ';

  @override
  String get numbersInsideNowLately => 'ከጥቂት ጊዜ በፊት የገቡ';

  @override
  String get deskTimeOffAsk => 'ጂሙ ፈረቃ ስለሚጠቀም እረፍትዎን ባለቤት ወይም ስራ አስኪያጅ ያጸድቀዋል።';

  @override
  String get deskFewerFeaturesDemo => 'ጥቂት ክፍሎች ብቻ (ሙከራ)';

  @override
  String cancelFreeUntil(String day, String time) {
    return 'እስከ $day፣ $time ድረስ በነፃ መሰረዝ ይቻላል።';
  }

  @override
  String cancelAfterThatCosts(String fee) {
    return 'ከዚያ በኋላ መሰረዝ $fee ያስከፍላል።';
  }

  @override
  String cancelOnceBookedCosts(String fee) {
    return 'ከያዙ በኋላ መሰረዝ $fee ያስከፍላል።';
  }

  @override
  String get cancelNotOnceBooked => 'ከያዙ በኋላ በመተግበሪያው መሰረዝ አይቻልም።';

  @override
  String cancelNowCosts(String fee) {
    return 'አሁን መሰረዝ $fee ያስከፍላል።';
  }

  @override
  String get cancelTooLate => 'በመተግበሪያው ለመሰረዝ ጊዜው አልፏል። መምጣት ካልቻሉ ወደ ጂሙ ይደውሉ።';

  @override
  String cancelLateCosts(String fee) {
    return 'ዘግይቶ መሰረዝ $fee ያስከፍላል።';
  }

  @override
  String notComingCosts(String fee) {
    return 'አለመምጣት $fee ያስከፍላል።';
  }

  @override
  String cancelAgreeToFee(String fee) {
    return 'በነፃ ለመሰረዝ ጊዜው አልፏል። አሁን መሰረዝ $fee ያስከፍላል፤ በ7 ቀን ውስጥ የሚከፈል የክፍያ መጠየቂያ ይላክልዎታል።';
  }

  @override
  String cancelForFee(String fee) {
    return 'በ$fee ሰርዝ';
  }

  @override
  String cancelledForFee(String fee) {
    return 'ተሰርዟል። የ$fee የክፍያ መጠየቂያው «ክፍያዎች» ውስጥ ይገኛል።';
  }

  @override
  String deskChargeLateFee(String fee) {
    return 'ዘግይቶ የመሰረዝ ክፍያውን ጠይቅ፦ $fee';
  }

  @override
  String get deskChargeLateFeeHint =>
      'አባሉ በነፃ ለመሰረዝ ጊዜው አልፏል። የክፍያ መጠየቂያ ይላክላቸዋል። ክፍያው ከቀረ በእንቅስቃሴ መዝገቡ ውስጥ ይመዘገባል።';

  @override
  String deskLateFeeCharged(String fee) {
    return 'የ$fee የክፍያ መጠየቂያ ይላክላቸዋል።';
  }

  @override
  String deskLateFeeLeftOff(String fee) {
    return 'የ$fee ክፍያው ቀርቷል።';
  }

  @override
  String deskClassNoShowFee(String fee) {
    return 'እንዳልመጡ የተመዘገቡ አባላት፣ እንደመጡ ካልመዘገቡ በቀር፣ ከአንድ ሰዓት ገደማ በኋላ እስከ $fee ይጠየቃሉ።';
  }

  @override
  String get deskSessionNoShowFee =>
      'ከአንድ ሰዓት ገደማ በኋላ ላለመምጣት የሚከፈል ክፍያም ሊጠየቁ ይችላሉ።';

  @override
  String get deskInvoiceByItself => 'በራሱ';

  @override
  String get shiftsMine => 'የእኔ ፈረቃዎች';

  @override
  String get shiftsStaffIn => 'አሁን በስራ ላይ ያሉ ሰራተኞች';

  @override
  String get clockIn => 'መግቢያ መዝግብ';

  @override
  String get clockOut => 'መውጫ መዝግብ';

  @override
  String clockOutSince(String time) {
    return 'መውጫ መዝግብ (የገቡት $time)';
  }

  @override
  String clockInAtSince(String branch, String time) {
    return 'ከ$time ጀምሮ በ$branch በስራ ላይ ነዎት።';
  }

  @override
  String clockYourShift(String hours, String branch) {
    return 'ፈረቃዎ፦ $hours በ$branch።';
  }

  @override
  String get clockNoShift => 'አሁን ፈረቃ የለዎትም። ሰዓትዎ ግን እንደ ተጨማሪ ይቆጠራል።';

  @override
  String get clockBranch => 'ቅርንጫፍ';

  @override
  String get clockCode => 'ኮድ';

  @override
  String get clockCodeHint => 'በቅርንጫፉ ማሳያ ላይ ያሉት 4 አሃዞች። በየደቂቃው ይቀየራሉ።';

  @override
  String clockCodeHintAt(String branch) {
    return 'በ$branch ማሳያ ላይ ያሉት 4 አሃዞች። በየደቂቃው ይቀየራሉ።';
  }

  @override
  String clockedInAt(String time) {
    return 'መግቢያዎ በ$time ተመዝግቧል።';
  }

  @override
  String clockedOutAt(String time, String duration) {
    return 'መውጫዎ በ$time ተመዝግቧል፤ የቆዩት $duration ነው።';
  }

  @override
  String get clockedOut => 'መውጫዎ ተመዝግቧል።';

  @override
  String durationHours(int hours) {
    return '$hours ሰዓት';
  }

  @override
  String durationHoursMinutes(int hours, int minutes) {
    return '$hours ሰዓት ከ$minutes ደቂቃ';
  }

  @override
  String get shiftNotInYet => 'ገና አልመጡም';

  @override
  String get shiftMissed => 'አልመጡም';

  @override
  String get shiftIn => 'በስራ ላይ';

  @override
  String get shiftGoneOut => 'ወጥተዋል';

  @override
  String shiftLateBy(String time) {
    return '$time አርፍደዋል';
  }

  @override
  String shiftEarlyBy(String time) {
    return '$time ቀድመው ወጥተዋል';
  }

  @override
  String shiftCame(String time) {
    return 'መግቢያ $time';
  }

  @override
  String shiftWent(String time) {
    return 'መውጫ $time';
  }

  @override
  String get shiftChanged => 'ለዚህ ቀን የተቀየረ';

  @override
  String shiftSwapped(String name) {
    return 'ከ$name ጋር የተቀያየረ';
  }

  @override
  String get shiftsToCome => 'የሚመጡ';

  @override
  String get shiftsPast => 'ያለፉ';

  @override
  String shiftsFrom(String day) {
    return 'ከ$day ጀምሮ';
  }

  @override
  String get shiftsNone =>
      'ፈረቃ የለም። ባለቤት ወይም ስራ አስኪያጅ ሳምንታዊ ፈረቃዎን ሲወስኑ ፈረቃዎችዎ እዚህ ይታያሉ።';

  @override
  String get shiftsNonePast => 'ባለፉት ሁለት ወራት ፈረቃ አልነበረዎትም።';

  @override
  String get shiftsNoneFrom => 'ከዚያ ቀን ጀምሮ ፈረቃ የለም።';

  @override
  String get hoursTitle => 'የተሰሩ ሰዓቶች';

  @override
  String get hoursMonthBefore => 'ያለፈው ወር';

  @override
  String get hoursMonthAfter => 'ቀጣዩ ወር';

  @override
  String get hoursWorked => 'የሰሩት';

  @override
  String get hoursPlanned => 'እስካሁን ያሉ ፈረቃዎች';

  @override
  String get hoursExtra => 'ከፈረቃ ውጪ ተጨማሪ';

  @override
  String get hoursLate => 'ያረፈዱበት';

  @override
  String get hoursLeftEarly => 'ቀድመው የወጡበት';

  @override
  String get hoursMissed => 'ያልመጡባቸው';

  @override
  String hoursShifts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ፈረቃዎች',
      one: '1 ፈረቃ',
    );
    return '$_temp0';
  }

  @override
  String hoursTimes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ጊዜ',
      one: '1 ጊዜ',
    );
    return '$_temp0';
  }

  @override
  String hoursToCheck(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ጊዜ መውጫዎን አልመዘገቡም። መቼ እንደወጡ ለባለቤት ወይም ለስራ አስኪያጅ ይንገሩ።',
      one: 'አንድ ጊዜ መውጫዎን አልመዘገቡም። መቼ እንደወጡ ለባለቤት ወይም ለስራ አስኪያጅ ይንገሩ።',
    );
    return '$_temp0';
  }

  @override
  String get staffInNobody => 'መግቢያውን የመዘገበ ሰራተኛ የለም።';

  @override
  String get staffInHeading => 'አሁን በስራ ላይ';

  @override
  String get staffInLate => 'ገና ያልመጡ';

  @override
  String get staffInNobodyLate => 'ለፈረቃው ያረፈደ ሰራተኛ የለም።';

  @override
  String staffInSince(String time) {
    return 'ከ$time ጀምሮ';
  }

  @override
  String get roleOwner => 'ባለቤት';

  @override
  String get roleManager => 'ስራ አስኪያጅ';

  @override
  String get roleReceptionist => 'እንግዳ ተቀባይ';

  @override
  String get roleTrainer => 'አሰልጣኝ';

  @override
  String get roleAccountant => 'የሂሳብ ሰራተኛ';

  @override
  String get shiftsOpen => 'ፈረቃዎቼን ክፈት';

  @override
  String get staffInOpen => 'በስራ ላይ ያሉትን አሳይ';

  @override
  String get deskTopicShifts => 'ፈረቃዎች';

  @override
  String get requestsTitle => 'እረፍትና የፈረቃ ቅያሬ';

  @override
  String get requestsTimeOff => 'እረፍት';

  @override
  String get requestsSwaps => 'የፈረቃ ቅያሬዎች';

  @override
  String get requestsOpen => 'ጥያቄዎችን አሳይ';

  @override
  String get requestAsk => 'ጠይቅ';

  @override
  String get requestAsked => 'ተጠይቋል። ምላሽ ሲሰጥ ይነገርዎታል።';

  @override
  String get requestWaiting => 'ምላሽ በመጠባበቅ ላይ';

  @override
  String get requestApproved => 'የጸደቀ';

  @override
  String get requestRefused => 'ያልተፈቀደ';

  @override
  String get requestTakenBack => 'የተመለሰ';

  @override
  String get requestAnsweredBy => 'ምላሽ የሰጠው';

  @override
  String get requestTheirAnswer => 'ምላሻቸው';

  @override
  String get requestApprove => 'አጽድቅ';

  @override
  String get requestRefuse => 'ውድቅ አድርግ';

  @override
  String get requestTakeBack => 'መልስ';

  @override
  String get requestApproveTitle => 'ይጽደቅ?';

  @override
  String get requestRefuseTitle => 'ውድቅ ይደረግ?';

  @override
  String get requestTakeBackTitle => 'ይመለስ?';

  @override
  String get requestRefuseBody => 'ፈረቃዎቻቸው እንዳሉ ይቆያሉ፤ ይነገራቸዋልም።';

  @override
  String get requestWhy => 'ለምን (ከፈለጉ)';

  @override
  String get requestWhySeen => 'እነሱ ያዩታል።';

  @override
  String get requestApprovedDone => 'ጸድቋል። ይነገራቸዋል።';

  @override
  String get requestRefusedDone => 'አልተፈቀደም። ይነገራቸዋል።';

  @override
  String get requestTakenBackDone => 'ተመልሷል።';

  @override
  String get timeOffAsk => 'እረፍት ጠይቅ';

  @override
  String get timeOffAskBody =>
      'ባለቤት ወይም ስራ አስኪያጅ ምላሽ ይሰጣል። እስኪጸድቅ ድረስ ፈረቃዎችዎ እንዳሉ ይቆያሉ።';

  @override
  String get timeOffKind => 'አይነት';

  @override
  String get timeOffKindHelp =>
      'ዓመታዊ ፈቃድ ከዓመቱ የፈቃድ ቀናትዎ ላይ ይቀነሳል። የሚቆጠሩት ሊሰሩባቸው የነበሩ ቀናት ብቻ ናቸው።';

  @override
  String get timeOffReasonSeen => 'ባለቤቶችና ስራ አስኪያጆች ብቻ ያዩታል።';

  @override
  String get leaveAnnual => 'ዓመታዊ ፈቃድ';

  @override
  String get leaveSick => 'የህመም ፈቃድ';

  @override
  String get leaveUnpaid => 'ያለ ክፍያ ፈቃድ';

  @override
  String get leaveOther => 'ሌላ';

  @override
  String leaveMineLeft(String day, int left, int allowed) {
    return 'እስከ $day የቀረዎት ዓመታዊ ፈቃድ፦ ከ$allowed ቀን ውስጥ $left።';
  }

  @override
  String get timeOffNone => 'የተጠየቀ እረፍት የለም።';

  @override
  String get timeOffNoneToAnswer =>
      'የተጠየቀ እረፍት የለም። የሚያስተዳድሯቸው ሰራተኞች የጠየቁት እዚህ ይታያል።';

  @override
  String get timeOffDaysAsked => 'ቀናት';

  @override
  String get timeOffReason => 'ምክንያት';

  @override
  String get timeOffMeans => 'ምን ማለት እንደሆነ';

  @override
  String timeOffTakes(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count የስራ ቀን ይወስዳል።',
      one: '1 የስራ ቀን ይወስዳል።',
      zero: 'የስራ ቀን የለበትም።',
    );
    return '$_temp0';
  }

  @override
  String timeOffShifts(String time) {
    return 'ፈረቃዎች፦ $time።';
  }

  @override
  String timeOffLeftAfter(int left, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: 'ከዚህ በኋላ እስከ $day $left ቀን ዓመታዊ ፈቃድ ይቀራል።',
      one: 'ከዚህ በኋላ እስከ $day 1 ቀን ዓመታዊ ፈቃድ ይቀራል።',
      zero: 'ከዚህ በኋላ እስከ $day የሚቀር ዓመታዊ ፈቃድ የለም።',
    );
    return '$_temp0';
  }

  @override
  String timeOffOver(int count, String day) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'እስከ $day ካለው ዓመታዊ ፈቃድ በ$count ቀን ይበልጣል።',
      one: 'እስከ $day ካለው ዓመታዊ ፈቃድ በ1 ቀን ይበልጣል።',
    );
    return '$_temp0';
  }

  @override
  String timeOffSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'በእነዚህ ቀናት ያሉ $count የግል ስልጠና ክፍለ ጊዜዎች ይሰረዛሉ፤ ለአባላቱም ይነገራል።',
      one: 'በእነዚህ ቀናት ያለ 1 የግል ስልጠና ክፍለ ጊዜ ይሰረዛል፤ ለአባሉም ይነገራል።',
    );
    return '$_temp0';
  }

  @override
  String timeOffClasses(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'በእነዚህ ቀናት ያሉ $count የቡድን ስልጠናዎች ሌላ አሰልጣኝ ያስፈልጋቸዋል።',
      one: 'በእነዚህ ቀናት ያለ 1 የቡድን ስልጠና ሌላ አሰልጣኝ ያስፈልገዋል።',
    );
    return '$_temp0';
  }

  @override
  String get timeOffNobodyOff => 'በቅርንጫፎቻቸው በዚያን ጊዜ ሌላ እረፍት ላይ ያለ የለም።';

  @override
  String timeOffAlsoOff(String names) {
    return 'በዚያን ጊዜ እረፍት ላይ ያሉ ሌሎች፦ $names።';
  }

  @override
  String get timeOffApproveBody => 'በእነዚያ ቀናት እረፍት ላይ ይሆናሉ፤ ይነገራቸዋልም።';

  @override
  String get timeOffTakeBackBody => 'ከእንግዲህ ማንም ምላሽ አይሰጥበትም። እንደገና መጠየቅ ይችላሉ።';

  @override
  String get timeOffOpen => 'ጥያቄውን ክፈት';

  @override
  String get leaveTitle => 'የፈቃድ ቀናት';

  @override
  String leaveYear(String from, String to) {
    return 'የፈቃድ ዓመት ከ$from እስከ $to።';
  }

  @override
  String get leaveYearBefore => 'ያለፈው የፈቃድ ዓመት';

  @override
  String get leaveYearAfter => 'ቀጣዩ የፈቃድ ዓመት';

  @override
  String get leaveNobody => 'የሚያስተዳድሯቸው ሰራተኞች ከፈቃድ ቀናቸው ጋር እዚህ ይታያሉ።';

  @override
  String leaveLeft(int left, int allowed) {
    return 'የቀረ ዓመታዊ ፈቃድ፦ ከ$allowed ቀን ውስጥ $left';
  }

  @override
  String leaveTaken(String kinds) {
    return 'የተወሰደ፦ $kinds';
  }

  @override
  String leaveEveryYear(int count) {
    return 'በየዓመቱ $count';
  }

  @override
  String leaveExtra(int count) {
    return '$count ተጨማሪ';
  }

  @override
  String get leaveSet => 'ቀናት ወስን';

  @override
  String leaveSetTitle(String name) {
    return 'የ$name ዓመታዊ ፈቃድ';
  }

  @override
  String get leaveDaysAYear => 'በየዓመቱ የሚሰጥ ቀናት';

  @override
  String get leaveDaysAYearHelp => 'የጂሙ ሰራተኞች ሁሉ ያላቸውን ለመስጠት ባዶ ይተዉት።';

  @override
  String get leaveExtraDays => 'በዚህ የፈቃድ ዓመት ተጨማሪ ቀናት';

  @override
  String get leaveExtraDaysHelp =>
      'ለምሳሌ ባለፈው ዓመት ያልተጠቀሙባቸው ቀናት። ቀናት በራሳቸው ወደ ቀጣዩ ዓመት አይተላለፉም።';

  @override
  String get swapThis => 'ተቀያየር';

  @override
  String get swapTitle => 'ይህን ፈረቃ ተቀያየር';

  @override
  String swapBody(String shift) {
    return '$shift። ባልደረባዎ እስኪስማሙና ባለቤት ወይም ስራ አስኪያጅ እስኪያጸድቅ ድረስ የእርስዎ ሆኖ ይቆያል።';
  }

  @override
  String get swapHow => 'እንዴት';

  @override
  String get swapTake => 'ባልደረባ ይውሰደው';

  @override
  String get swapExchange => 'ከእነሱ ፈረቃ ጋር ተቀያየር';

  @override
  String get swapOffer => 'ለሁሉም አቅርብ';

  @override
  String get swapOfferHelp => 'መጀመሪያ የተስማማው ያገኘዋል።';

  @override
  String get swapColleague => 'ባልደረባ';

  @override
  String get swapColleagueHelp =>
      'በዚህ ቅርንጫፍ ተመሳሳይ የስራ ድርሻ ያላቸውና በዚያ ጊዜ እረፍት ላይ ያልሆኑ ወይም የማይሰሩ።';

  @override
  String get swapForTheirs => 'በእነሱ ፈረቃ ምትክ';

  @override
  String get swapForTheirsHelp => 'ሁለታችሁም ልትሰሯቸው የምትችሏቸው ፈረቃዎች ብቻ።';

  @override
  String get swapNobody =>
      'ይህን ፈረቃ ሊወስድ የሚችል ባልደረባ የለም፦ እረፍት ላይ ናቸው ወይም በዚያ ሰዓት ይሰራሉ።';

  @override
  String get swapNoColleagues => 'በዚህ ቅርንጫፍ የእርስዎ የስራ ድርሻ ያለው ሌላ ሰራተኛ የለም።';

  @override
  String get swapAsked => 'የባልደረባ ምላሽ በመጠባበቅ ላይ';

  @override
  String get swapAccepted => 'ማጽደቅ በመጠበቅ ላይ';

  @override
  String get swapDeclined => 'ተቀባይነት አላገኘም';

  @override
  String get swapLapsed => 'አብቅቷል፦ ፈረቃው ጀምሯል ወይም ተቀይሯል';

  @override
  String get swapShift => 'ፈረቃ';

  @override
  String get swapInReturn => 'በምትኩ';

  @override
  String get swapEveryone => 'ሁሉም';

  @override
  String get swapAgree => 'ተስማማ';

  @override
  String get swapTakeIt => 'ውሰደው';

  @override
  String get swapDecline => 'ውድቅ አድርግ';

  @override
  String get swapAgreeTitle => 'በፈረቃ ቅያሬው ይስማማሉ?';

  @override
  String get swapTakeTitle => 'ይህን ፈረቃ ይወስዳሉ?';

  @override
  String get swapDeclineTitle => 'የፈረቃ ቅያሬው ውድቅ ይደረግ?';

  @override
  String get swapAgreeBody => 'ቀጥሎ ባለቤት ወይም ስራ አስኪያጅ ያጸድቀዋል። እስከዚያ ምንም አይቀየርም።';

  @override
  String get swapDeclineBody => 'ፈረቃዎችዎ እንዳሉ ይቆያሉ፤ ለባልደረባዎም ይነገራል።';

  @override
  String get swapTakeBackBody => 'ፈረቃው የእርስዎ ሆኖ ይቆያል። እንደገና መጠየቅ ይችላሉ።';

  @override
  String get swapApproveBody => 'የፈረቃ ሰሌዳው ይቀየራል፤ ለሁለቱም ይነገራል።';

  @override
  String swapWorks(String name, String shift, String other) {
    return 'በ$other ምትክ $name $shift ይሰራሉ።';
  }

  @override
  String get swapAgreedDone => 'ተስማምተዋል። አሁን ማጽደቅ ይጠብቃል።';

  @override
  String get swapDeclinedDone => 'አልተስማሙም።';

  @override
  String get swapWaitsApproval => 'የፈረቃ ቅያሬው ማጽደቅ ይጠብቃል';

  @override
  String swapWaitsFor(String name) {
    return 'የፈረቃ ቅያሬው የ$nameን ምላሽ ይጠብቃል';
  }

  @override
  String get swapWaitsForYou => 'የፈረቃ ቅያሬው የእርስዎን ምላሽ ይጠብቃል';

  @override
  String get swapOffered => 'ለሁሉም የቀረበ';

  @override
  String get swapsNone =>
      'የፈረቃ ቅያሬ የለም። በ«የእኔ ፈረቃዎች» ካለ ፈረቃዎ ይጠይቁ። ባልደረቦች የጠየቁዎትም እዚህ ይታያል።';

  @override
  String get swapsNoneToApprove =>
      'የፈረቃ ቅያሬ የለም። ሰራተኞችዎ የተስማሙባቸው እንዲያጸድቋቸው እዚህ ይታያሉ።';

  @override
  String get swapGone =>
      'ይህ የፈረቃ ቅያሬ ከእንግዲህ ለእርስዎ ክፍት አይደለም። ሌላ ሰው ወስዶት ወይም ተመልሶ ሊሆን ይችላል።';

  @override
  String get swapOpen => 'የፈረቃ ቅያሬውን ክፈት';

  @override
  String get rotaTitle => 'የፈረቃ ሰሌዳ';

  @override
  String get rotaOff => 'ከሰሌዳው ወጥቷል';

  @override
  String get rotaThisWeek => 'ይህ ሳምንት';

  @override
  String get rotaWeekBefore => 'ያለፈው ሳምንት';

  @override
  String get rotaWeekAfter => 'ቀጣይ ሳምንት';

  @override
  String get rotaWorking => 'የሚሰሩ';

  @override
  String get rotaNotWorking => 'የማይሰሩ';

  @override
  String get rotaNobodyWorks => 'በዚያ ቀን የሚሰራ ሰው የለም።';

  @override
  String get rotaNobody => 'በቅርንጫፎችዎ ያሉ ሰራተኞች ከሳምንቱ ፈረቃዎቻቸው ጋር እዚህ ይታያሉ።';

  @override
  String get rotaGone => 'ይህ ሰው ከእንግዲህ በቅርንጫፎችዎ ሰራተኛ አይደሉም።';

  @override
  String rotaInTheWeek(String time) {
    return 'በሳምንቱ $time';
  }

  @override
  String get rotaNoShift => 'ፈረቃ የለም';

  @override
  String get rotaSetWeek => 'ሳምንታዊ ፈረቃ ወስን';

  @override
  String rotaWeekOf(String name) {
    return 'የ$name ሳምንታዊ ፈረቃ';
  }

  @override
  String get rotaWeekBody =>
      'ዘወትር የሚሰሩባቸው ሰዓቶች። ፈረቃዎች ከእነዚህ ለአራት ሳምንታት ይዘጋጃሉ፤ በእጅ የተቀየሩ ቀናት እንዳሉ ይቆያሉ።';

  @override
  String get rotaWeekdays => 'የሳምንቱ ቀናት';

  @override
  String rotaAWeek(String time) {
    return 'በሳምንት $time';
  }

  @override
  String get rotaWeekNone => 'ምንም ሰዓት ስለሌለ ፈረቃ የላቸውም።';

  @override
  String rotaWeekSaved(String name) {
    return 'የ$name ሳምንታዊ ፈረቃ ተቀምጧል።';
  }

  @override
  String get rotaNextMorning => 'እስከ ማግስቱ ጠዋት';

  @override
  String get rotaChangeDay => 'የዚህን ቀን ፈረቃ ቀይር';

  @override
  String rotaChangeDayOf(String name) {
    return 'የ$name የአንድ ቀን ፈረቃ ቀይር';
  }

  @override
  String rotaChangeDayBody(String day) {
    return 'በ$day ብቻ የሚሰሩት። የማይሰሩ ከሆነ ሰዓቶቹን ያስወግዱ። መልእክት ይደርሳቸዋል።';
  }

  @override
  String rotaStarted(String shifts) {
    return 'አስቀድሞ ስለጀመረ እንዳለ ይቆያል፦ $shifts።';
  }

  @override
  String get rotaDayNone => 'በዚያ ቀን አይሰሩም።';

  @override
  String rotaDaySaved(String day, String name) {
    return 'የ$name የ$day ፈረቃ ተቀምጧል።';
  }

  @override
  String get rotaNoteSeen => 'ከፈረቃቸው ጋር ያዩታል።';

  @override
  String get rotaTakeOff => 'ከሰሌዳው አውጣ';

  @override
  String get rotaTakeOffTitle => 'ይህ ፈረቃ ከሰሌዳው ይውጣ?';

  @override
  String get rotaTakeOffBody => 'መምጣት ያላስፈለጋቸው ከሆነ፦ እንዳልመጡ ወይም እንዳረፈዱ አይቆጠርም።';

  @override
  String get rotaTakenOff => 'ፈረቃው ከሰሌዳው ወጥቷል።';

  @override
  String get rotaPutBack => 'ወደ ሰሌዳው መልስ';

  @override
  String get rotaPutBackTitle => 'ይህ ፈረቃ ወደ ሰሌዳው ይመለስ?';

  @override
  String get rotaPutBackBody => 'እንደገና ይቆጠራል፤ ካልመጡም እንዳልመጡ ይቆጠራል።';

  @override
  String get rotaPutBackDone => 'ፈረቃው ወደ ሰሌዳው ተመልሷል።';

  @override
  String get rotaUndo => 'ለውጡን ቀልብስ';

  @override
  String get rotaUndoTitle => 'ለውጡ ይቀልበስ?';

  @override
  String get rotaUndoBody => 'ቀኑ እንደገና ሳምንታዊውን ፈረቃ ይከተላል፤ መልእክትም ይደርሳቸዋል።';

  @override
  String rotaUndoSwapped(String name) {
    return 'ከ$name ጋር የተቀያየረ ነው፤ የእነሱ ፈረቃዎች እንዳሉ ይቆያሉ።';
  }

  @override
  String get rotaUndone => 'ለውጡ ተቀልብሷል።';

  @override
  String rotaTimeOffBody(String name) {
    return '$name የማይሰሩባቸው ቀናት። በእነዚህ ቀናት ያሉ ፈረቃዎች ከሰሌዳው ይወጣሉ፤ ያልመጡበት ፈረቃም እንደቀረ አይቆጠርም።';
  }

  @override
  String get rotaTimeOffRemoveBody => 'በሳምንታዊ ፈረቃቸው መሰረት በእነዚህ ቀናት እንደገና ይሰራሉ።';

  @override
  String get rotaTrainer =>
      'የአሰልጣኝ ፈረቃ የስራ ሰዓታቸውንና እረፍታቸውን ይከተላል፤ የሚወሰኑትም እዚያ ነው።';

  @override
  String get hoursNobody => 'በቅርንጫፎችዎ ያሉ ሰራተኞች በወሩ ከሰሩት ሰዓት ጋር እዚህ ይታያሉ።';

  @override
  String get hoursArchived => 'ከእንግዲህ ሰራተኛ አይደሉም';

  @override
  String hoursTimesToCheck(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'መታየት ያለባቸው $count ሰዓቶች',
      one: 'መታየት ያለበት 1 ሰዓት',
    );
    return '$_temp0';
  }

  @override
  String get timesTitle => 'የሰራተኞች መግቢያና መውጫ';

  @override
  String get timesAll => 'ከተወገዱት በስተቀር ሁሉም';

  @override
  String get timesToCheck => 'መታየት ያለበት';

  @override
  String get timesStillIn => 'ገና አልወጡም';

  @override
  String get timesByHand => 'በእጅ የተመዘገበ';

  @override
  String get timesCorrected => 'ታርሟል';

  @override
  String get timesRemoved => 'ተወግዷል';

  @override
  String get timesExtra => 'ተጨማሪ፣ ከፈረቃ ውጪ';

  @override
  String timesForShift(String hours) {
    return 'ለ$hours ፈረቃ';
  }

  @override
  String get timesUnknown => 'አይታወቅም';

  @override
  String get timesNone =>
      'የሚታይ ሰዓት የለም። ሰራተኞች በቅርንጫፉ ማሳያ ላይ ባለው ኮድ መግቢያቸውን ይመዘግባሉ።';

  @override
  String get timesRecord => 'ሰዓት መዝግብ';

  @override
  String get timesRecordBody =>
      'መግቢያቸውን ራሳቸው መመዝገብ ላልቻሉ ሰራተኛ። በእርስዎ እንደተመዘገበ ከምክንያቱ ጋር ይታያል።';

  @override
  String timesRecordedDone(String name) {
    return 'የ$name ሰዓት ተመዝግቧል።';
  }

  @override
  String get timesCorrect => 'አርም';

  @override
  String timesCorrectTitle(String name) {
    return 'የ$name ሰዓት አርም';
  }

  @override
  String get timesCorrectBody => 'የቀድሞዎቹ ሰዓቶች ከስምዎና ከምክንያቱ ጋር ይቀመጣሉ።';

  @override
  String get timesCorrectedDone => 'ሰዓቱ ታርሟል።';

  @override
  String get timesRemove => 'አስወግድ';

  @override
  String get timesRemoveTitle => 'ይህ ሰዓት ይወገድ?';

  @override
  String get timesRemoveBody =>
      'በስህተት ለተመዘገበ። የትም አይቆጠርም፤ «ተወግዷል» በሚለው ስር ይቆያል።';

  @override
  String get timesRemovedDone => 'ሰዓቱ ተወግዷል።';

  @override
  String get timesChanges => 'የተቀየረው';

  @override
  String timesChangeRecorded(String times) {
    return '$times ተመዝግቧል።';
  }

  @override
  String timesChangeRemoved(String times) {
    return 'ተወግዷል፤ የነበረው $times ነው።';
  }

  @override
  String timesChangeCorrected(String before, String after) {
    return 'ከ«$before» ወደ «$after» ተቀይሯል።';
  }

  @override
  String get timesPerson => 'ሰራተኛ';

  @override
  String get timesDay => 'የመጡበት ቀን';

  @override
  String get timesCame => 'የገቡበት ሰዓት';

  @override
  String get timesWent => 'የወጡበት ሰዓት';

  @override
  String get timesChoose => 'ሰዓቱን ይምረጡ';

  @override
  String get timesWentHelp =>
      'ገና ካልወጡ ይተዉት። ከገቡበት ሰዓት የቀደመ ሰዓት የማግስቱን ጠዋት ያመለክታል።';

  @override
  String get timesReason => 'ምክንያት';

  @override
  String get timesReasonHint => 'መውጫቸውን መመዝገብ ረስተዋል';

  @override
  String get timesOpen => 'መቼ እንደገቡና እንደወጡ';

  @override
  String get timesStillInShort => 'ገና አልወጡም';

  @override
  String get timesNoneSuch => 'እንዲህ ያለ ሰዓት የለም።';

  @override
  String get timesReasonKept => 'ከሰዓቱ ጋር ይቀመጣል።';

  @override
  String get timesCheckShift =>
      'መውጫቸውን መመዝገብ ስለረሱ ፈረቃቸው ባለቀበት ሰዓት ተዘግቷል። በሌላ ሰዓት ከወጡ ያርሙት።';

  @override
  String get timesCheckUnknown =>
      'መውጫቸውን መመዝገብ ስለረሱ ያለ ሰዓት ተዘግቷል። የወጡበትን ሰዓት አስገብተው ያርሙት።';

  @override
  String get hoursNone => 'በዚህ ወር ፈረቃም የተሰራ ሰዓትም የላቸውም';

  @override
  String get myPayTitle => 'የእኔ ደመወዝ';

  @override
  String get myPayOpen => 'የእኔን ደመወዝ ክፈት';

  @override
  String get myPayMonths => 'የተከፈለዎት ወራት';

  @override
  String get myPayNone => 'እስካሁን የተከፈለ የለም። ወሩ ከተከፈለ በኋላ እዚህ ይታያል።';

  @override
  String myPayAdvanceLeft(String amount) {
    return 'ገና ያልመለሱት $amount የደመወዝ ቅድሚያ አለዎት።';
  }

  @override
  String get payslipTitle => 'የደመወዝ ወረቀት';

  @override
  String get payslipOpen => 'የደመወዝ ወረቀቱን ክፈት';

  @override
  String get payslipGone =>
      'ይህ የደመወዝ ወረቀት እዚህ የለም። ወሩ እንደተከፈለ የተደረገበት ምልክት ተነስቶ ሊሆን ይችላል።';

  @override
  String get payslipPrint => 'ለማተም በሰራተኞች ፓነል ላይ «የእኔ ደመወዝ»ን ይክፈቱ።';

  @override
  String get staffPayTitle => 'የሰራተኞች ደመወዝ';

  @override
  String get staffPayOpen => 'የሰራተኞች ደመወዝን ክፈት';

  @override
  String get staffPayTopic => 'ደመወዝ';

  @override
  String get staffPayNobody => 'ለዚህ ወር የሚታይ ደመወዝ የለም።';

  @override
  String get staffPayNobodyWith => 'በዚህ ወር በዚህ ሁኔታ ላይ ያለ ደመወዝ የለም።';

  @override
  String get staffPayGone => 'በዚህ ወር እዚህ አይከፈላቸውም።';

  @override
  String get staffPayPeople => 'ሰራተኞች';

  @override
  String get staffPayEarned => 'ገቢ';

  @override
  String get staffPayDeductions => 'ቅነሳዎች';

  @override
  String get staffPayToPay => 'የሚከፈል';

  @override
  String get staffPayPaid => 'የተከፈለ';

  @override
  String staffPayApprovedOf(int count, int all) {
    return 'ከ$all $count';
  }

  @override
  String get staffPayIncomeTax => 'የገቢ ግብር';

  @override
  String get staffPayPension => 'ጡረታ';

  @override
  String get staffPayGymPension => 'የጂሙ የጡረታ ድርሻ';

  @override
  String staffPayGymAdds(String amount) {
    return 'ጂሙ ለጡረታቸው $amount ይጨምራል።';
  }

  @override
  String payslipGymAdds(String amount) {
    return 'ጂሙ ለጡረታዎ $amount ይጨምራል።';
  }

  @override
  String get staffPayPreparing => 'በዝግጅት ላይ';

  @override
  String get staffPayWaiting => 'ማጽደቅ በመጠበቅ ላይ';

  @override
  String get staffPayApproved => 'የጸደቀ';

  @override
  String get staffPayNotSet => 'ደመወዝ ያልተወሰነላቸው';

  @override
  String get staffPayNotSetHelp => 'የእያንዳንዱ ሰው ደመወዝ በሰራተኞች ፓነል ላይ ይወሰናል።';

  @override
  String staffPayToDecide(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count መወሰን ያለባቸው',
      one: '1 መወሰን ያለበት',
    );
    return '$_temp0';
  }

  @override
  String staffPayClockOuts(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count መታየት ያለባቸው መውጫዎች',
      one: '1 መታየት ያለበት መውጫ',
    );
    return '$_temp0';
  }

  @override
  String get staffPayOverAThird => 'ከሲሶ በላይ ተቀንሷል';

  @override
  String staffPaySalaryExpense(String amount) {
    return 'የደመወዝ ወጪ፦ $amount';
  }

  @override
  String staffPayToDecideLong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count የታሰቡ ማስተካከያዎች ገና ስላልተወሰኑ አይቆጠሩም።',
      one: '1 የታሰበ ማስተካከያ ገና ስላልተወሰነ አይቆጠርም።',
    );
    return '$_temp0';
  }

  @override
  String staffPayClockOutsLong(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count መውጫዎች ገና መታየት ስላለባቸው ሰዓቶቹ ሊቀየሩ ይችላሉ።',
      one: '1 መውጫ ገና መታየት ስላለበት ሰዓቶቹ ሊቀየሩ ይችላሉ።',
    );
    return '$_temp0';
  }

  @override
  String get staffPayOverAThirdLong =>
      'ጂሙ ከደመወዙ ከሲሶ በላይ እየቀነሰ ነው። ይህ የሰውየውን የጽሑፍ ስምምነት ይፈልጋል።';

  @override
  String staffPaySalaryExpenseLong(String amount) {
    return 'በዚህ ወር የተመዘገቡ የደመወዝ ወጪዎች በስማቸው $amount አላቸው። ሁለት ጊዜ እንዳይከፈሉ ያረጋግጡ።';
  }

  @override
  String get staffPayNothing => 'ለዚህ ወር የሚከፈል ነገር የለም።';

  @override
  String get staffPayTooMuchOff =>
      'የሚቀነሰው ከደመወዙ ይበልጣል። የተወሰነውን በሰራተኞች ፓነል ላይ ለቀጣዩ ወር ያቆዩ።';

  @override
  String get staffPaySuggested => 'የታሰቡ፣ የማይቆጠሩ';

  @override
  String get staffPaySuggestedHelp => 'ደመወዙ ከመጽደቁ በፊት በሰራተኞች ፓነል ላይ ይወስኑባቸው።';

  @override
  String get staffPayLeftOut => 'የተተወ';

  @override
  String get staffPayDecideAgain => 'ተቀይሯል፦ እንደገና ይወስኑ';

  @override
  String staffPaySentBy(String name, String when) {
    return 'የላከው $name፣ $when';
  }

  @override
  String staffPayApprovedBy(String name, String when) {
    return 'ያጸደቀው $name፣ $when';
  }

  @override
  String staffPayPaidOn(String date) {
    return 'የተከፈለበት ቀን $date';
  }

  @override
  String get staffPayAgreed => 'በጽሑፍ ተስማምተዋል';

  @override
  String staffPayApproveTitle(String name, String month) {
    return 'የ$nameን የ$month ደመወዝ አጽድቅ';
  }

  @override
  String get staffPayApproveBody =>
      'ይህ መጠኖቹን ይቆልፋል፣ ከዚያም መከፈል ይችላሉ። በወሩ ውስጥ ከዚህ በኋላ የሚቀየር ነገር በሚቀጥለው ወር ማስተካከያ ሆኖ ይቀርባል።';

  @override
  String get staffPayApproveEarly =>
      'ይህ ወር አላለቀም። ማጽደቅ መጠኖቹን አሁን ይቆልፋል፤ ከዚህ በኋላ የሚቀየር ነገር በሚቀጥለው ወር ማስተካከያ ሆኖ ይቀርባል።';

  @override
  String staffPayApproveDone(String amount, String name) {
    return 'ጸድቋል፦ $amount ለ$name።';
  }

  @override
  String get staffPayMarkPaid => 'እንደተከፈለ ምልክት አድርግ';

  @override
  String staffPayMarkTitle(String name, String month) {
    return 'የ$nameን የ$month ደመወዝ ክፈል';
  }

  @override
  String staffPayMarkBody(String amount) {
    return 'የሚከፈል $amount። ያለ ስማቸው እንደ መላው ጂሙ የደመወዝ ወጪ ይመዘገባል። ገንዘቡ ከዚህ አይላክም።';
  }

  @override
  String get staffPayMarkNothing =>
      'የሚከፈል ቀሪ የለም፦ የደመወዝ ቅድሚያ ሁሉንም ወስዶታል። ያለ ወጪ እንደተከፈለ ምልክት ብቻ ይደረግበታል።';

  @override
  String staffPayMarkDone(String amount, String name) {
    return 'እንደተከፈለ ምልክት ተደርጓል፦ $amount ለ$name።';
  }

  @override
  String get staffPayHow => 'እንዴት ከፈሉ';

  @override
  String staffPayPerMonth(String amount) {
    return 'በወር $amount';
  }

  @override
  String staffPayPerHour(String amount) {
    return 'በሰዓት $amount';
  }

  @override
  String get staffPaySessionsOnly => 'ለክፍለ ጊዜዎች ብቻ';

  @override
  String get staffPayNotPaidHere => 'እዚህ አይከፈለውም';

  @override
  String get payLineSalary => 'ደመወዝ';

  @override
  String get payLineHours => 'የተሰሩ ሰዓቶች';

  @override
  String get payLineSessions => 'የግል ስልጠና ክፍለ ጊዜዎች';

  @override
  String get payLineExtraHours => 'ተጨማሪ ሰዓት';

  @override
  String get payLineCarried => 'ባለፈው ወር ላይ የተደረጉ ለውጦች';

  @override
  String get payLineAllowance => 'አበል';

  @override
  String get payLineAddition => 'ጭማሪ';

  @override
  String get payLineMissed => 'ያልመጣባቸው ፈረቃዎች';

  @override
  String get payLineLate => 'ያረፈደበት ወይም ቀድሞ የወጣበት';

  @override
  String get payLineUnpaid => 'ያለ ክፍያ ፈቃድ';

  @override
  String get payLineRepeatingDeduction => 'በየወሩ የሚደጋገም ቅነሳ';

  @override
  String get payLineDeduction => 'ቅነሳ';

  @override
  String get payLineAdvance => 'የተመለሰ የደመወዝ ቅድሚያ';

  @override
  String payFromDays(int days, int all) {
    return 'ከወሩ $all ቀናት $days';
  }

  @override
  String payFromHours(String time, String amount) {
    return '$time፣ በሰዓት $amount';
  }

  @override
  String payFromSessions(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ክፍለ ጊዜዎች',
      one: '1 ክፍለ ጊዜ',
      zero: 'እስካሁን ምንም አልተመዘገበም',
    );
    return '$_temp0';
  }

  @override
  String payFromExtra(String time, int percent) {
    return 'ከፈረቃቸው ውጪ $time፣ በአንድ ሰዓት ክፍያ $percent%';
  }

  @override
  String payFromMissed(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ፈረቃዎች፣ $time',
      one: '1 ፈረቃ፣ $time',
    );
    return '$_temp0';
  }

  @override
  String payFromLate(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ጊዜ፣ በድምሩ $time',
      one: '1 ጊዜ፣ $time',
    );
    return '$_temp0';
  }

  @override
  String payFromUnpaid(int count, String time) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ቀን፣ $time',
      one: '1 ቀን፣ $time',
    );
    return '$_temp0';
  }

  @override
  String payFromAdvance(String amount) {
    return 'ሳይመለስ የቀረው $amount ነበር';
  }

  @override
  String payFromTax(String amount) {
    return 'በ$amount ላይ';
  }

  @override
  String payFromPension(int percent, String amount) {
    return 'የ$amount $percent%';
  }

  @override
  String payFromUntaxed(String amount) {
    return '$amount ግብር የማይከፈልበት';
  }

  @override
  String payChangeSessions(String change) {
    return 'ክፍለ ጊዜዎች $change';
  }

  @override
  String payChangeWorked(String change) {
    return 'የተሰሩ ሰዓቶች $change';
  }

  @override
  String payChangeExtra(String change) {
    return 'ተጨማሪ ሰዓት $change';
  }

  @override
  String payChangeMissed(String change) {
    return 'ያልመጣባቸው ፈረቃዎች $change';
  }

  @override
  String payChangeLate(String change) {
    return 'ያረፈደበት ወይም ቀድሞ የወጣበት $change';
  }

  @override
  String payChangeUnpaid(String change) {
    return 'ያለ ክፍያ ፈቃድ $change';
  }

  @override
  String get payAccountTitle => 'የባንክ ሂሳብ';

  @override
  String get payAccountBody => 'ጂሙ በባንክ ዝውውር ሲከፍል ደመወዝዎ የሚላክበት።';

  @override
  String get payAccountInUse => 'ደመወዝ የሚገባበት';

  @override
  String get payAccountNone => 'እስካሁን የለም';

  @override
  String get payAccountWaiting => 'የባለቤት ማረጋገጫ በመጠበቅ ላይ';

  @override
  String payAccountRefusedFor(String reason) {
    return 'ያልተፈቀደ፦ $reason';
  }

  @override
  String get payAccountEnter => 'ሂሳብ አስገባ';

  @override
  String get payAccountChange => 'ሂሳብ ቀይር';

  @override
  String get payAccountRemove => 'ሂሳብ አስወግድ';

  @override
  String get payAccountRemoveTitle => 'ይህ ሂሳብ ይወገድ?';

  @override
  String get payAccountRemoveBody => 'ደመወዝዎ ከእንግዲህ ወደዚህ አይላክም። ሌላ ማስገባት ይችላሉ።';

  @override
  String get payAccountRemoved => 'ተወግዷል።';

  @override
  String get payAccountSheetTitle => 'ደመወዝዎ የሚላክበት ሂሳብ';

  @override
  String get payAccountSheetBody =>
      'ደመወዝ ከመላኩ በፊት ባለቤት ያረጋግጠዋል። እስከዚያ ድረስ በቀድሞው ይሰራል።';

  @override
  String get payAccountSheetOwner => 'ከአሁን ጀምሮ በቀድሞው ምትክ ይህ ይሰራበታል።';

  @override
  String get payAccountBank => 'ባንክ';

  @override
  String get payAccountOtherBank => 'የባንኩ ስም';

  @override
  String get payAccountHolder => 'በሂሳቡ ላይ ያለ ስም';

  @override
  String get payAccountHolderHelp => 'ባንኩ ዘንድ እንዳለው፤ አለበለዚያ ዝውውሩ ሊመለስ ይችላል።';

  @override
  String get payAccountNumber => 'የሂሳብ ቁጥር';

  @override
  String get payAccountNumberAgain => 'የሂሳብ ቁጥር እንደገና';

  @override
  String get payAccountNotTheSame => 'ሁለቱ ቁጥሮች አንድ አይደሉም።';

  @override
  String get payAccountSaved => 'ተቀምጧል። ባለቤት እስኪያረጋግጠው ይጠብቃል።';

  @override
  String get payAccountsTitle => 'የሚረጋገጡ የባንክ ሂሳቦች';

  @override
  String get payAccountsOpen => 'የባንክ ሂሳቦቹን ክፈት';

  @override
  String payAccountsWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count የሚረጋገጡ የባንክ ሂሳቦች',
      one: '1 የሚረጋገጥ የባንክ ሂሳብ',
    );
    return '$_temp0';
  }

  @override
  String get payAccountsNone => 'ማረጋገጫዎን የሚጠብቅ የባንክ ሂሳብ የለም።';

  @override
  String payAccountEnteredBy(String name, String when) {
    return 'ያስገባው $name፣ $when';
  }

  @override
  String get payAccountNow => 'አሁን የሚላከው';

  @override
  String payAccountConfirmTitle(String name) {
    return 'የ$name ደመወዝ ወደዚህ ሂሳብ ይላክ?';
  }

  @override
  String payAccountAt(String number, String bank, String holder) {
    return '$number በ$bank፣ በ$holder ስም።';
  }

  @override
  String payAccountInstead(String account) {
    return 'አሁን የሚላከው፦ $account';
  }

  @override
  String get payAccountAsk => 'እነሱ እንዳስገቡት እርግጠኛ ካልሆኑ ራስዎ ይጠይቋቸው።';

  @override
  String payAccountConfirmed(String name) {
    return 'ተረጋግጧል። የ$name ደመወዝ ከአሁን ጀምሮ ወደዚህ ይላካል።';
  }

  @override
  String payAccountRefuseTitle(String name) {
    return 'የ$name ሂሳብ ውድቅ ይደረግ?';
  }

  @override
  String get payAccountRefuseBody =>
      'መልዕክት ይደርሳቸዋል፣ ምክንያቱንም በ«የእኔ ደመወዝ» ስር ያነባሉ። በስራ ላይ ያለው ሂሳብ ይቆያል።';

  @override
  String get payAccountRefuseHelp => 'ለምሳሌ፦ ስሙ የእነሱ አይደለም';

  @override
  String get payAccountRefusedDone => 'ውድቅ ተደርጓል።';

  @override
  String get payAccountChanged =>
      'ይህ ሂሳብ ከዚያ ወዲህ ስለተቀየረ ወይም ምላሽ ስላገኘ እየጠበቀ አይደለም። እንደገና ይመልከቱ።';

  @override
  String get close => 'ዝጋ';

  @override
  String get planTitle => 'ዕቅድዎ';

  @override
  String daysLeftWord(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ቀናት ቀርተዋል',
      one: 'ቀን ቀርቷል',
    );
    return '$_temp0';
  }

  @override
  String daysLeftPausedWord(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ቀናት ቀርተዋል፣ ቆሟል',
      one: 'ቀን ቀርቷል፣ ቆሟል',
    );
    return '$_temp0';
  }

  @override
  String daysToGoWord(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ቀናት ይቀራሉ',
      one: 'ቀን ይቀራል',
    );
    return '$_temp0';
  }

  @override
  String daysLeftOf(int left, int total) {
    return 'ከ$total ቀናት $left ቀርተዋል';
  }

  @override
  String get statusEndsSoon => 'በቅርቡ ያበቃል';

  @override
  String backOnDay(String date) {
    return 'በ$date ይመለሳሉ';
  }

  @override
  String get backEarly => 'ቀደም ብዬ ተመልሻለሁ';

  @override
  String frozenForDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'ለ$days ቀናት ቆሟል',
      one: 'ለ1 ቀን ቆሟል',
    );
    return '$_temp0';
  }

  @override
  String get endsWord => 'ያበቃል';

  @override
  String fromTo(String from, String to) {
    return 'ከ$from እስከ $to';
  }

  @override
  String visitsThisWeek(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'በዚህ ሳምንት $count ጊዜ መጥተዋል',
      zero: 'በዚህ ሳምንት ገና አልመጡም',
    );
    return '$_temp0';
  }

  @override
  String visitsInMonth(int count, String month) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'ጉብኝቶች\nበ$month',
      one: 'ጉብኝት\nበ$month',
    );
    return '$_temp0';
  }

  @override
  String get visitsDialHint => 'ባለቀለሙ ምልክቶች የመጡባቸው ቀናት ናቸው።';

  @override
  String visitsInMonthLabel(int count, String month) {
    return 'በ$month $count ጉብኝቶች';
  }

  @override
  String visitDeniedFor(String reason) {
    return 'አልገቡም። $reason';
  }

  @override
  String get qrShowAtDesk => 'ይህን በእንግዳ መቀበያው ያሳዩ';

  @override
  String get qrSecondsLeft => 'አዲስ ኮድ እስኪመጣ የቀሩ ሰከንዶች';

  @override
  String get qrNoScreenshots => 'ስክሪንሾት አይሰራም';

  @override
  String nextClassTitle(String name, String time) {
    return '$name፣ $time';
  }

  @override
  String measureNow(String measure, String value) {
    return '$measure፣ $value';
  }

  @override
  String goalToGo(String amount) {
    return 'ለግብዎ $amount ይቀራል';
  }

  @override
  String classesNext(String name, String when) {
    return 'ቀጣይ፦ $name፣ $when';
  }

  @override
  String get planStarted => 'የጀመረበት';

  @override
  String get planStarts => 'የሚጀምረው';

  @override
  String get planVisits => 'ጉብኝቶች';

  @override
  String get freezeShort => 'አቁም';

  @override
  String notificationsNew(int count) {
    return 'ማሳወቂያዎች፣ $count አዲስ';
  }

  @override
  String get planBranches => 'ቅርንጫፎች';

  @override
  String fromTogether(String first, String second) {
    return '$first፣ $second';
  }

  @override
  String get invoiceWord => 'የክፍያ መጠየቂያ';

  @override
  String perDay(String price) {
    return '$price በቀን';
  }

  @override
  String get classGiveUpShort => 'ልቀቅ';

  @override
  String get classesNoneOnDay => 'በዚህ ቀን ስልጠና የለም።';

  @override
  String get plansNone => 'በመተግበሪያው የሚገዛ ዕቅድ የለም። በእንግዳ መቀበያው ይጠይቁ።';

  @override
  String get classLeaveShort => 'ውጣ';

  @override
  String get trainingLeftWord => 'ለመያዝ የቀሩ';

  @override
  String get trainingDates => 'ቀናት';

  @override
  String get languageSwitchTo => 'ወደ እንግሊዝኛ ቀይር';

  @override
  String get resendSeconds => 'እንደገና ለመላክ የቀሩ ሰከንዶች';

  @override
  String get resendHint => 'መልዕክቱ ትንሽ ሊዘገይ ይችላል';

  @override
  String onboardingPage(int page, int count) {
    return 'ገጽ $page ከ$count';
  }

  @override
  String progressLess(String amount, String date) {
    return 'ከ$date ጀምሮ $amount ቀንሷል';
  }

  @override
  String progressMoreSince(String amount, String date) {
    return 'ከ$date ጀምሮ $amount ጨምሯል';
  }

  @override
  String progressSame(String date) {
    return 'ከ$date ጀምሮ አልተለወጠም';
  }

  @override
  String progressGoalLine(String target) {
    return 'ግብ $target';
  }

  @override
  String progressGoalLineBy(String target, String date) {
    return 'ግብ $target እስከ $date';
  }

  @override
  String get progressBmiWord => 'BMI';

  @override
  String progressAtHeight(String height) {
    return 'በ$height ቁመት';
  }

  @override
  String clockSince(String time) {
    return 'ከ$time ጀምሮ';
  }

  @override
  String get deskOtherDay => 'ሌላ ቀን';

  @override
  String numbersTurnedAway(int count) {
    return '$count ተመልሰዋል';
  }

  @override
  String numbersNewCount(int count) {
    return '$count አዲስ';
  }

  @override
  String get leadsToFollowUp => 'ዛሬ የሚደውሉላቸው';

  @override
  String get requestsYours => 'ጥያቄዎችዎ';

  @override
  String get leaveLeftTitle => 'የቀረ የዓመት ዕረፍት';

  @override
  String leaveLeftUntil(int left, int allowed, String day) {
    return 'ከ$allowed ቀናት $left፣ እስከ $day';
  }

  @override
  String clockLeftToday(String time) {
    return 'ከዛሬው ፈረቃ $time ይቀራል';
  }

  @override
  String memberUntil(String plan, String day) {
    return '$plan · እስከ $day';
  }

  @override
  String get memberJoined => 'አባል የሆኑት';

  @override
  String get memberHomeBranch => 'ዋና ቅርንጫፍ';

  @override
  String get cashShouldHold => 'በመሳቢያዎ መኖር ያለበት';

  @override
  String whatDueOn(String what, String date) {
    return '$what፣ እስከ $date';
  }

  @override
  String whatOverdue(String what) {
    return '$what፣ የመክፈያ ጊዜው ያለፈ';
  }

  @override
  String whatWasDue(String what, String date) {
    return '$what፣ የመክፈያ ቀኑ $date ነበር';
  }

  @override
  String whatDueToday(String what) {
    return '$what፣ ዛሬ የሚከፈል';
  }

  @override
  String paymentDueOn(String date) {
    return 'ያልተከፈለ ክፍያ፣ እስከ $date';
  }
}
