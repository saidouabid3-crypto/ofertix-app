import 'package:flutter/foundation.dart';

import '../core/security/link_validator.dart';
import '../core/security/safe_url_launcher.dart';
import 'api_service.dart';

class AffiliateService {
  AffiliateService._();

  static final AffiliateService instance = AffiliateService._();

  /// Open product — tracks the click, creates affiliate link if available,
  /// then launches externally. Falls back to direct launch if backend fails.
  Future<void> openProduct({
    required String url,
    required String productId,
    String countryCode = 'es',
    String store = '',
  }) async {
    final normalized = _normalize(url);
    debugPrint(
      '[AffiliateService] openProduct id=$productId '
      'rawUrl=${url.isNotEmpty ? "present" : "EMPTY"} '
      'normalized=${normalized.isNotEmpty ? "ok" : "EMPTY"}',
    );

    if (normalized.isEmpty) {
      debugPrint('[AffiliateService] No valid URL — aborting');
      throw Exception('no_url');
    }

    String finalUrl = normalized;
    try {
      await ApiService.instance.trackClick(productId: productId, store: store);
      final affiliateUrl = await ApiService.instance.createAffiliateLink(
        productId: productId,
        originalUrl: normalized,
        store: store,
      );
      if (affiliateUrl != null && LinkValidator.isSafeHttpUrl(affiliateUrl)) {
        finalUrl = affiliateUrl.trim();
        debugPrint('[AffiliateService] Using backend affiliate URL');
      } else {
        debugPrint(
          '[AffiliateService] No affiliate URL from backend — using original',
        );
      }
    } catch (e) {
      debugPrint('[AffiliateService] Backend error, using original URL: $e');
    }

    await _launch(finalUrl);
  }

  /// Static API for backward compat.
  static Future<void> openProductStatic({
    required String productId,
    required String originalUrl,
    required String store,
  }) async {
    final normalized = _normalize(originalUrl);
    if (normalized.isEmpty) return;

    String finalUrl = normalized;
    try {
      await ApiService.instance.trackClick(productId: productId, store: store);
      final affiliateUrl = await ApiService.instance.createAffiliateLink(
        productId: productId,
        originalUrl: normalized,
        store: store,
      );
      if (affiliateUrl != null && LinkValidator.isSafeHttpUrl(affiliateUrl)) {
        finalUrl = affiliateUrl.trim();
      }
    } catch (_) {}

    await _launch(finalUrl);
  }

  static Future<void> open(String url) async {
    final normalized = _normalize(url);
    if (normalized.isEmpty) return;
    await _launch(normalized);
  }

  /// Normalize URL: add https:// if scheme is missing.
  static String _normalize(String raw) {
    var url = raw.trim();
    if (url.isEmpty) return '';
    if (url.startsWith('www.')) url = 'https://$url';
    if (!url.startsWith('http://') &&
        !url.startsWith('https://') &&
        url.contains('.')) {
      url = 'https://$url';
    }
    return LinkValidator.isSafeHttpUrl(url) ? url : '';
  }

  /// Launch URL externally. Does NOT use canLaunchUrl guard because on
  /// Android 11+ that requires explicit `<queries>` entries which may not
  /// cover all redirect chains. We launch directly and catch failures.
  static Future<void> _launch(String url) async {
    final normalized = _normalize(url);
    if (normalized.isEmpty) {
      debugPrint('[AffiliateService] _launch: empty URL after normalize');
      return;
    }
    debugPrint('[AffiliateService] Launching safe link');
    final launched = await SafeUrlLauncher.open(normalized);
    if (!launched) {
      debugPrint('[AffiliateService] Could not open link');
      throw Exception('launch_failed');
    }
  }
}
