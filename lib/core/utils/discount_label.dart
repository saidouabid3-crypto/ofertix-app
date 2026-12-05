/// Shows a coupon discount exactly as the API wrote it, unless the value
/// is plainly a percent and is missing the sign.
class DiscountLabel {
  DiscountLabel._();

  static final RegExp _plainPercent = RegExp(r'^\d{1,3}$');

  static String format(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return '';
    if (text.contains('%')) return text;
    if (!_plainPercent.hasMatch(text)) return text;
    final value = int.tryParse(text);
    if (value == null || value <= 0 || value > 100) return text;
    return '$text%';
  }
}
