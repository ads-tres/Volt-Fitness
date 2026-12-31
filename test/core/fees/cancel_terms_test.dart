import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/errors/failure.dart';
import 'package:gym_mobile/core/fees/cancel_terms.dart';
import 'package:gym_mobile/core/fees/missed_fees.dart';
import 'package:gym_mobile/core/money/money.dart';
import 'package:gym_mobile/core/time/date_text.dart';
import 'package:gym_mobile/core/time/gym_time.dart';
import 'package:gym_mobile/l10n/app_localizations_en.dart';
import 'package:intl/date_symbol_data_local.dart';

/// What members read about cancelling and not coming (ADR 0087).
void main() {
  setUpAll(initializeDateFormatting);

  const late = Money(5000, 'ETB');
  const noShow = Money(10000, 'ETB');
  final until = GymTime.parse('2026-10-14T16:00:00+03:00');
  CancelTerms terms({Money? lateCancel, Money? noShow}) => CancelTerms(
    AppLocalizationsEn(),
    const DateText(languageCode: 'en', calendar: CalendarSystem.gregorian),
    (lateCancel: lateCancel, noShow: noShow),
  );

  /// The time's space is a narrow one.
  String plain(String? text) => text!.replaceAll('\u202f', ' ');

  test('while it is free: until when, and what it costs later', () {
    expect(
      plain(terms(lateCancel: late, noShow: noShow).freeUntil(until)),
      'Free to cancel until Wed, Oct 14, 4:00 PM. After that it costs 50.00 ETB. Not coming costs 100.00 ETB.',
    );
    expect(plain(terms().freeUntil(until)), 'Free to cancel until Wed, Oct 14, 4:00 PM.');
    expect(
      plain(terms(noShow: noShow).freeUntil(until)),
      'Free to cancel until Wed, Oct 14, 4:00 PM. Not coming costs 100.00 ETB.',
    );
  });

  test('once it is too late: what it costs now, or that only the gym can cancel', () {
    // What it costs now is what counts, not the fee in general.
    expect(terms(lateCancel: late).tooLate(const Money(3000, 'ETB')), 'Cancelling now costs 30.00 ETB.');
    expect(
      terms(noShow: noShow).tooLate(null),
      "It is too late to cancel in the app. Call the gym if you can't come. Not coming costs 100.00 ETB.",
    );
  });

  test('before booking: something too late already, and something with no time yet', () {
    expect(terms(lateCancel: late).onceBooked(), 'Once booked, cancelling costs 50.00 ETB.');
    expect(terms().onceBooked(), "Once booked, it can't be cancelled in the app.");
    expect(
      terms(lateCancel: late, noShow: noShow).inGeneral(),
      'Cancelling late costs 50.00 ETB. Not coming costs 100.00 ETB.',
    );
    expect(terms(noShow: noShow).inGeneral(), 'Not coming costs 100.00 ETB.');
    expect(terms().inGeneral(), isNull);
  });

  test('reads the fees, null or left out for none', () {
    expect(
      missedFeesFromJson({
        'late_cancel_fee': {'amount_minor': 5000, 'currency': 'ETB', 'formatted': '50.00 ETB'},
        'no_show_fee': null,
      }),
      (lateCancel: late, noShow: null),
    );
    expect(missedFeesFromJson({}), noMissedFees);
  });

  test('only a refusal about the fee asks for one', () {
    expect(asksForFee(const ValidationFailure(fieldErrors: {'fee': ['Cancelling now costs 50.00 ETB.']})), isTrue);
    expect(asksForFee(const ValidationFailure(fieldErrors: {'class_booking': ['Call the gym.']})), isFalse);
    expect(asksForFee(const NetworkFailure()), isFalse);
    expect(asksForFee(null), isFalse);
  });
}
