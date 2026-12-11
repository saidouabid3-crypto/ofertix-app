import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../core/config/api_endpoints.dart';
import '../core/search/catalog_search.dart';
import '../models/product.dart';
import 'api_service.dart';

class ProductService {
  static final ProductService instance = ProductService();

  /// Null when startup skipped Firebase. Home must still render the HTTP catalog.
  FirebaseFirestore? get _db {
    if (Firebase.apps.isEmpty) return null;
    return FirebaseFirestore.instance;
  }

  // Avoid repeated reads without serving another market's fallback results.
  final _similarProductsCache = <String, List<Product>>{};

  Stream<List<Product>> getProducts({String countryCode = 'es'}) {
    return Stream.fromFuture(getProductsOnce(countryCode: countryCode));
  }

  Stream<List<Product>> getHotProducts({String countryCode = 'es'}) {
    return getProducts(countryCode: countryCode).map(
      (products) => products.where((p) => p.isHot || p.discount >= 20).toList(),
    );
  }

  Stream<List<Product>> getFeaturedProducts({String countryCode = 'es'}) {
    return getProducts(countryCode: countryCode).map((products) {
      final featured = products.where((p) => p.featured).toList();
      return featured.isNotEmpty ? featured : products;
    });
  }

  Future<List<Product>> searchProducts(
    String query, {
    String countryCode = 'es',
  }) async {
    // Keep authoritative ranking order and avoid a 300-document client scan.
    if (query.trim().isEmpty) return [];
    return _searchBackend(query, countryCode: countryCode);
  }

  Future<List<Product>> getProductsOnce({
    String countryCode = 'es',
    int limit = 300,
  }) async {
    try {
      return await _loadBackendProducts(countryCode: countryCode, limit: limit);
    } catch (_) {
      return _loadFirestoreProducts(countryCode: countryCode, limit: limit);
    }
  }

  Future<List<Product>> _loadBackendProducts({
    required String countryCode,
    required int limit,
  }) async {
    final page = await ApiService.instance.getProductsPage(
      page: 1,
      limit: limit.clamp(1, 40).toInt(),
      countryCode: countryCode,
    );
    final products = page.products
        .where((p) => _isDisplayableProduct(p, country: countryCode))
        .toList();
    products.sort(_sortProducts);
    return products;
  }

  Future<List<Product>> _loadFirestoreProducts({
    required String countryCode,
    required int limit,
  }) async {
    final db = _db;
    if (db == null) return [];
    final snapshot = await db
        .collection('products')
        .where('visibleToUsers', isEqualTo: true)
        .limit(limit.clamp(1, 80).toInt())
        .get();
    final country = countryCode.toLowerCase();

    final products = snapshot.docs
        .where(
          (doc) => Product.acceptsCatalogCurrency(doc.data(), country: country),
        )
        .map((doc) => Product.tryFromMap(doc.data(), doc.id))
        .whereType<Product>()
        .where((p) => _isDisplayableProduct(p, country: country))
        .toList();

    products.sort(_sortProducts);
    return products;
  }

  bool _isDisplayableProduct(Product p, {String? country}) {
    if (p.newPrice <= 0) return false;
    if (p.name.trim().isEmpty) return false;
    final target = (country ?? 'es').trim().toLowerCase();
    if (!p.matchesCatalogMarket(target)) return false;
    if (p.isOnline) return true;
    return p.country.toLowerCase() == target;
  }

  /// The detail route wraps the product. The envelope currency is the
  /// shopper's country, not the price currency, so only the nested product
  /// is parsed.
  static Product? productFromDetailPayload(
    dynamic payload,
    String productId, {
    String? market,
  }) {
    if (payload is! Map) return null;
    final nested = payload['product'];
    if (nested is! Map) return null;
    final data = Map<String, dynamic>.from(nested);
    if (market != null &&
        !Product.acceptsCatalogCurrency(data, country: market))
      return null;
    final id = productId.trim().isNotEmpty
        ? productId.trim()
        : (data['id']?.toString() ?? '');
    return Product.tryFromMap(data, id);
  }

