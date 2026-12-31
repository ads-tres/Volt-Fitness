import 'package:material_ui/material_ui.dart';

import '../errors/failure.dart';
import '../localization/l10n.dart';
import '../money/money.dart';
import '../time/date_text.dart';
import '../time/gym_time.dart';
import '../../l10n/app_localizations.dart';
import 'missed_fees.dart';

/// Says until when something booked can be cancelled free, and what
/// cancelling later and not coming cost. Members read it before they book
/// and after.
final class CancelTerms {
  const CancelTerms(this._l10n, this._dates, this._fees);

  final AppLocalizations _l10n;
  final DateText _dates;
  final MissedFees _fees;

  /// While it is free: until when, and what it costs after that.
  String freeUntil(GymTime until) => _say([
    _l10n.cancelFreeUntil(_dates.weekdayDate(until.date), _dates.time(until.wallClock)),
    if (_fees.lateCancel case final fee?) _l10n.cancelAfterThatCosts(_money(fee)),
  ]);

  /// Before booking something that is too late to cancel free already.
  String onceBooked() => _say([
    switch (_fees.lateCancel) {
      final fee? => _l10n.cancelOnceBookedCosts(_money(fee)),
      null => _l10n.cancelNotOnceBooked,
    },
  ]);

  /// Booked, and too late to cancel free: [feeNow] is what it costs, or null
  /// when only the gym can cancel it.
  String tooLate(Money? feeNow) => _say([
    switch (feeNow) {
      final fee? => _l10n.cancelNowCosts(_money(fee)),
      null => _l10n.cancelTooLate,
    },
  ]);

  /// Before the time is chosen, so before anyone knows until when it is
  /// free. Null when nothing costs anything.
  String? inGeneral() => _fees == noMissedFees
      ? null
      : _say([if (_fees.lateCancel case final fee?) _l10n.cancelLateCosts(_money(fee))]);

  String _say(List<String> sentences) =>
      [...sentences, if (_fees.noShow case final fee?) _l10n.notComingCosts(_money(fee))].join(' ');

  String _money(Money money) => money.format(_dates.languageCode);
}

/// Whether the API wants the member to agree to a fee first, or to another
/// one than they agreed to: it got too late, or the gym changed it, while
/// they looked.
bool asksForFee(Failure? failure) => failure is ValidationFailure && failure.fieldErrors.containsKey('fee');

/// Asks the member whether to cancel [what] they booked. With [fee], it is
/// too late to be free: they agree to that amount or keep it.
Future<bool> askToCancelBooked(
  BuildContext context, {
  required String title,
  required String what,
  required String confirmLabel,
  Money? fee,
}) async {
  final l10n = context.l10n;
  final amount = fee?.format(Localizations.localeOf(context).languageCode);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      scrollable: true,
      title: Text(title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(what),
          if (amount != null) ...[
            const SizedBox(height: 12),
            Text(l10n.cancelAgreeToFee(amount), key: const Key('cancel-fee')),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text(l10n.sessionKeep)),
        TextButton(
          key: const Key('confirm-cancel'),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(amount == null ? confirmLabel : l10n.cancelForFee(amount)),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}
