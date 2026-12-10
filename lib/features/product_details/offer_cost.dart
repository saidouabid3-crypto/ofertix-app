/// Euro amounts for a manual comparison. Keep arithmetic in integer cents.
abstract final class OfferCost {
  static int? listedCents(double amount) {
    if (!amount.isFinite || amount <= 0 || amount > 1000000) return null;
    final scaled = amount * 100;
    final cents = scaled.round();
    return (scaled - cents).abs() < 0.000001 && cents > 0 ? cents : null;
  }

  /// Decimal entry only: no grouping, currency symbols, or inferred rounding.
  /// Supports Arabic and Persian numerals as well as common decimal separators.
  static int? parseCents(String input, {bool allowZero = false}) {
    final value = String.fromCharCodes(
      input.trim().runes.map((rune) {
        if (rune >= 0x660 && rune <= 0x669) return 48 + rune - 0x660;
        if (rune >= 0x6f0 && rune <= 0x6f9) return 48 + rune - 0x6f0;
        if (rune == 0x66b || rune == 44) return 46;
        return rune;
      }),
    );
    if (!RegExp(r'^[0-9]{1,7}(\.[0-9]{1,2})?$').hasMatch(value)) return null;
    final parts = value.split('.');
    final cents =
        int.parse(parts.first) * 100 +
        (parts.length == 2 ? int.parse(parts.last.padRight(2, '0')) : 0);
    if (cents > 100000000 || (!allowZero && cents == 0)) return null;
    return cents;
  }
}
