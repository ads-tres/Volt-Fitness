import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/tokens.dart';
import '../../../../core/money/money.dart';
import '../../../../core/money/payment_methods.dart';
import '../../../../core/time/date_text.dart';
import '../../../../core/time/local_date.dart';
import '../../../../l10n/app_localizations.dart';
import '../../scan/presentation/check_in_result.dart';
import '../../shifts/presentation/shift_text.dart';
import '../domain/staff_pay.dart';

/// "November 2026". Pay goes by the months of the Gregorian calendar.
String payMonthText(LocalDate month, String languageCode) => DateFormat.yMMMM(languageCode).format(month.toDateTime());

/// "8,000.00 ETB a month".
String payTermsText(AppLocalizations l10n, PayTerms terms, String languageCode) => switch (terms) {
  (basis: PayBasis.monthly, :final rate?) => l10n.staffPayPerMonth(rate.format(languageCode)),
  (basis: PayBasis.hourly, :final rate?) => l10n.staffPayPerHour(rate.format(languageCode)),
  (basis: PayBasis.monthly, rate: null) => l10n.payLineSalary,
  (basis: PayBasis.hourly, rate: null) => l10n.payLineHours,
  (basis: PayBasis.sessions, rate: _) => l10n.staffPaySessionsOnly,
  (basis: PayBasis.none, rate: _) => l10n.staffPayNotPaidHere,
};

/// Where the pay stands, or null for a status the app doesn't know.
(String, Color)? payStatusText(AppLocalizations l10n, PayStatus status) => switch (status) {
  PayStatus.preparing => (l10n.staffPayPreparing, AppColors.textSecondary),
  PayStatus.waiting => (l10n.staffPayWaiting, offlineColor),
  PayStatus.approved => (l10n.staffPayApproved, AppColors.ink),
  PayStatus.paid => (l10n.staffPayPaid, CheckInResultView.letInColor),
  PayStatus.unknown => null,
};

/// What to look at before approving, in a few words each.
List<String> payToLookAt(AppLocalizations l10n, PersonPay pay, String languageCode) => [
  if (pay.toDecide > 0) l10n.staffPayToDecide(pay.toDecide),
  if (pay.clockOutsToCheck > 0) l10n.staffPayClockOuts(pay.clockOutsToCheck),
  if (pay.needsAgreement) l10n.staffPayOverAThird,
  if (pay.salaryExpenses case final amount?) l10n.staffPaySalaryExpense(amount.format(languageCode)),
];

/// The same, each saying what it means.
List<String> payWarnings(AppLocalizations l10n, PersonPay pay, String languageCode) => [
  if (pay.toDecide > 0) l10n.staffPayToDecideLong(pay.toDecide),
  if (pay.clockOutsToCheck > 0) l10n.staffPayClockOutsLong(pay.clockOutsToCheck),
  if (pay.needsAgreement) l10n.staffPayOverAThirdLong,
  if (pay.salaryExpenses case final amount?) l10n.staffPaySalaryExpenseLong(amount.format(languageCode)),
];

/// Why it can't be approved as it is.
String payBlockText(AppLocalizations l10n, PayBlock block) => switch (block) {
  PayBlock.nothing => l10n.staffPayNothing,
  PayBlock.tooMuchTakenOff => l10n.staffPayTooMuchOff,
};

/// "Paid on Dec 1, 2026 · Bank transfer · FT26335XYZ".
String paidHowText(AppLocalizations l10n, DateText dates, PaidHow paid) => [
  l10n.staffPayPaidOn(dates.date(paid.on)),
  if (paid.method case final method?) paymentMethodName(l10n, method),
  ?paid.reference,
].join(' · ');

/// "Demo Owner, Dec 2, 2026, 10:00 AM", said by [text].
String payStepText(String Function(String name, String when) text, DateText dates, PayStep step) =>
    text(step.by, '${dates.date(LocalDate.of(step.at.toLocal()))}, ${dates.time(step.at)}');

/// What a line is for. An allowance or an amount typed by hand goes by its
/// own name; a kind from a newer API as it comes.
String payLineName(AppLocalizations l10n, PayLine line) => switch ((line.kind, line.note)) {
  ('allowance' || 'repeating_deduction' || 'addition' || 'deduction', final name?) => name,
  (final kind, _) => payKindName(l10n, kind),
};

