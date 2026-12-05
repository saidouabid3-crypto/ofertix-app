import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/api_endpoints.dart';
import '../models/product.dart';
import 'auth_service.dart';
import 'saved_items_api.dart';

/// Favorites for the signed-in user live on `GET/POST /api/favorites`.
/// Guests stay on this device. Firestore client writes are rejected.
class FavoriteService {
  FavoriteService._();

  static final FavoriteService instance = FavoriteService._();

  static const String _localKey = 'ofertix_local_favorites_v1';

  SavedItemsApi get _api {
    try {
      return SavedItemsApi.instance;
    } catch (error) {
      throw StateError('Saved items are unavailable');
    }
  }

  bool get _isAuthenticated {
    try {
      final uid = AuthService.instance.currentUserId;
      return uid != null && uid.trim().isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Stream<Set<String>> watchFavoriteIds() async* {
    yield await getFavoriteIdsOnce();
  }

  Future<List<Product>> getFavoritesOnce() async {
    if (!_isAuthenticated) return _getLocalProducts();
    try {
      final items = await _api.list(ApiEndpoints.favorites);
      return items.map(_productFromItem).toList();
    } catch (e) {
      debugPrint('[FavoriteService.getFavoritesOnce] $e');
      return [];
    }
  }

  Future<Set<String>> getFavoriteIdsOnce() async {
    final products = await getFavoritesOnce();
    return products
        .map((product) => product.id)
        .where((id) => id.isNotEmpty)
        .toSet();
  }

  Future<bool> isFavorite(String productId) async {
    final cleanId = productId.trim();
    if (cleanId.isEmpty) return false;
    if (!_isAuthenticated) {
      final items = await _readLocal();
      return items.any((item) => item['id']?.toString() == cleanId);
    }
    final ids = await getFavoriteIdsOnce();
    return ids.contains(cleanId);
  }

  Future<bool> toggleFavorite(Product product) async {
    final cleanId = product.id.trim();
    if (cleanId.isEmpty) return false;
    final saved = await isFavorite(cleanId);
    if (saved) {
      await removeFavorite(cleanId);
      return false;
    }
    return addFavorite(product);
  }

  Future<bool> addFavorite(Product product) async {
    final cleanId = product.id.trim();
    if (cleanId.isEmpty) return false;
    if (!_isAuthenticated) return _addLocal(product);
    try {
      await _api.save(ApiEndpoints.favorites, cleanId);
      return true;
    } catch (e) {
      debugPrint('[FavoriteService.addFavorite] pid=$cleanId err=$e');
      return false;
    }
  }

  Future<bool> removeFavorite(String productId) async {
    final cleanId = productId.trim();
    if (cleanId.isEmpty) return false;
    if (!_isAuthenticated) return _removeLocal(cleanId);
    try {
      await _api.remove(ApiEndpoints.favorites, cleanId);
      return true;
    } catch (e) {
      debugPrint('[FavoriteService.removeFavorite] pid=$cleanId err=$e');
      return false;
    }
  }

  Future<bool> clearFavorites() async {
    if (!_isAuthenticated) {
      await _writeLocal([]);
      return true;
    }
    try {
      final items = await _api.list(ApiEndpoints.favorites);
      for (final item in items) {
        final id = (item['productId'] ?? item['id'])?.toString() ?? '';
        if (id.isEmpty) continue;
        await _api.remove(ApiEndpoints.favorites, id);
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> _readLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_localKey);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<void> _writeLocal(List<Map<String, dynamic>> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localKey, jsonEncode(items));
  }

  Future<List<Product>> _getLocalProducts() async {
    final items = await _readLocal();
    return items.map(_productFromItem).toList();
  }

  Future<bool> _addLocal(Product product) async {
    final items = await _readLocal();
    if (items.any((item) => item['id']?.toString() == product.id)) return true;
    items.add(_localMap(product));
    await _writeLocal(items);
    return true;
  }

  Future<bool> _removeLocal(String productId) async {
    final items = await _readLocal();
    items.removeWhere(
      (item) => (item['id'] ?? item['productId'])?.toString() == productId,
    );
    await _writeLocal(items);
    return true;
  }

  Map<String, dynamic> _localMap(Product product) {
    return {
      'id': product.id,
      'productId': product.id,
      'name': product.name,
      'image': product.image,
      'store': product.store,
      'newPrice': product.newPrice,
      'oldPrice': product.oldPrice,
      'currency': product.currency,
    };
  }

  Product _productFromItem(Map<String, dynamic> data) {
    final productId =
        data['productId']?.toString() ?? data['id']?.toString() ?? '';
    return Product.fromMap({
      'id': productId,
      'name': data['name'] ?? data['productName'] ?? productId,
      'description': data['description'] ?? '',
      'image': data['image'] ?? data['productImage'] ?? '',
      'store': data['store'] ?? '',
      'category': data['category'] ?? '',
      'affiliateUrl': data['affiliateUrl'] ?? '',
      'country': data['country'] ?? 'global',
      'currency': data['currency'] ?? 'EUR',
      'oldPrice':
          data['oldPrice'] ?? data['currentPrice'] ?? data['newPrice'] ?? 0,
      'newPrice': data['newPrice'] ?? data['currentPrice'] ?? 0,
      'discount': data['discount'] ?? 0,
    }, productId);
  }
}
