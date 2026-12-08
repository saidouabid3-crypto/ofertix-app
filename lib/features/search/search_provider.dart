import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/api_endpoints.dart';
import '../../core/errors/error_handler.dart';
import '../../core/json/json_readers.dart';
import '../../models/product.dart';
import '../../services/api_service.dart';
import '../../services/country_service.dart';

class SearchProvider extends ChangeNotifier {
  // ── State ──────────────────────────────────────────────────────────────────
  bool isLoading = false;
  bool isError = false;
  String? errorMessage;
  List<Product> results = [];
  List<String> suggestions = [];
  Map<String, dynamic>? detectedIntent;
  List<String> recentSearches = [];

  // ── Filters ────────────────────────────────────────────────────────────────
  String? selectedCategory;
  int? minDiscount;
  bool trustedOnly = false;
  String sortMode = 'smart';

  // ── Internal ───────────────────────────────────────────────────────────────
  Timer? _debounce;
  String _lastQuery = '';
  static const _recentKey = 'ofertix_recent_searches';
  static const _maxRecent = 10;

  SearchProvider() {
    _loadRecentSearches();
  }

  // ── Initialisation ─────────────────────────────────────────────────────────

  void setInitialResults(List<Product> products) {
    results = List<Product>.from(products);
  }

  // ── Debounced typing ───────────────────────────────────────────────────────

