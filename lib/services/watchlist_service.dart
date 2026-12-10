import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/api_endpoints.dart';
import '../models/product.dart';
import 'auth_service.dart';
import 'saved_items_api.dart';

/// Watchlist service with split guest/auth behavior:
///
/// - **Authenticated users** → `GET/POST /api/watchlist`
/// - **Guest users** → SharedPreferences on this device
///
/// After login, call [migrateLocalToFirestore] once to copy local rows
/// through the API. The method name is kept for existing login call sites.
class WatchlistService {
  WatchlistService._();

  static final WatchlistService instance = WatchlistService._();

  final AuthService _auth = AuthService.instance;
  final SavedItemsApi _api = SavedItemsApi.instance;

  // SharedPreferences key for guest-local watchlist (v1 to allow future migration).
  static const String _localKey = 'ofertix_local_watchlist_v1';

  // ─── Auth helpers ─────────────────────────────────────────────────────────

  bool get _isAuthenticated {
    final uid = _auth.currentUserId;
    return uid != null && uid.trim().isNotEmpty;
  }

  // ─── Local (guest) storage ─────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> _readLocalRaw() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_localKey);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded.whereType<Map<String, dynamic>>().toList();
      }
    } catch (_) {}
    return [];
  }

  Future<bool> _writeLocalRaw(List<Map<String, dynamic>> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return await prefs.setString(_localKey, jsonEncode(items));
    } catch (_) {
      return false;
    }
  }

  Future<bool> _isWatchingLocal(String productId) async {
    final items = await _readLocalRaw();
    return items.any((m) => m['id']?.toString() == productId);
  }

  Future<bool> _addLocal(Product product) async {
    final items = await _readLocalRaw();
    if (items.any((m) => m['id']?.toString() == product.id)) return true;
    items.add({
      'id': product.id,
      'name': product.name,
      'image': product.image,
      'store': product.store,
      'category': product.category,
      'affiliateUrl': product.affiliateUrl,
      'country': product.country,
      'currency': product.currency,
      'oldPrice': product.oldPrice,
      'newPrice': product.newPrice,
      'discount': product.discount,
      'isOnline': product.isOnline,
      'isHot': product.isHot,
      'isTrending': product.isTrending,
      'isGlobal': product.isGlobal,
      'savedAt': DateTime.now().toIso8601String(),
    });
    return _writeLocalRaw(items);
  }

  Future<bool> _removeLocal(String productId) async {
    final items = await _readLocalRaw();
    items.removeWhere((m) => m['id']?.toString() == productId);
    return _writeLocalRaw(items);
  }

  Future<List<Product>> _getLocalProducts() async {
    final items = await _readLocalRaw();
    return items.map((m) {
      final id = m['id']?.toString() ?? '';
      return Product.fromMap(m, id);
    }).toList();
  }

  // ─── Public API ────────────────────────────────────────────────────────────

  Future<bool> isWatching(String productId) async {
    final cleanId = productId.trim();
    if (cleanId.isEmpty) return false;

    if (_isAuthenticated) {
      try {
        final items = await _api.list(ApiEndpoints.watchlist);
        return items.any(
          (item) => (item['productId'] ?? item['id'])?.toString() == cleanId,
        );
      } catch (_) {
        return false;
      }
    } else {
      return _isWatchingLocal(cleanId);
    }
  }

  Future<bool> toggleWatch(Product product) async {
    final cleanId = product.id.trim();
    if (cleanId.isEmpty) return false;
    final watching = await isWatching(cleanId);
    if (watching) {
      return !(await removeWatch(cleanId));
    }
    // Return true only if the write actually succeeded.
    return addWatch(product);
  }

  Future<bool> addWatch(Product product) async {
    final cleanId = product.id.trim();
    if (cleanId.isEmpty) return false;

    if (_isAuthenticated) {
      try {
        await _api.save(ApiEndpoints.watchlist, cleanId);
        return true;
      } catch (e) {
        debugPrint('[WatchlistService.addWatch] pid=$cleanId err=$e');
        return false;
      }
    } else {
      return _addLocal(product);
    }
  }

  Future<bool> removeWatch(String productId) async {
    final cleanId = productId.trim();
    if (cleanId.isEmpty) return false;

    if (_isAuthenticated) {
      try {
        await _api.remove(ApiEndpoints.watchlist, cleanId);
        return true;
      } catch (e) {
        debugPrint('[WatchlistService.removeWatch] pid=$cleanId err=$e');
        return false;
      }
    } else {
      return _removeLocal(cleanId);
    }
  }

  /// Returns all watchlist products for the current user, newest first.
  Future<List<Product>> getWatchlistOnce({bool reportErrors = false}) async {
    if (_isAuthenticated) {
      try {
        final items = await _api.list(ApiEndpoints.watchlist);
        return items.map((data) {
          final pid =
              data['productId']?.toString() ?? data['id']?.toString() ?? '';
          return Product.fromMap(data, pid);
        }).toList();
      } catch (_) {
        if (reportErrors) rethrow;
        return [];
      }
    } else {
      return _getLocalProducts();
    }
  }

  // ─── Post-login migration ──────────────────────────────────────────────────

  /// Copies locally-saved guest rows to `POST /api/watchlist`.
  ///
  /// Call this once immediately after a successful login or registration.
  /// Safe to call even if there are no local items — exits early.
  Future<void> migrateLocalToFirestore() async {
    if (!_isAuthenticated) return;
    final localItems = await _readLocalRaw();
    if (localItems.isEmpty) return;

    int migrated = 0;
    for (final m in localItems) {
      try {
        final id = m['id']?.toString() ?? '';
        if (id.isEmpty) continue;
        await _api.save(ApiEndpoints.watchlist, id);
        migrated++;
      } catch (_) {
        // Never block login for a failed watchlist migration.
      }
    }

    // Clear local storage only when at least one item was successfully
    // written. If every Firestore write failed, keep local data intact.
    if (migrated > 0) {
      await _writeLocalRaw([]);
    }
  }
}
