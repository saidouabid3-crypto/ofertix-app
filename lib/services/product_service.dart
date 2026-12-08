import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import '../core/config/api_endpoints.dart';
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
          if (p.image.isEmpty) return false;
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
    if (p.image.isEmpty) return false;
    if (p.newPrice <= 0) return false;
    if (p.isOnline) return true;
    final target = (country ?? 'es').toLowerCase();
    return p.country.toLowerCase() == target;
  }

  Future<List<Product>> _searchBackend(
    String query, {
    String countryCode = 'es',
  }) async {
    try {
      final response = await ApiService.instance.post(
        '/api/products/search',
        body: {'query': query, 'country': countryCode},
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

  /// Loads one public product from `GET /product-detail/{id}`.
  ///
  /// Returns null when the id is empty or the API has no row. Callers that
  /// opened the product from a link use this before Firestore, so a skipped
  /// Firebase startup does not replace the product with an error screen.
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
      return productFromDetailPayload(response, id);
    } catch (_) {
      return null;
    }
  }

  /// Reads the product object from a product-detail payload.
  static Product? productFromDetailPayload(
    dynamic response,
    String fallbackId,
  ) {
    if (response is! Map) return null;
    final map = Map<String, dynamic>.from(response);
    final nested = map['product'];
    final data = nested is Map ? Map<String, dynamic>.from(nested) : map;
    final hasIdentity =
        (data['id']?.toString().trim().isNotEmpty ?? false) ||
        (data['name']?.toString().trim().isNotEmpty ?? false) ||
        (data['title']?.toString().trim().isNotEmpty ?? false) ||
        data.containsKey('newPrice') ||
        data.containsKey('price');
    if (!hasIdentity) return null;
    return Product.tryFromMap(data, data['id']?.toString() ?? fallbackId);
  }

  /// Search text for products like [store] or, when the store is generic, [name].
  static String similarQuery({required String store, required String name}) {
    final cleaned = store.trim();
    const generic = {'', 'store', 'online'};
    if (!generic.contains(cleaned.toLowerCase())) return cleaned;
    return name.trim();
  }

  /// Same-store products first, then the same category. The current product
  /// is left out. Order follows [candidates], which is the API order.
  static List<Product> pickSimilar({
    required List<Product> candidates,
    required String excludeId,
    required String store,
    required String category,
    int limit = 8,
  }) {
    bool usable(Product product) {
      if (product.id == excludeId) return false;
      if (product.isExpired || product.newPrice <= 0) return false;
      return true;
    }

    final usableList = candidates.where(usable).toList();
    final storeKey = store.trim().toLowerCase();
    final categoryKey = category.trim().toLowerCase();
    final namedStore =
        storeKey.isNotEmpty && storeKey != 'store' && storeKey != 'online';
    final sameStore = namedStore
        ? usableList
              .where(
                (product) => product.store.trim().toLowerCase() == storeKey,
              )
              .toList()
        : <Product>[];
    final sameCategory = sameStore.where((product) {
      if (categoryKey.isEmpty || categoryKey == 'general') return false;
      final cat = product.category.trim().toLowerCase();
      final group = product.categoryGroup.trim().toLowerCase();
      return cat == categoryKey || group == categoryKey;
    }).toList();
    final preferred = sameCategory.isNotEmpty ? sameCategory : sameStore;
    if (preferred.isNotEmpty) return preferred.take(limit).toList();

    if (categoryKey.isEmpty || categoryKey == 'general') {
      return usableList.take(limit).toList();
    }
    return usableList
        .where((product) {
          final cat = product.category.trim().toLowerCase();
          final group = product.categoryGroup.trim().toLowerCase();
          return cat == categoryKey || group == categoryKey;
        })
        .take(limit)
        .toList();
  }

  /// Products a shopper would recognise as similar.
  ///
  /// The search API is asked for the same store. The first page of
  /// `/products` is only a fallback: that page is often unrelated parts,
  /// not the other colours of the phone on screen.
  Future<List<Product>> getSimilarProducts({
    required String category,
    required String excludeId,
    String store = '',
    String name = '',
    String countryCode = 'es',
    int limit = 8,
  }) async {
    try {
      final query = similarQuery(store: store, name: name);
      if (query.isNotEmpty) {
        final remote = await _searchBackend(query, countryCode: countryCode);
        final picked = pickSimilar(
          candidates: remote,
          excludeId: excludeId,
          store: store,
          category: category,
          limit: limit,
        );
        if (picked.isNotEmpty) return picked;
      }
      _similarProductsCache ??= await getProductsOnce(limit: 200);
      return pickSimilar(
        candidates: _similarProductsCache!,
        excludeId: excludeId,
        store: store,
        category: category,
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
