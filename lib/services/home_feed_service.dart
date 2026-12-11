import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/api_endpoints.dart';
import '../models/home_feed.dart';
import '../models/product.dart';
import 'api_service.dart';
import 'country_service.dart';
import 'feed_cache.dart';

class HomeFeedService {
  HomeFeedService._();
  static final HomeFeedService instance = HomeFeedService._();

  final ApiService _api = ApiService.instance;

  static const String _seenKey = 'ofertix_seen_products_v1';
  static const int _maxSeen = 80;
  static const int _maxSeenParam = 50;

  // In-session seen product IDs — persisted via SharedPreferences across restarts
  final List<String> _seenIds = [];
  bool _seenLoaded = false;

  // Variant cycles on pull-to-refresh; initialized to random 0-9 on first run
  int _variantIndex = Random().nextInt(10);

  /// Called by HomeProvider before re-fetching on pull-to-refresh.
  void rotateVariant() {
    _variantIndex = (_variantIndex + 1) % 10;
  }

  String _sessionVariant() => _variantIndex.toString();

  Future<void> _ensureSeenLoaded() async {
    if (_seenLoaded) return;
    _seenLoaded = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getStringList(_seenKey) ?? [];
      for (final id in stored.take(_maxSeen)) {
        if (!_seenIds.contains(id)) _seenIds.add(id);
      }
    } catch (_) {}
  }

  void markSeen(String productId) {
    if (productId.isEmpty || _seenIds.contains(productId)) return;
    _seenIds.add(productId);
    if (_seenIds.length > _maxSeen) _seenIds.removeAt(0);
    _persistSeen();
  }

  void _persistSeen() {
    SharedPreferences.getInstance()
        .then((prefs) {
          prefs.setStringList(_seenKey, List<String>.from(_seenIds));
        })
        .catchError((_) {});
  }

  Future<String> _country([String countryCode = 'auto']) async {
    if (countryCode == 'auto' || countryCode == 'global') {
      return CountryService.instance.getCurrentCountry();
    }
    return countryCode;
  }

  int _requestSequence = 0;
  final Map<String, int> _latestRequest = {};

  Future<({HomeFeed feed, bool fromCache})> getHomeFeed({
    String countryCode = 'auto',
    String? userId,
    void Function(HomeFeed)? onCached,
  }) async {
    await _ensureSeenLoaded();
    final country = await _country(countryCode);
    final revision = ++_requestSequence;
    _latestRequest[country] = revision;
    final cached = await _readSavedFeed(country);
    if (cached != null) onCached?.call(cached);
    final variant = _sessionVariant();

    // Send the most recently seen IDs (last _maxSeenParam, capped)
    final recentSeen = _seenIds.length > _maxSeenParam
        ? _seenIds.sublist(_seenIds.length - _maxSeenParam)
        : List<String>.from(_seenIds);
    final seenParam = recentSeen.isNotEmpty ? recentSeen.join(',') : null;

    try {
      final response = await _api.get(
        ApiEndpoints.homeFeedForCountry(
          country: country,
          limit: 40,
          userId: userId,
          variant: variant,
          seenIds: seenParam,
        ),
        timeout: const Duration(seconds: 8),
      );
      if (response is Map &&
          (response['products'] is List || response['sections'] is Map)) {
        final payload = _marketPayload(
          Map<String, dynamic>.from(response),
          country,
        );
        final feed = HomeFeed.fromMap(payload);
        if (_latestRequest[country] == revision) {
          try {
            await FeedCache.instance
                .save(country, payload)
                .timeout(const Duration(milliseconds: 400));
          } catch (_) {
            // A storage failure must not discard a good online feed.
          }
        }
        return (feed: feed, fromCache: false);
      }
      throw const FormatException('Invalid catalog response');
    } catch (_) {
      if (cached != null) return (feed: cached, fromCache: true);
      rethrow;
    }
  }

  Map<String, dynamic> _marketPayload(
    Map<String, dynamic> payload,
    String market,
  ) {
    final returned = payload['country']?.toString().trim().toLowerCase();
    if (returned != null && returned.isNotEmpty && returned != market) {
      throw const FormatException('Mismatched market in home feed');
    }
    return {...payload, 'country': market};
  }

  Future<HomeFeed?> _readSavedFeed(String country) async {
    try {
      final cached = await FeedCache.instance
          .read(country)
          .timeout(const Duration(milliseconds: 500));
      return cached == null
          ? null
          : HomeFeed.fromMap(_marketPayload(cached, country));
    } catch (_) {
      return null;
    }
  }

  Future<ProductDetailAi?> getProductDetailAi(
    Product product, {
    String countryCode = 'auto',
  }) async {
    final country = await _country(countryCode);
    try {
      final response = await _api.get(
        ApiEndpoints.productDetailForCountry(product.id, country),
      );
      if (response is Map && response['ok'] != false) {
        return ProductDetailAi.fromMap(
          Map<String, dynamic>.from(response),
          product,
        );
      }
    } catch (_) {}
    return null;
  }

  Future<void> trackProductView(Product product) async {
    markSeen(product.id);
    try {
      await _api.post(
        ApiEndpoints.eventProductView,
        body: {
          'productId': product.id,
          'store': product.store,
          'category': product.categoryGroup,
        },
      );
    } catch (_) {}
  }

  Future<void> trackOfferClick(Product product) async {
    markSeen(product.id);
    try {
      await _api.post(
        ApiEndpoints.eventOfferClick,
        body: {
          'productId': product.id,
          'store': product.store,
          'category': product.categoryGroup,
        },
      );
    } catch (_) {}
  }

  Future<void> reportProduct(Product product, String reason) async {
    try {
      await _api.post(
        ApiEndpoints.eventReportProduct,
        body: {
          'productId': product.id,
          'reason': reason,
          'store': product.store,
        },
      );
    } catch (_) {}
  }
}
