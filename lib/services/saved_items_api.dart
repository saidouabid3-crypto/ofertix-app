import 'dart:io';

import '../core/errors/app_exception.dart';
import 'api_service.dart';
import 'auth_service.dart';

/// Favorites and watchlist owned by the API.
///
/// GET/POST `/api/favorites` and `/api/watchlist`, DELETE `/{productId}`.
/// The body is exactly `{"productId": "..."}`.
class SavedItemsApi {
  SavedItemsApi._();

  static final SavedItemsApi instance = SavedItemsApi._();

  final ApiService _api = ApiService.instance;
  final AuthService _auth = AuthService.instance;

  Future<Map<String, String>> _sessionHeaders({String? expectedUid}) async {
    final uid = expectedUid ?? _auth.currentUserId;
    if (uid == null || uid != _auth.currentUserId) {
      throw const UnauthorizedException('Please log in to continue.');
    }
    final token = (await _auth.getIdToken())?.trim() ?? '';
    if (uid != _auth.currentUserId || token.isEmpty) {
      throw const UnauthorizedException('Please log in to continue.');
    }
    // Bind this request to the account that started it, not to the
    // mutable default bearer on the shared API client.
    return {HttpHeaders.authorizationHeader: 'Bearer $token'};
  }

  Future<List<Map<String, dynamic>>> list(String path) async {
    final response = await _api.get(
      path,
      extraHeaders: await _sessionHeaders(),
    );
    return itemsFrom(response);
  }

  Future<void> save(
    String path,
    String productId, {
    String? expectedUid,
  }) async {
    await _api.post(
      path,
      extraHeaders: await _sessionHeaders(expectedUid: expectedUid),
      body: {'productId': productId},
    );
  }

  Future<void> remove(String path, String productId) async {
    final id = Uri.encodeComponent(productId);
    await _api.delete('$path/$id', extraHeaders: await _sessionHeaders());
  }

  static List<Map<String, dynamic>> itemsFrom(dynamic response) {
    final raw = _rawItems(response);
    return raw
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  static List<dynamic> _rawItems(dynamic response) {
    if (response is List) return response;
    if (response is Map) {
      final items = response['items'];
      if (items is List) return items;
      final data = response['data'];
      if (data is Map && data['items'] is List) return data['items'] as List;
      if (data is List) return data;
    }
    return const [];
  }
}
