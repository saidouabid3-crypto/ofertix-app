import 'dart:async';

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../core/errors/error_handler.dart';
import '../../models/home_feed.dart';
import '../../models/product.dart';
import '../../models/local_store_model.dart';
import '../../services/home_feed_service.dart';
import '../../services/local_engine_service.dart';
import '../../services/settings_service.dart';
import 'home_repository.dart';

typedef HomeFeedLoader =
    Future<({HomeFeed feed, bool fromCache})> Function(
      String country,
      void Function(HomeFeed) onCached,
    );

class HomeProvider extends ChangeNotifier {
  final HomeFeedService _homeFeedService = HomeFeedService.instance;
  final HomeFeedLoader _feed;
  final Future<List<Product>> Function(String) _fallback;
  final Future<List<LocalStoreModel>> Function(String) _stores;
  final Future<Position?> Function() _position;
  int _revision = 0;
  bool _disposed = false;
  String? _shownCountry;

  HomeProvider({
    HomeFeedLoader? feed,
    Future<List<Product>> Function(String)? fallback,
    Future<List<LocalStoreModel>> Function(String)? stores,
    Future<Position?> Function()? position,
  }) : _feed =
           feed ??
           ((country, onCached) => HomeFeedService.instance.getHomeFeed(
             countryCode: country,
             onCached: onCached,
           )),
       _fallback =
           fallback ??
           ((country) =>
               HomeRepository().getProducts(countryCode: country).first),
       _stores =
           stores ??
           ((country) => LocalEngineService.instance.getFeaturedStores(
             countryCode: country,
           )),
       _position = position ?? _loadUserLocation;

  HomeFeed homeFeed = HomeFeed.empty();
  List<Product> products = [];
  List<Product> hotProducts = [];
  List<Product> featuredProducts = [];
  List<Product> globalOnlineProducts = [];
  List<Product> nearbyProducts = [];
  List<LocalStoreModel> localStores = [];
  // Discovery sections (Batch 14A)
  List<Product> forYouToday = [];
  List<Product> verifiedDeals = [];
  List<Product> freshArrivals = [];

  Position? userPosition;
  bool isLoading = true;
  String? errorMessage;

  int userPoints = 0;

  /// Shows an already parsed feed. Does not touch the network.
  void showFeed(HomeFeed feed) {
    homeFeed = feed;
    products = _dedupe([
      ...feed.heroDeals,
      ...feed.hotDeals,
      ...feed.globalOnline,
      ...feed.topRated,
      ...feed.bestSellers,
      ...feed.under10,
      ...feed.under25,
      ...feed.recentlyAdded,
      ...feed.surpriseDeals,
      ...feed.recommended,
      ...feed.products,
    ]);
    _buildDisplaySections();
    isLoading = false;
    errorMessage = null;
  }

  void markProductSeen(Product product) {
    _homeFeedService.markSeen(product.id);
  }

