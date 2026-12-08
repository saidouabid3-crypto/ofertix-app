import 'package:flutter/widgets.dart';

/// Formats a real catalog price. Never invents a currency.
class PriceUtils {
  PriceUtils._();

  static bool usesCommaDecimal(String? languageCode) {
    switch ((languageCode ?? '').toLowerCase().split(RegExp('[-_]')).first) {
      case 'es':
      case 'fr':
      case 'ar':
      case 'de':
      case 'it':
      case 'pt':
        return true;
      default:
        return false;
    }
  }

  /// [monthlySuffix] is a localized string such as `/mes`. It is appended
  /// only when [monthly] is true and the caller already knows the API said so.
  static String formatPrice(
    double price,
    String currency, {
    String? languageCode,
    bool monthly = false,
    String monthlySuffix = '',
  }) {
    if (!price.isFinite || price <= 0) return '';
    final code = canonicalCurrency(currency);
    if (code == null) return '';

    final lang = (languageCode ?? '').toLowerCase().split(RegExp('[-_]')).first;
    final comma = usesCommaDecimal(lang);
    final digits = code == 'JPY' ? 0 : 2;
    final number = _number(price, digits, comma);
    final money = _withCurrency(number, code, lang);
    if (!monthly || monthlySuffix.isEmpty) return ltr(money);
    return ltr('$money$monthlySuffix');
  }

  /// Price for a card or a product page.
  ///
  /// Uses [formatPrice] when [currency] is a real code. When the API sent an
  /// amount and no currency, the amount is still shown and no symbol is added.
  static String formatListed(
    double price,
    String currency, {
    String? languageCode,
    bool monthly = false,
    String monthlySuffix = '',
  }) {
    final formatted = formatPrice(
      price,
      currency,
      languageCode: languageCode,
      monthly: monthly,
      monthlySuffix: monthlySuffix,
    );
    if (formatted.isNotEmpty) return formatted;
    if (!price.isFinite || price <= 0) return '';
    final number = formatAmount(price, languageCode: languageCode);
    if (number.isEmpty) return '';
    if (!monthly || monthlySuffix.isEmpty) return ltr(number);
    return ltr('$number$monthlySuffix');
  }

  /// Grouped amount with no currency symbol.
  static String formatAmount(
    double price, {
    String? languageCode,
    int digits = 2,
  }) {
    if (!price.isFinite || price <= 0) return '';
    final lang = (languageCode ?? '').toLowerCase().split(RegExp('[-_]')).first;
    return _number(price, digits, usesCommaDecimal(lang));
  }

  /// Keeps the amount and the currency together inside Arabic text.
  ///
  /// An LTR isolate is stronger than a mark: the trailing `US$` stays on the
  /// amount instead of being reordered out of the line.
  static String ltr(String value) {
    if (value.isEmpty) return value;
    return '\u2066$value\u2069';
  }

  /// `US$`, `$`, and `USD` are the same currency. Anything else must be ISO.
  static String? canonicalCurrency(String currency) {
    final compact = currency.trim().toUpperCase().replaceAll(
      RegExp(r'\s+'),
      '',
    );
    if (compact.isEmpty || compact == 'NULL' || compact == 'GLOBAL') {
      return null;
    }
    const aliases = <String, String>{
      r'US$': 'USD',
      r'$': 'USD',
      'US': 'USD',
      '€': 'EUR',
      'EURO': 'EUR',
      '£': 'GBP',
      '¥': 'JPY',
    };
    final code = aliases[compact] ?? compact;
    if (RegExp(r'^[A-Z]{3}$').hasMatch(code)) return code;
    return null;
  }

  static Widget ltrText(
    String value, {
    TextStyle? style,
    int? maxLines,
    TextOverflow? overflow,
  }) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Text(value, style: style, maxLines: maxLines, overflow: overflow),
    );
  }

  static String _number(double price, int digits, bool comma) {
    final fixed = price.toStringAsFixed(digits);
    final parts = fixed.split('.');
    final grouped = _groupThousands(parts[0], comma ? '.' : ',');
    if (digits == 0 || parts.length < 2) return grouped;
    return comma ? '$grouped,${parts[1]}' : '$grouped.${parts[1]}';
  }

  static String _groupThousands(String whole, String separator) {
    final negative = whole.startsWith('-');
    final digits = negative ? whole.substring(1) : whole;
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(separator);
      buffer.write(digits[i]);
    }
    final grouped = buffer.toString();
    return negative ? '-$grouped' : grouped;
  }

  static String _withCurrency(String number, String code, String language) {
    switch (code) {
      case 'EUR':
        return language == 'en' ? '€$number' : '$number €';
      case 'USD':
        return language == 'en' || language.isEmpty
            ? '\$$number'
            : '$number US\$';
      case 'GBP':
        return language == 'en' || language.isEmpty ? '£$number' : '$number £';
      case 'JPY':
        return language == 'en' || language.isEmpty ? '¥$number' : '$number ¥';
      case 'MAD':
      case 'DZD':
        return '$number $code';
      default:
        return '$number $code';
    }
  }
}
