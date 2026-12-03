import '../core/config/api_endpoints.dart';
import '../core/errors/app_exception.dart';
import '../core/json/json_readers.dart';
import '../models/price_alert.dart';
import 'api_service.dart';
import 'auth_service.dart';

/// Backend price-drop alerts.
///
/// Paths live in [ApiEndpoints] so they can move without touching screens.
class PriceAlertsApi {
  PriceAlertsApi({ApiService? api, AuthService? auth})
    : _api = api ?? ApiService.instance,
      _auth = auth ?? AuthService.instance;

  final ApiService _api;
  final AuthService _auth;

  Future<List<PriceAlert>> list() async {
    await _auth.ensureIdToken();
    final decoded = await _api.get(ApiEndpoints.priceAlerts, authorized: true);
    return parseList(decoded);
  }

  Future<PriceAlert> create(PriceAlertDraft draft) async {
    if (draft.productId.trim().isEmpty) {
      throw const NetworkException(
        'This product cannot be watched yet.',
        code: 'missing_product',
      );
    }
    await _auth.ensureIdToken();
    final decoded = await _api.post(
      ApiEndpoints.priceAlerts,
      authorized: true,
      body: draft.toJson(),
    );
    final alert = parseOne(decoded);
    if (alert.id.isEmpty) {
      throw const NetworkException(
        'The alert was saved without an id.',
        code: 'missing_alert_id',
      );
    }
    return alert;
  }

  Future<PriceAlert> update(String alertId, Map<String, dynamic> body) async {
    final id = alertId.trim();
    if (id.isEmpty) {
      throw const NetworkException('Missing alert.', code: 'missing_alert_id');
    }
    await _auth.ensureIdToken();
    final decoded = await _api.patch(
      ApiEndpoints.priceAlert(id),
      authorized: true,
      body: body,
    );
    return parseOne(decoded);
  }

  Future<void> delete(String alertId) async {
    final id = alertId.trim();
    if (id.isEmpty) {
      throw const NetworkException('Missing alert.', code: 'missing_alert_id');
    }
    await _auth.ensureIdToken();
    await _api.delete(ApiEndpoints.priceAlert(id), authorized: true);
  }

  static List<PriceAlert> parseList(dynamic decoded) {
    final maps = JsonReaders.asMapList(decoded);
    if (maps.isEmpty) {
      final map = JsonReaders.asMap(decoded);
      final nested = map?['alerts'] ?? map?['items'] ?? map?['data'];
      return JsonReaders.asMapList(nested).map(PriceAlert.fromJson).toList();
    }
    return maps.map(PriceAlert.fromJson).toList();
  }

  static PriceAlert parseOne(dynamic decoded) {
    final map = JsonReaders.asMap(decoded);
    if (map == null) {
      throw const NetworkException(
        'The server returned an unexpected alert.',
        code: 'bad_payload',
      );
    }
    final nested = JsonReaders.asMap(map['alert'] ?? map['data']);
    return PriceAlert.fromJson(nested ?? map);
  }
}
