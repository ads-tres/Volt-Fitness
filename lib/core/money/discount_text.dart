import 'money.dart';

/// A discount as the API writes it, "15%" or an amount such as "200", as
/// people read it: "15%" or "200.00 ETB".
String discountText(String discount, String languageCode) {
  final typed = discount.trim();
  if (typed.endsWith('%')) return typed;
  final minor = ((double.tryParse(typed.replaceAll(',', '')) ?? 0) * 100).round();
  return Money(minor, 'ETB').format(languageCode);
}
