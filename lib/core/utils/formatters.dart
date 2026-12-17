import 'package:intl/intl.dart';
import '../../features/listings/domain/property.dart';

String formatMoney(PropertyPrice price) {
  final (amount, period) = formatMoneyParts(price);
  return '$amount$period';
}

/// The amount ("UGX 1,500,000") and its period suffix (" / month"), so the
/// two can be styled differently.
(String, String) formatMoneyParts(PropertyPrice price) {
  final amount = NumberFormat.decimalPattern(
    'en_UG',
  ).format(price.amount.round());
  final suffix = switch (price.period) {
    'month' => ' / month',
    'week' => ' / week',
    'night' => ' / night',
    _ => '',
  };
  return ('${price.currency} $amount', suffix);
}

/// Short price for tight spaces such as map pins: "1.8M", "650M", "950K".
String formatMoneyShort(PropertyPrice price) {
  final value = price.amount;
  String trim(double v) {
    final text = v >= 100 ? v.round().toString() : v.toStringAsFixed(1);
    return text.endsWith('.0') ? text.substring(0, text.length - 2) : text;
  }

  final prefix = price.currency == 'USD' ? r'$' : '';
  if (value >= 1e9) return '$prefix${trim(value / 1e9)}B';
  if (value >= 1e6) return '$prefix${trim(value / 1e6)}M';
  if (value >= 1e3) return '$prefix${trim(value / 1e3)}K';
  return '$prefix${value.round()}';
}

String titleCase(String value) => value
    .split('_')
    .map(
      (part) =>
          part.isEmpty ? part : '${part[0].toUpperCase()}${part.substring(1)}',
    )
    .join(' ');

String purposeLabel(String purpose) => switch (purpose) {
      'sale' => 'For sale',
      'short_stay' => 'Short stay',
      _ => 'For rent',
    };
