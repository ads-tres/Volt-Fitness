import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../network/json.dart';

/// An amount as the API sends it: whole minor units (santim for ETB) and an
/// ISO currency. Never a floating-point number, so totals never drift.
@immutable
final class Money {
  const Money(this.amountMinor, this.currency);

  factory Money.fromJson(Map<String, dynamic> json) =>
      Money(json.field<int>('amount_minor'), json.field<String>('currency'));

  final int amountMinor;
  final String currency;

  /// "1500.00", as the API takes amounts.
  String get asSent => '${amountMinor ~/ 100}.${(amountMinor % 100).toString().padLeft(2, '0')}';

  /// "1,500 ETB", or "1,500 ብር" in Amharic, with the santim only when there
  /// are some: "1,500.50 ETB".
  String format(String languageCode) => '${number(languageCode)} ${unit(languageCode)}';

  /// "1,500" or "1,500.50", for showing the unit apart.
  String number(String languageCode) {
    final minor = amountMinor.abs();
    final whole = NumberFormat.decimalPattern(languageCode).format(minor ~/ 100);
    final cents = minor % 100;
    return '${amountMinor < 0 ? '-' : ''}$whole${cents == 0 ? '' : '.${cents.toString().padLeft(2, '0')}'}';
  }

  /// "ETB", or "ብር" in Amharic.
  String unit(String languageCode) => currency == 'ETB' && languageCode == 'am' ? 'ብር' : currency;

  @override
  bool operator ==(Object other) => other is Money && other.amountMinor == amountMinor && other.currency == currency;

  @override
  int get hashCode => Object.hash(amountMinor, currency);

  @override
  String toString() => format('en');
}
