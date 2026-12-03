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

  Future<List<Map<String, dynamic>>> list(String path) async {
    await _auth.ensureIdToken();
    final response = await _api.get(path, authorized: true);
    return itemsFrom(response);
  }

  Future<void> save(String path, String productId) async {
    await _auth.ensureIdToken();
    await _api.post(path, authorized: true, body: {'productId': productId});
  }

  Future<void> remove(String path, String productId) async {
    await _auth.ensureIdToken();
    final id = Uri.encodeComponent(productId);
    await _api.delete('$path/$id', authorized: true);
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
