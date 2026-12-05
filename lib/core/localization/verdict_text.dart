import 'package:easy_localization/easy_localization.dart';

/// Turns an API verdict code into a translated label.
///
/// Missing catalog entries must not surface as `ai_deal.watch_price`.
class VerdictText {
  VerdictText._();

  static const Map<String, String> _keys = {
    'buy_now': 'ai_deal.buy_now',
    'wait': 'ai_deal.wait',
    'avoid': 'ai_deal.avoid',
    'fake_discount': 'ai_deal.fake_discount',
    'hidden_gem': 'ai_deal.hidden_gem',
    'watch_price': 'ai_deal.watch_price',
    'better_alternative': 'ai_deal.better_alternative',
    'check_store': 'dealVerdict.checkStore',
    'safe_deal': 'dealVerdict.goodSignals',
    'risky': 'dealVerdict.needsChecking',
  };

  static bool isRawKey(String value) {
    final text = value.trim();
    if (text.isEmpty) return true;
    return text.startsWith('ai_deal.') || text.contains('ai_deal.');
  }

  /// Empty when there is no real translation for [code].
  static String label(String code) {
    final key = _keys[code.trim().toLowerCase()];
    if (key == null) return '';
    final value = key.tr();
    if (value == key || isRawKey(value)) return '';
    return value;
  }
}