  void onQueryChanged(String query, {String? countryCode}) {
    _debounce?.cancel();
    if (query.trim().isEmpty) {
      results = [];
      suggestions = [];
      detectedIntent = null;
      notifyListeners();
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 500), () {
      search(query, countryCode: countryCode);
    });
  }

  // ── Search ─────────────────────────────────────────────────────────────────

  Future<void> search(String query, {String? countryCode}) async {
    final q = query.trim();
    if (q.isEmpty) return;

    isLoading = true;
    isError = false;
    errorMessage = null;
    _lastQuery = q;
    notifyListeners();

    try {
      final country =
          countryCode ?? await CountryService.instance.getCurrentCountry();

      final body = <String, dynamic>{
        'query': q,
        'country': country,
        'limit': 40,
        if (selectedCategory != null) 'category': selectedCategory,
        if (minDiscount != null) 'minDiscount': minDiscount,
        'trustedOnly': trustedOnly,
        'sort': sortMode,
      };

      final response = await ApiService.instance.post(
        ApiEndpoints.productSearch,
        body: body,
        timeout: const Duration(seconds: 30),
      );

      final data = JsonReaders.asMap(response);
      if (data != null) {
        final parsed = <Product>[];
        for (final entry in JsonReaders.asList(data['products'])) {
          final map = JsonReaders.asMap(entry);
          if (map == null) continue;
          try {
            parsed.add(Product.fromMap(map, map['id']?.toString() ?? ''));
          } catch (_) {
            continue;
          }
        }
        results = _relevant(q, parsed);

        final rawSugg = data['suggestions'];
        suggestions = rawSugg is List
            ? rawSugg
                  .whereType<String>()
                  .where(
                    (item) =>
                        _isUsefulSuggestion(item) &&
                        _relatedSuggestion(item, q),
                  )
                  .toList()
            : [];

        // Intent
        detectedIntent = data['detectedIntent'] is Map
            ? Map<String, dynamic>.from(data['detectedIntent'] as Map)
            : null;

        await _saveRecentSearch(q);
      } else {
        results = [];
        suggestions = [];
        detectedIntent = null;
      }
    } catch (error) {
      isError = true;
      errorMessage = ErrorHandler.message(error);
      results = [];
      suggestions = [];
      detectedIntent = null;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  // ── Re-run with current filters ───────────────────────────────────────────

  static const _categoryNoise = {
    'automotive',
    'jewelry',
    'computers',
    'phones',
    'fashion',
    'home',
    'food',
    'general',
    'tools',
    'kids',
    'sports',
    'beauty',
    'electronics',
    'gaming',
    'travel',
    'pharmacy',
    'supermarket',
    'pets',
  };

  static const _synonyms = <String, List<String>>{
    'coche': ['car', 'cars', 'coches', 'auto', 'automotive', 'vehicle'],
    'coches': ['car', 'cars', 'coche', 'auto', 'automotive', 'vehicle'],
    'regalos': ['regalo', 'gift', 'gifts'],
    'regalo': ['regalos', 'gift', 'gifts'],
    'cars': ['car', 'automotive', 'coche', 'coches', 'vehicle'],
    'car': ['cars', 'automotive', 'coche', 'vehicle'],
    'casa': ['home', 'house', 'hogar', 'furniture', 'jardín', 'jardin'],
    'home': ['casa', 'hogar', 'house', 'furniture'],
    'moda': ['fashion', 'clothes', 'ropa'],
    'fashion': ['moda', 'clothes', 'ropa'],
    'telefono': ['phone', 'phones', 'mobile', 'smartphone'],
    'teléfono': ['phone', 'phones', 'mobile', 'smartphone'],
    'phones': ['phone', 'mobile', 'smartphone'],
  };

  static bool _isUsefulSuggestion(String value) {
    final text = value.trim().toLowerCase();
    if (text.length < 3) return false;
    return !_categoryNoise.contains(text);
  }

  static bool _relatedSuggestion(String suggestion, String query) {
    final text = suggestion.trim().toLowerCase();
    final q = query.trim().toLowerCase();
    if (q.isEmpty || text.contains(q) || q.contains(text)) return true;
    final tokens = q.split(RegExp(r'\s+'));
    for (final token in tokens) {
      if (token.length < 3) continue;
      if (text.contains(token)) return true;
      final synonyms = _synonyms[token] ?? const <String>[];
      if (synonyms.any((item) => text.contains(item) || item.contains(text))) {
        return true;
      }
    }
    return false;
  }

  static bool _matchesQuery(Product product, String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    final hay = [
      product.name,
      product.fullTitle,
      product.store,
      product.category,
      product.categoryGroup,
      product.description,
    ].join(' ').toLowerCase();
    if (hay.contains(q)) return true;
    for (final token in q.split(RegExp(r'\s+'))) {
      if (token.length < 3) continue;
      if (hay.contains(token)) return true;
      final synonyms = _synonyms[token];
      if (synonyms != null && synonyms.any(hay.contains)) return true;
    }
    return false;
  }

  static List<Product> _relevant(String query, List<Product> parsed) {
    return parsed.where((product) => _matchesQuery(product, query)).toList();
  }

  Future<void> retry({String? countryCode}) async {
    if (_lastQuery.isEmpty) return;
    await search(_lastQuery, countryCode: countryCode);
  }

  Future<void> reapplyFilters({String? countryCode}) async {
    if (_lastQuery.isEmpty) return;
    await search(_lastQuery, countryCode: countryCode);
  }

  // ── Filters ────────────────────────────────────────────────────────────────

  void setCategory(String? category) {
    selectedCategory = category;
    notifyListeners();
    if (_lastQuery.isNotEmpty) reapplyFilters();
  }

  void setMinDiscount(int? value) {
    minDiscount = value;
    notifyListeners();
    if (_lastQuery.isNotEmpty) reapplyFilters();
  }

  void setTrustedOnly(bool value) {
    trustedOnly = value;
    notifyListeners();
    if (_lastQuery.isNotEmpty) reapplyFilters();
  }

  void setSortMode(String mode) {
    sortMode = mode;
    notifyListeners();
    if (_lastQuery.isNotEmpty) reapplyFilters();
  }

  void clearFilters() {
    selectedCategory = null;
    minDiscount = null;
    trustedOnly = false;
    sortMode = 'smart';
    notifyListeners();
    if (_lastQuery.isNotEmpty) reapplyFilters();
  }

  // ── Recent searches ────────────────────────────────────────────────────────

  Future<void> _loadRecentSearches() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final json = prefs.getString(_recentKey);
      if (json != null) {
        final decoded = jsonDecode(json);
        if (decoded is List) {
          recentSearches = List<String>.from(decoded.whereType<String>());
          notifyListeners();
        }
      }
    } catch (_) {}
  }

  Future<void> _saveRecentSearch(String q) async {
    if (q.isEmpty) return;
    recentSearches.remove(q);
    recentSearches.insert(0, q);
    if (recentSearches.length > _maxRecent) {
      recentSearches = recentSearches.take(_maxRecent).toList();
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_recentKey, jsonEncode(recentSearches));
    } catch (_) {}
    notifyListeners();
  }

  Future<void> clearRecentSearches() async {
    recentSearches.clear();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_recentKey);
    } catch (_) {}
    notifyListeners();
  }

  // ── Clear ──────────────────────────────────────────────────────────────────

  void clear() {
    _debounce?.cancel();
    results = [];
    suggestions = [];
    detectedIntent = null;
    isError = false;
    _lastQuery = '';
    notifyListeners();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}
