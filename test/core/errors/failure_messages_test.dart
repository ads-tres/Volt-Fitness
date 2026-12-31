import 'package:flutter_test/flutter_test.dart';
import 'package:gym_mobile/core/errors/failure.dart';
import 'package:gym_mobile/core/errors/failure_messages.dart';
import 'package:gym_mobile/l10n/app_localizations_en.dart';

void main() {
  final l10n = AppLocalizationsEn();

  test('a paused gym shows the API\'s own words, or ours when it sent none', () {
    const paused = ForbiddenFailure(code: 'GYM_PAUSED', message: 'Demo Gym is paused. Ask at the gym.');
    expect(failureMessage(l10n, paused), 'Demo Gym is paused. Ask at the gym.');
    expect(failureMessage(l10n, const ForbiddenFailure(code: 'GYM_PAUSED')), 'This gym is paused for now.');
    expect(isGymPaused(paused), isTrue);
  });

  test('any other 403 is still "no access"', () {
    expect(failureMessage(l10n, const ForbiddenFailure(message: 'This action is unauthorized.')), "You don't have access to this.");
    expect(isGymPaused(const ForbiddenFailure()), isFalse);
    expect(isGymPaused(const NetworkFailure()), isFalse);
  });

  test('what the gym does not have, or has no more room for, is told in the API\'s words', () {
    const missing = ForbiddenFailure(code: 'NOT_IN_PACKAGE', message: "This gym doesn't offer this in the app.");
    const full = ForbiddenFailure(code: 'PACKAGE_LIMIT', message: 'No more can be added.');
    expect(failureMessage(l10n, missing), "This gym doesn't offer this in the app.");
    expect(failureMessage(l10n, full), 'No more can be added.');
    expect(failureMessage(l10n, const ForbiddenFailure(code: 'NOT_IN_PACKAGE')), "You don't have access to this.");
    expect((isNotInPackage(missing), isNotInPackage(full)), (true, false));
  });

  test('a gym closed for good shows the API\'s words, or ours', () {
    const closed = ForbiddenFailure(code: 'GYM_CLOSED', message: 'Demo Gym has left the platform.');
    expect(failureMessage(l10n, closed), 'Demo Gym has left the platform.');
    expect(failureMessage(l10n, const ForbiddenFailure(code: 'GYM_CLOSED')), 'This gym has left the app.');
    expect(isGymClosed(closed), isTrue);
    expect(isGymPaused(closed), isFalse);
  });
}
