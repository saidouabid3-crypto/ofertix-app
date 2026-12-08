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

  // Session-level cache: avoids repeated 200-doc Firestore reads when
  // multiple Product Details screens open in the same session.
  List<Product>? _similarProductsCache;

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
    final local = await _searchFirebase(query, countryCode: countryCode);
    final remote = await _searchBackend(query, countryCode: countryCode);

    final merged = _mergeProducts([...remote, ...local]);
    merged.sort(_sortProducts);

    return merged;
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

  Future<List<Product>> _searchFirebase(
    String query, {
    String countryCode = 'es',
  }) async {
    final db = _db;
    if (db == null) return [];
    final snapshot = await db.collection('products').limit(300).get();

    final q = query.toLowerCase();
    final country = countryCode.toLowerCase();

    return snapshot.docs
        .map((doc) => Product.tryFromMap(doc.data(), doc.id))
        .whereType<Product>()
        .where((p) {
          if (p.newPrice <= 0) return false;

          if (!p.isOnline && p.country.toLowerCase() != country) {
            return false;
          }

          final text = '${p.name} ${p.description} ${p.category} ${p.store}'
              .toLowerCase();

          return text.contains(q);
        })
        .toList();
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
    final products = page.products.where(_isDisplayableProduct).toList();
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
    if (p.isOnline) return true;
    final target = (country ?? 'es').toLowerCase();
    return p.country.toLowerCase() == target;
  }

  /// The detail route wraps the product. The envelope currency is the
  /// shopper's country, not the price currency, so only the nested product
  /// is parsed.
  static Product? productFromDetailPayload(dynamic payload, String productId) {
    if (payload is! Map) return null;
    final nested = payload['product'];
    if (nested is! Map) return null;
    final data = Map<String, dynamic>.from(nested);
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
      final product = productFromDetailPayload(response, id);
      if (product != null && product.id.isNotEmpty) return product;
    } catch (_) {}

    final db = _db;
    if (db == null) return null;
    try {
      final doc = await db.collection('products').doc(id).get();
      if (doc.exists && doc.data() != null) {
        return Product.tryFromMap(doc.data()!, doc.id);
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

      if (response is List) {
        return response
            .whereType<Map>()
            .map((item) {
              final data = Map<String, dynamic>.from(item);
              return Product.tryFromMap(data, data['id']?.toString() ?? '');
            })
            .whereType<Product>()
            .toList();
      }

      if (response is Map && response['products'] is List) {
        return (response['products'] as List)
            .whereType<Map>()
            .map((item) {
              final data = Map<String, dynamic>.from(item);
              return Product.tryFromMap(data, data['id']?.toString() ?? '');
            })
            .whereType<Product>()
            .toList();
      }

      return [];
    } catch (_) {
      return [];
    }
  }

  List<Product> _mergeProducts(List<Product> products) {
    final map = <String, Product>{};

    for (final product in products) {
      final key = product.id.isNotEmpty
          ? product.id
          : '${product.name}_${product.store}_${product.newPrice}';

      map[key] = product;
    }

    return map.values.toList();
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

    try {
      _similarProductsCache ??= await getProductsOnce(limit: 200);
      return CatalogSearch.rankSimilar(
        _similarProductsCache!,
        excludeId: excludeId,
        category: category,
        name: name,
        store: store,
        limit: limit,
      );
    } catch (_) {
      _similarProductsCache = null;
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
