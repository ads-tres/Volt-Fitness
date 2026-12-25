import '../../l10n/app_localizations.dart';

/// How a receipt names the way the member paid: at the desk, online
/// through Chapa, or before the gym joined the platform (`brought_in`, from
/// its import of members). `plan_change` is no new money: it moved from one
/// plan to another when the member changed (the API's ADR 0078).
String paymentMethodName(AppLocalizations l10n, String method) => switch (method) {
  'cash' => l10n.paymentMethodCash,
  'telebirr' => l10n.paymentMethodTelebirr,
  'cbe_birr' => l10n.paymentMethodCbeBirr,
  'bank_transfer' => l10n.paymentMethodBankTransfer,
  'chapa' => l10n.paymentMethodChapa,
  'brought_in' => l10n.paymentMethodBroughtIn,
  'plan_change' => l10n.paymentMethodMoved,
  _ => method,
};