  Future<Product?> getProductById(
    String productId, {
    String countryCode = 'es',
  }) async {
    final id = productId.trim();
    if (id.isEmpty) return null;
    try {
      final response = await ApiService.instance.get(
        ApiEndpoints.productDetailForCountry(id, countryCode),
      );
      final product = productFromDetailPayload(
        response,
        id,
        market: countryCode,
      );
      if (product != null &&
          product.id.isNotEmpty &&
          product.matchesCatalogMarket(countryCode)) {
        return product;
      }
    } catch (_) {}

    final db = _db;
    if (db == null) return null;
    try {
      final doc = await db.collection('products').doc(id).get();
      final data = doc.data();
      if (doc.exists &&
          data != null &&
          Product.acceptsCatalogCurrency(data, country: countryCode)) {
        final product = Product.tryFromMap(data, doc.id);
        if (product?.matchesCatalogMarket(countryCode) == true) return product;
      }
    } catch (_) {}
    return null;
  }

  Future<List<Product>> _searchBackend(
    String query, {
    String countryCode = 'es',
    String? category,
  }) async {
    try {
      final response = await ApiService.instance.post(
        '/api/products/search',
        body: {
          'query': query,
          'country': countryCode,
          if (category != null &&
              category.trim().isNotEmpty &&
              category.trim().toLowerCase() != 'general')
            'category': category.trim(),
        },
      );

      final rows = response is List
          ? response
          : response is Map && response['products'] is List
          ? response['products'] as List
          : const [];
      final parsed = rows
          .whereType<Map>()
          .map((item) {
            final data = Map<String, dynamic>.from(item);
            if (!Product.acceptsCatalogCurrency(data, country: countryCode)) {
              return null;
            }
            return Product.tryFromMap(data, data['id']?.toString() ?? '');
          })
          .whereType<Product>()
          .where((product) => product.matchesCatalogMarket(countryCode));
      final seen = <String>{};
      return CatalogSearch.acceptRankedResults(
        parsed.where((p) => p.id.isNotEmpty && seen.add(p.id)),
        query,
        relevanceVersion: response is Map ? response['relevanceVersion'] : null,
        category: category,
      );
    } catch (_) {
      return [];
    }
  }

  /// Products that share a category and a real word with this one.
  ///
  /// The first catalog page is not "similar": it is whichever rows the API
  /// put first. Search is filtered again so a phone does not pick up a pump
  /// that only shares the word "pro".
  Future<List<Product>> getSimilarProducts({
    required String category,
    required String excludeId,
    String name = '',
    String store = '',
    String countryCode = 'es',
    int limit = 8,
  }) async {
    final query = CatalogSearch.similarQuery(name, category);
    if (query.isNotEmpty) {
      try {
        final remote = await _searchBackend(
          query,
          countryCode: countryCode,
          category: category,
        );
        final ranked = CatalogSearch.rankSimilar(
          remote,
          excludeId: excludeId,
          category: category,
          name: name,
          store: store,
          limit: limit,
        );
        if (ranked.isNotEmpty) return ranked;
      } catch (_) {}
    }

    final market = countryCode.trim().toLowerCase();
    try {
      final products = _similarProductsCache[market] ??= await getProductsOnce(
        countryCode: market,
        limit: 40,
      );
      return CatalogSearch.rankSimilar(
        products,
        excludeId: excludeId,
        category: category,
        name: name,
        store: store,
        limit: limit,
      );
    } catch (_) {
      _similarProductsCache.remove(market);
      return [];
    }
  }

  int _sortProducts(Product a, Product b) {
    if (a.featured && !b.featured) return -1;
    if (!a.featured && b.featured) return 1;

    if (a.isHot && !b.isHot) return -1;
    if (!a.isHot && b.isHot) return 1;

    if (a.discount != b.discount) {
      return b.discount.compareTo(a.discount);
    }

    return a.newPrice.compareTo(b.newPrice);
  }
}