  Future<void> initialize({String? countryCode, bool isRefresh = false}) async {
    if (_disposed) return;
    final revision = ++_revision;
    if (isRefresh) _homeFeedService.rotateVariant();
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final country =
          countryCode ?? await SettingsService.instance.getCountry();
      if (!_isCurrent(revision)) return;

      if (_shownCountry != null && _shownCountry != country) {
        showFeed(HomeFeed.empty());
        isLoading = true;
        nearbyProducts = [];
        localStores = [];
      }
      _shownCountry = country;
      unawaited(_loadOptionalSections(country, revision));

      final response = await _feed(country, (cached) {
        if (!_isCurrent(revision)) return;
        showFeed(cached);
        nearbyProducts = _filterNearbyProducts(products);
        errorMessage = 'home.feedSaved';
        notifyListeners();
      }).timeout(const Duration(seconds: 11));
      if (!_isCurrent(revision)) return;
      showFeed(response.feed);
      nearbyProducts = _filterNearbyProducts(products);
      if (response.fromCache) {
        errorMessage = 'home.offlineCache';
      } else {
        for (final p in [...homeFeed.heroDeals, ...homeFeed.forYouToday]) {
          _homeFeedService.markSeen(p.id);
        }
      }
    } catch (error) {
      if (!_isCurrent(revision)) return;
      errorMessage = ErrorHandler.message(error);
      final country = _shownCountry;
      if (country != null) {
        try {
          final fallback = await _fallback(
            country,
          ).timeout(const Duration(seconds: 4));
          if (!_isCurrent(revision)) return;
          if (fallback.isNotEmpty) {
            homeFeed = HomeFeed.empty();
            products = _dedupe(fallback);
            _buildFallbackDisplaySections(products);
            nearbyProducts = _filterNearbyProducts(products);
            errorMessage = null;
          }
        } catch (_) {
          // Keep the last good feed and its retry affordance.
        }
      }
    } finally {
      if (_isCurrent(revision)) {
        isLoading = false;
        notifyListeners();
      }
    }
  }

  bool _isCurrent(int revision) => !_disposed && _revision == revision;

  Future<void> _loadOptionalSections(String country, int revision) async {
    final stores = () async {
      try {
        final next = await _stores(country).timeout(const Duration(seconds: 6));
        if (!_isCurrent(revision)) return;
        localStores = next;
        notifyListeners();
      } catch (_) {}
    }();
    final location = () async {
      try {
        final next = await _position().timeout(const Duration(seconds: 3));
        if (!_isCurrent(revision)) return;
        userPosition = next;
        nearbyProducts = _filterNearbyProducts(products);
        notifyListeners();
      } catch (_) {}
    }();
    await Future.wait([stores, location]);
  }

  static Future<Position?> _loadUserLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) return null;
    final permission = await Geolocator.checkPermission();
    // Home does not request location on startup; Geo Alerts owns that choice.
    if (permission != LocationPermission.always &&
        permission != LocationPermission.whileInUse) {
      return null;
    }
    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.medium,
        timeLimit: Duration(seconds: 3),
      ),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _revision++;
    super.dispose();
  }

  List<Product> _filterNearbyProducts(List<Product> allProducts) {
    final position = userPosition;
    if (position == null) return [];
    return allProducts.where((product) {
      if (product.isOnline || product.lat == 0.0 || product.lng == 0.0) {
        return false;
      }
      final distance = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        product.lat,
        product.lng,
      );
      return distance <= 20000;
    }).toList();
  }

  double? getDistance(Product product) {
    final position = userPosition;
    if (position == null || product.lat == 0.0 || product.lng == 0.0) {
      return null;
    }
    final meters = Geolocator.distanceBetween(
      position.latitude,
      position.longitude,
      product.lat,
      product.lng,
    );
    return meters / 1000;
  }

  List<Product> get onlineProducts => globalOnlineProducts;
  List<Product> get localProducts =>
      products.where((product) => !product.isOnline).toList();
  List<HomeFacet> get stores => homeFeed.stores;
  List<HomeFacet> get categories => homeFeed.categories;

  List<Product> _dedupe(List<Product> items) {
    final seen = <String>{};
    final out = <Product>[];
    for (final item in items) {
      final key = item.fingerprint.isNotEmpty ? item.fingerprint : item.id;
      if (seen.add(key)) out.add(item);
    }
    return out;
  }

  void _buildDisplaySections() {
    final used = <String>{};
    hotProducts = _takeUnique(
      homeFeed.hotDeals.isNotEmpty
          ? homeFeed.hotDeals
          : products.where((p) => p.isHot || p.isTrending),
      used,
      8,
    );
    forYouToday = _takeUnique(homeFeed.forYouToday, used, 8);
    verifiedDeals = _takeUnique(homeFeed.verifiedDeals, used, 8);
    freshArrivals = _takeUnique(homeFeed.freshArrivals, used, 8);
    globalOnlineProducts = _takeUnique(
      homeFeed.globalOnline.isNotEmpty
          ? homeFeed.globalOnline
          : products.where((product) => product.isOnline),
      used,
      8,
    );
    featuredProducts = _takeUnique(
      [...homeFeed.topRated, ...homeFeed.bestSellers, ...homeFeed.trendingNow],
      used,
      8,
    );
    if (featuredProducts.isEmpty) {
      featuredProducts = _takeUnique(
        products.where((p) => p.featured || p.sponsored),
        used,
        8,
      );
    }
  }

  void _buildFallbackDisplaySections(List<Product> fallback) {
    final used = <String>{};
    hotProducts = _takeUnique(
      fallback.where((p) => p.isHot || p.isTrending),
      used,
      8,
    );
    forYouToday = [];
    verifiedDeals = [];
    freshArrivals = [];
    globalOnlineProducts = _takeUnique(
      fallback.where((product) => product.isOnline),
      used,
      8,
    );
    featuredProducts = _takeUnique(
      fallback.where((p) => p.featured || p.sponsored),
      used,
      8,
    );
  }

  List<Product> _takeUnique(
    Iterable<Product> items,
    Set<String> used,
    int limit,
  ) {
    final out = <Product>[];
    for (final item in items) {
      final keys = _identityKeys(item);
      if (keys.any(used.contains)) continue;
      used.addAll(keys);
      out.add(item);
      if (out.length >= limit) break;
    }
    return out;
  }

  List<String> _identityKeys(Product item) {
    final keys = <String>[];
    void add(String prefix, String value) {
      final text = value.trim().toLowerCase();
      if (text.isNotEmpty) keys.add('$prefix:$text');
    }

    add('id', item.id);
    add('url', _canonicalUrl(item.affiliateUrl));
    add('fp', item.fingerprint);
    return keys.toSet().toList();
  }

  String _canonicalUrl(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return '';
    final uri = Uri.tryParse(text);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      return text.toLowerCase();
    }
    final cleanQuery = Map<String, String>.from(uri.queryParameters)
      ..removeWhere((key, _) => key.toLowerCase().startsWith('utm_'));
    return uri
        .replace(
          scheme: uri.scheme.toLowerCase(),
          host: uri.host.toLowerCase(),
          query: cleanQuery.isEmpty
              ? ''
              : Uri(queryParameters: cleanQuery).query,
          fragment: '',
        )
        .toString()
        .replaceFirst(RegExp(r'/$'), '');
  }
}
