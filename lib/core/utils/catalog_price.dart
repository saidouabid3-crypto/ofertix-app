import 'price_utils.dart';

/// Reads a catalog amount exactly as the API sent it.
///
/// A price is scaled only when the same response marks the unit (`cents`,
/// `minor`, or a `*Cents` field used because the major-unit field is absent).
/// A large number such as `59900` EUR is kept. Guessing that it is cents
/// would invent a different price.
class CatalogPrice {
  final double amount;
  final String currency;

  const CatalogPrice({required this.amount, required this.currency});

  static const zero = CatalogPrice(amount: 0, currency: '');

  /// ISO 4217 currencies that have no minor unit.
  static const zeroDecimal = <String>{
    'JPY',
    'KRW',
    'VND',
    'CLP',
    'PYG',
    'XAF',
    'XOF',
    'UGX',
    'RWF',
    'DJF',
    'GNF',
    'KMF',
    'VUV',
    'XPF',
  };

  /// ISO 4217 currencies whose minor unit is 1/1000.
  static const threeDecimal = <String>{
    'BHD',
    'IQD',
    'JOD',
    'KWD',
    'OMR',
    'TND',
  };

  static int minorExponent(String? currency) {
    final code = PriceUtils.canonicalCurrency(currency ?? '');
    if (code == null) return 2;
    if (zeroDecimal.contains(code)) return 0;
    if (threeDecimal.contains(code)) return 3;
    return 2;
  }

  /// Product-level unit marker. Unknown words are ignored.
  static Object? unitHint(Map<String, dynamic> map) {
    if (map['pricesInCents'] == true ||
        map['priceInCents'] == true ||
        map['amountInCents'] == true) {
      return 'cents';
    }
    if (map['pricesInMinorUnits'] == true ||
        map['amountInMinorUnits'] == true) {
      return 'minor';
    }
    for (final key in [
      'priceUnit',
      'price_unit',
      'amountUnit',
      'amount_unit',
    ]) {
      final value = map[key];
      if (value == null) continue;
      final text = value.toString().trim();
      if (text.isNotEmpty) return text;
    }
    return null;
  }

  static CatalogPrice read(
    dynamic value, {
    String fallbackCurrency = '',
    Object? unit,
  }) {
    if (value is Map) {
      final nestedCurrency =
          PriceUtils.canonicalCurrency(
            (value['currency'] ?? value['currencyCode'] ?? '').toString(),
          ) ??
          PriceUtils.canonicalCurrency(fallbackCurrency) ??
          '';
      final nestedUnit =
          value['unit'] ?? value['priceUnit'] ?? value['price_unit'] ?? unit;
      final major =
          value['amount'] ?? value['value'] ?? value['price'] ?? value['major'];
      if (_present(major)) {
        return _finish(major, nestedCurrency, nestedUnit);
      }
      final minor = value['minor'] ?? value['cents'];
      if (_present(minor)) {
        return _finish(minor, nestedCurrency, nestedUnit ?? 'minor');
      }
      return CatalogPrice(amount: 0, currency: nestedCurrency);
    }
    final currency = PriceUtils.canonicalCurrency(fallbackCurrency) ?? '';
    return _finish(value, currency, unit);
  }

  static double? parseNumber(dynamic value) {
    if (value == null || value is bool) return null;
    if (value is num) {
      final number = value.toDouble();
      return number.isFinite ? number : null;
    }
    if (value is String) return parseDecimal(value);
    return null;
  }

  /// Accepts `1.234,50`, `1,234.50`, and a single decimal separator.
  ///
  /// One separator is a decimal mark. A repeated separator is a thousands
  /// separator. The app does not guess that `1.234` means one thousand,
  /// because that same shape is a normal decimal.
  static double? parseDecimal(String input) {
    var raw = input.trim();
    if (raw.isEmpty) return null;
    raw = raw.replaceAll(RegExp(r'US\$', caseSensitive: false), '');
    raw = raw.replaceAll(RegExp(r'[€$£¥]'), '');
    raw = raw.replaceAll(
      RegExp(r'\b(EUR|USD|GBP|JPY|MAD|DZD|EURO|EUROS)\b', caseSensitive: false),
      '',
    );
    raw = raw.replaceAll('%', '');
    raw = raw.replaceAll(RegExp(r'\s+'), '');
    if (raw.isEmpty) return null;

    final negative = raw.startsWith('-');
    if (negative || raw.startsWith('+')) raw = raw.substring(1);
    if (raw.isEmpty) return null;

    final commas = ','.allMatches(raw).length;
    final dots = '.'.allMatches(raw).length;
    String normalized;
    if (commas > 0 && dots > 0) {
      final decimalIsComma = raw.lastIndexOf(',') > raw.lastIndexOf('.');
      final decimal = decimalIsComma ? ',' : '.';
      final thousands = decimalIsComma ? '.' : ',';
      normalized = raw.replaceAll(thousands, '').replaceAll(decimal, '.');
    } else if (commas > 1) {
      normalized = raw.replaceAll(',', '');
    } else if (dots > 1) {
      normalized = raw.replaceAll('.', '');
    } else {
      normalized = raw.replaceAll(',', '.');
    }

    final parsed = double.tryParse(negative ? '-$normalized' : normalized);
    if (parsed == null || !parsed.isFinite) return null;
    return parsed;
  }

  /// Percent supported by the two amounts.
  ///
  /// Returns 0 when either currency is missing, the currencies differ, the
  /// current price is missing, or the old price is not higher. The API's own
  /// discount field is not used here, so a badge cannot claim a cut the
  /// prices do not support.
  static int discountPercent({
    required double oldAmount,
    required double newAmount,
    required String oldCurrency,
    required String newCurrency,
  }) {
    final oldCode = PriceUtils.canonicalCurrency(oldCurrency);
    final newCode = PriceUtils.canonicalCurrency(newCurrency);
    if (oldCode == null || newCode == null || oldCode != newCode) return 0;
    if (newAmount <= 0 || oldAmount <= newAmount) return 0;
    final ratio = ((oldAmount - newAmount) / oldAmount) * 100;
    if (!ratio.isFinite) return 0;
    final rounded = ratio.round();
    if (rounded <= 0 || rounded > 100) return 0;
    return rounded;
  }

  static double applyUnit(double amount, Object? unit, String currency) {
    if (!amount.isFinite) return 0;
    final text = unit?.toString().trim().toLowerCase() ?? '';
    if (text.isEmpty) return amount;
    const major = {'major', 'major_unit', 'standard', 'whole', 'unit'};
    if (major.contains(text)) return amount;
    const cents = {'cent', 'cents'};
    const minor = {'minor', 'minor_unit', 'minor_units', 'subunit', 'subunits'};
    final exponent = minorExponent(currency);
    double scaled;
    if (cents.contains(text)) {
      if (exponent != 2) return amount;
      scaled = amount / 100;
    } else if (minor.contains(text)) {
      if (exponent <= 0) return amount;
      var divisor = 1.0;
      for (var i = 0; i < exponent; i++) {
        divisor *= 10;
      }
      scaled = amount / divisor;
    } else {
      return amount;
    }
    return scaled.isFinite ? scaled : amount;
  }

  static bool _present(dynamic value) {
    if (value == null) return false;
    if (value is String && value.trim().isEmpty) return false;
    return true;
  }

  static CatalogPrice _finish(dynamic raw, String currency, Object? unit) {
    final number = parseNumber(raw);
    if (number == null) return CatalogPrice(amount: 0, currency: currency);
    return CatalogPrice(
      amount: applyUnit(number, unit, currency),
      currency: currency,
    );
  }
}
