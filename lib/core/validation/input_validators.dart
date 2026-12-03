import '../security/link_validator.dart';

/// Shared form checks so screens and tests use the same rules.
class InputValidators {
  InputValidators._();

  static final RegExp _email = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static bool isEmail(String value) => _email.hasMatch(value.trim());

  static bool isPassword(String value) => value.length >= 6;

  /// Null when the draft can be submitted.
  static String? couponDraft({
    required String title,
    required String code,
    required String store,
    String sourceUrl = '',
  }) {
    if (title.trim().length < 3) {
      return 'Add a title with at least 3 characters.';
    }
    final cleanCode = code.trim();
    if (cleanCode.length < 2 || cleanCode.length > 40) {
      return 'Enter a coupon code between 2 and 40 characters.';
    }
    if (store.trim().isEmpty) return 'Enter the store name.';
    final link = sourceUrl.trim();
    if (link.isNotEmpty && !LinkValidator.isSafeHttpUrl(link)) {
      return 'Coupon link must be a valid http or https URL.';
    }
    return null;
  }

  /// Null when the price is a positive amount. Accepts "12,50" and "12.50".
  static double? positivePrice(String raw) {
    final normalized = raw.trim().replaceAll(' ', '').replaceAll(',', '.');
    if (normalized.isEmpty) return null;
    final value = double.tryParse(normalized);
    if (value == null || value <= 0 || value > 1000000) return null;
    return value;
  }
}