String payKindName(AppLocalizations l10n, String kind) => switch (kind) {
  'salary' => l10n.payLineSalary,
  'hours' => l10n.payLineHours,
  'sessions' => l10n.payLineSessions,
  'extra_hours' => l10n.payLineExtraHours,
  'carried' => l10n.payLineCarried,
  'allowance' => l10n.payLineAllowance,
  'addition' => l10n.payLineAddition,
  'missed' => l10n.payLineMissed,
  'late' => l10n.payLineLate,
  'unpaid' => l10n.payLineUnpaid,
  'repeating_deduction' => l10n.payLineRepeatingDeduction,
  'deduction' => l10n.payLineDeduction,
  'advance' => l10n.payLineAdvance,
  'income_tax' => l10n.staffPayIncomeTax,
  'pension' => l10n.staffPayPension,
  _ => kind.replaceAll('_', ' '),
};

/// The note of a line that doesn't already go by it.
String? payLineNote(PayLine line) =>
    const {'allowance', 'repeating_deduction', 'addition', 'deduction'}.contains(line.kind) ? null : line.note;

/// What an amount comes from, such as "2 shifts, 16 h", or null when there is
/// nothing to add to its name. Amounts are in [currency].
String? payLineFrom(
  AppLocalizations l10n,
  String kind,
  PayDetails details, {
  required String currency,
  required String languageCode,
}) {
  String time(String name) => durationText(l10n, details.number(name));
  String money(String name) => Money(details.number(name), currency).format(languageCode);
  final (days, ofDays) = (details.number('days'), details.number('of_days'));
  final partOfMonth = days == ofDays ? null : l10n.payFromDays(days, ofDays);
  return switch (kind) {
    'salary' => partOfMonth,
    'hours' => l10n.payFromHours(time('minutes'), money('rate_minor')),
    'sessions' => l10n.payFromSessions(details.number('sessions')),
    'extra_hours' => l10n.payFromExtra(time('minutes'), details.number('percent')),
    'missed' => l10n.payFromMissed(details.number('shifts'), time('minutes')),
    'late' => l10n.payFromLate(details.number('times'), time('minutes')),
    'unpaid' => l10n.payFromUnpaid(days, time('minutes')),
    'carried' => _changes(l10n, details, languageCode),
    'advance' => l10n.payFromAdvance(money('left_minor')),
    'income_tax' => l10n.payFromTax(money('on_minor')),
    'pension' => l10n.payFromPension(details.number('percent'), money('on_minor')),
    'allowance' => switch ([
      ?partOfMonth,
      if (details.number('untaxed_minor') > 0) l10n.payFromUntaxed(money('untaxed_minor')),
    ]) {
      [] => null,
      final parts => parts.join(' · '),
    },
    _ => null,
  };
}

/// What changed in the month before since its pay was approved: "November
/// 2026: sessions +2, missed shifts −8 h".
String? _changes(AppLocalizations l10n, PayDetails details, String languageCode) {
  String signed(int change, String size) => '${change < 0 ? '−' : '+'}$size';
  final sessions = details.number('sessions');
  final changes = [
    if (sessions != 0) l10n.payChangeSessions(signed(sessions, '${sessions.abs()}')),
    for (final (name, text) in [
      ('worked_minutes', l10n.payChangeWorked),
      ('extra_minutes', l10n.payChangeExtra),
      ('missed_minutes', l10n.payChangeMissed),
      ('late_minutes', l10n.payChangeLate),
      ('unpaid_minutes', l10n.payChangeUnpaid),
    ])
      if (details.number(name) case final minutes when minutes != 0)
        text(signed(minutes, durationText(l10n, minutes.abs()))),
  ].join(', ');
  final month = details.month == null ? null : payMonthText(details.month!, languageCode);
  return switch ((month, changes)) {
    (null, '') => null,
    (final month?, '') => month,
    (null, final changes) => changes,
    (final month?, final changes) => '$month: $changes',
  };
}

/// "1000123456789 at Awash Bank, in the name of Hana Girma."
String payAccountText(AppLocalizations l10n, PayAccount account) =>
    l10n.payAccountAt(account.number, account.bankName, account.holderName);
