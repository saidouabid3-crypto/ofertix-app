import '../constants/category_labels.dart';
import '../../models/product.dart';

/// Client-side checks for catalog search and similar products.
///
/// The API sometimes returns a tire pump for "OPPO Reno13 Pro" because the
/// word "pro" appears in both names. A match has to share the distinctive
/// words. A category chip matches the category, not every word in the label.
class CatalogSearch {
  CatalogSearch._();

  static const genericTokens = <String>{
    'pro',
    'max',
    'mini',
    'plus',
    'ultra',
    'lite',
    'air',
    'new',
    'the',
    'and',
    'for',
    'with',
    'set',
    'pack',
    'size',
    'men',
    'man',
    'women',
    'woman',
    'black',
    'white',
    'blue',
    'grey',
    'gray',
    'red',
    'green',
    'gold',
    'pink',
    'purple',
    'silver',
    'rom',
    'ram',
    '5g',
    '4g',
    'lte',
  };

  static const synonyms = <String, List<String>>{
    'coche': ['car', 'cars', 'coches', 'auto', 'automotive', 'vehicle'],
    'coches': ['car', 'cars', 'coche', 'auto', 'automotive', 'vehicle'],
    'regalos': ['regalo', 'gift', 'gifts'],
    'regalo': ['regalos', 'gift', 'gifts'],
    'cars': ['car', 'automotive', 'coche', 'coches', 'vehicle'],
    'car': ['cars', 'automotive', 'coche', 'vehicle'],
    'casa': ['home', 'house', 'hogar', 'furniture'],
    'home': ['casa', 'hogar', 'house', 'furniture'],
    'moda': ['fashion', 'clothes', 'ropa'],
    'fashion': ['moda', 'clothes', 'ropa'],
    'telefono': ['phone', 'phones', 'mobile', 'smartphone'],
    'teléfono': ['phone', 'phones', 'mobile', 'smartphone'],
    'phones': ['phone', 'mobile', 'smartphone'],
    'phone': ['phones', 'mobile', 'smartphone'],
  };

  /// Use the server's ordered multilingual results after the relevance rollout.
  /// During a staged upgrade old responses still need the legacy client gate.
  static List<Product> acceptRankedResults(
    Iterable<Product> products,
    String query, {
    Object? relevanceVersion,
    String? category,
  }) {
    if (relevanceVersion == 2) return products.toList();
    return products
        .where((product) => matches(product, query, category: category))
        .toList();
  }

  static bool matches(Product product, String query, {String? category}) {
    final q = query.trim();
    final selected = category?.trim() ?? '';
    if (selected.isNotEmpty && q.toLowerCase() == selected.toLowerCase()) {
      return matchesCategory(product, selected);
    }
    return matchesText(product, q);
  }

  static bool matchesText(Product product, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    final hay = _haystack(product);
    if (hay.contains(q)) return true;
    final tokens = q
        .split(RegExp(r'\s+'))
        .where((token) => token.length >= 3)
        .toList();
    final distinctive = tokens.where(_isDistinctive).toList();
    final required = distinctive.isNotEmpty ? distinctive : tokens;
    if (required.isEmpty) return false;
    return required.every((token) => tokenIn(hay, token));
  }

  static bool matchesCategory(Product product, String categoryKey) {
    final wanted = CategoryLabels.canonicalKey(categoryKey);
    for (final field in [product.category, product.categoryGroup]) {
      if (field.trim().isEmpty) continue;
      if (CategoryLabels.canonicalKey(field) == wanted) return true;
    }
    final hay = _haystack(product);
    final raw = categoryKey.trim().toLowerCase();
    if (raw.isNotEmpty && hay.contains(raw)) return true;
    if (hay.contains(wanted)) return true;
    final extra = synonyms[raw] ?? synonyms[wanted] ?? const <String>[];
    return extra.any(hay.contains);
  }

  static bool suggestionRelates(String suggestion, String query) {
    final text = suggestion.trim().toLowerCase();
    final q = query.trim().toLowerCase();
    if (q.isEmpty || text.contains(q) || q.contains(text)) return true;
    for (final token in q.split(RegExp(r'\s+'))) {
      if (token.length < 3) continue;
      if (text.contains(token)) return true;
      final extra = synonyms[token] ?? const <String>[];
      if (extra.any((item) => text.contains(item) || item.contains(text))) {
        return true;
      }
    }
    return false;
  }

  /// Words worth sending to search for products like [name].
  static String similarQuery(String name, String category) {
    final tokens = distinctiveTokens(name);
    if (tokens.isNotEmpty) return tokens.take(3).join(' ');
    final cat = category.trim();
    if (cat.isEmpty || cat.toLowerCase() == 'general') return '';
    return cat;
  }

  static List<String> distinctiveTokens(String text) {
    return text
        .toLowerCase()
        .split(RegExp(r'[^a-z0-9áéíóúüñ]+'))
        .where(_isDistinctive)
        .toList();
  }

  /// Same-category products that share a real word or the same store.
  static List<Product> rankSimilar(
    List<Product> products, {
    required String excludeId,
    required String category,
    required String name,
    required String store,
    int limit = 8,
  }) {
    final wantedCategory = category.trim().toLowerCase();
    final wantedStore = store.trim().toLowerCase();
    final tokens = distinctiveTokens(name);
    final scored = <({Product product, int score})>[];
    final seen = <String>{};
    for (final product in products) {
      if (product.id == excludeId || product.id.isEmpty) continue;
      if (!seen.add(product.id)) continue;
      if (product.newPrice <= 0) continue;
      if (!_sameCategory(product, wantedCategory)) continue;
      final hay = _haystack(product);
      final overlap = tokens.where((token) => hay.contains(token)).length;
      final sameStore =
          wantedStore.isNotEmpty &&
          product.store.trim().toLowerCase() == wantedStore;
      if (tokens.isNotEmpty && overlap == 0 && !sameStore) continue;
      var score = overlap * 10;
      if (sameStore) score += 8;
      if (product.showsDiscount) score += 1;
      scored.add((product: product, score: score));
    }
    scored.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      return a.product.name.compareTo(b.product.name);
    });
    return scored.take(limit).map((entry) => entry.product).toList();
  }

  static bool _sameCategory(Product product, String wantedCategory) {
    if (wantedCategory.isEmpty || wantedCategory == 'general') return true;
    final wanted = CategoryLabels.canonicalKey(wantedCategory);
    for (final field in [product.category, product.categoryGroup]) {
      if (field.trim().isEmpty) continue;
      final key = CategoryLabels.canonicalKey(field);
      if (key == wanted) return true;
      if (field.toLowerCase().contains(wantedCategory)) return true;
    }
    return false;
  }

  static bool _isDistinctive(String token) {
    if (token.length < 3) return false;
    if (genericTokens.contains(token)) return false;
    if (RegExp(r'^\d+$').hasMatch(token)) return false;
    return true;
  }

  static bool tokenIn(String hay, String token) {
    if (hay.contains(token)) return true;
    final extra = synonyms[token] ?? const <String>[];
    return extra.any(hay.contains);
  }

  static String _haystack(Product product) {
    return [
      product.name,
      product.fullTitle,
      product.store,
      product.category,
      product.categoryGroup,
      product.description,
    ].join(' ').toLowerCase();
  }
}
