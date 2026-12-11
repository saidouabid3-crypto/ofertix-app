import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/api_endpoints.dart';
import '../../core/errors/error_handler.dart';
import '../../core/json/json_readers.dart';
import '../../core/search/catalog_search.dart';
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
  String? _lastCountryCode;
  int _revision = 0;
  bool _disposed = false;
  final ApiService _api;
  static const _recentKey = 'ofertix_recent_searches';
  static const _maxRecent = 10;

  SearchProvider({ApiService? api}) : _api = api ?? ApiService.instance {
    _loadRecentSearches();
  }

  // ── Initialisation ─────────────────────────────────────────────────────────

  void setInitialResults(List<Product> products) {
    results = List<Product>.from(products);
  }

  // ── Debounced typing ───────────────────────────────────────────────────────

  void onQueryChanged(String query, {String? countryCode}) {
    if (_disposed) return;
    if (query.trim().isEmpty) {
      clear();
      return;
    }
    _debounce?.cancel();
    _revision++; // Invalidate in-flight responses during the debounce, too.
    _lastQuery = query.trim();
    _lastCountryCode = countryCode;
    _debounce = Timer(const Duration(milliseconds: 500), () {
      search(query, countryCode: countryCode);
    });
  }

  // ── Search ─────────────────────────────────────────────────────────────────

  Future<void> search(String query, {String? countryCode}) async {
    if (_disposed) return;
    final q = query.trim();
    if (q.isEmpty) return;
    _debounce?.cancel();
    final revision = ++_revision;
    _lastCountryCode = countryCode;
    final category = selectedCategory;
    final discount = minDiscount;
    final trusted = trustedOnly;
    final sort = sortMode;
    bool current() => !_disposed && revision == _revision;

    isLoading = true;
    isError = false;
    errorMessage = null;
    _lastQuery = q;
    notifyListeners();

    try {
      final country =
          countryCode ?? await CountryService.instance.getCurrentCountry();

      if (!current()) return;
      final body = <String, dynamic>{
        'query': q,
        'country': country,
        'limit': 40,
        if (category != null) 'category': category,
        if (discount != null) 'minDiscount': discount,
        'trustedOnly': trusted,
        'sort': sort,
      };

      final response = await _api.post(
        ApiEndpoints.productSearch,
        body: body,
        timeout: const Duration(seconds: 30),
      );

      if (!current()) return;
      final data = JsonReaders.asMap(response);
      if (data != null) {
        final parsed = <Product>[];
        for (final entry in JsonReaders.asList(data['products'])) {
          final map = JsonReaders.asMap(entry);
          if (map == null ||
              !Product.acceptsCatalogCurrency(map, country: country))
            continue;
          try {
            final product = Product.fromMap(map, map['id']?.toString() ?? '');
            if (product.matchesCatalogMarket(country)) parsed.add(product);
          } catch (_) {
            continue;
          }
        }
        results = CatalogSearch.acceptRankedResults(
          parsed,
          q,
          relevanceVersion: data['relevanceVersion'],
          category: category,
        );

        final rawSugg = data['suggestions'];
        suggestions = rawSugg is List
            ? rawSugg
                  .whereType<String>()
                  .where(
                    (item) =>
                        _isUsefulSuggestion(item) &&
                        CatalogSearch.suggestionRelates(item, q),
                  )
                  .toList()
            : [];

        // Intent
        detectedIntent = data['detectedIntent'] is Map
            ? Map<String, dynamic>.from(data['detectedIntent'] as Map)
            : null;

        final browsingCategory =
            category != null &&
            q.toLowerCase() == category.trim().toLowerCase();
        if (!browsingCategory) await _saveRecentSearch(q);
      } else {
        results = [];
        suggestions = [];
        detectedIntent = null;
      }
    } catch (error) {
      if (!current()) return;
      isError = true;
      errorMessage = ErrorHandler.message(error);
      results = [];
      suggestions = [];
      detectedIntent = null;
    } finally {
      if (current()) {
        isLoading = false;
        notifyListeners();
      }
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

  static bool _isUsefulSuggestion(String value) {
    final text = value.trim().toLowerCase();
    if (text.length < 3) return false;
    return !_categoryNoise.contains(text);
  }

  Future<void> retry({String? countryCode}) async {
    if (_lastQuery.isEmpty) return;
    await search(_lastQuery, countryCode: countryCode ?? _lastCountryCode);
  }

  Future<void> reapplyFilters({String? countryCode}) async {
    if (_lastQuery.isEmpty) return;
    await search(_lastQuery, countryCode: countryCode ?? _lastCountryCode);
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
      if (!_disposed && json != null) {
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
    if (!_disposed) notifyListeners();
  }

  Future<void> clearRecentSearches() async {
    recentSearches.clear();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_recentKey);
    } catch (_) {}
    if (!_disposed) notifyListeners();
  }

  // ── Clear ──────────────────────────────────────────────────────────────────

  void clear() {
    _debounce?.cancel();
    _revision++;
    isLoading = false;
    errorMessage = null;
    _lastCountryCode = null;
    results = [];
    suggestions = [];
    detectedIntent = null;
    isError = false;
    _lastQuery = '';
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _debounce?.cancel();
    super.dispose();
  }
}
