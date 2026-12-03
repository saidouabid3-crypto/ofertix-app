import '../core/config/api_endpoints.dart';
import '../core/json/json_readers.dart';
import 'api_service.dart';
import 'auth_service.dart';

/// Deletes or exports the signed-in account through the API.
///
/// Firebase Auth deletion still happens on the device after the API accepts
/// the delete, because only the signed-in client can remove that user.
class AccountApi {
  AccountApi({ApiService? api, AuthService? auth})
    : _api = api ?? ApiService.instance,
      _auth = auth ?? AuthService.instance;

  final ApiService _api;
  final AuthService _auth;

  Future<void> deleteAccount() async {
    await _auth.ensureIdToken();
    await _api.post(ApiEndpoints.accountDelete, authorized: true, body: {});
  }

  Future<Map<String, dynamic>> exportAccount() async {
    await _auth.ensureIdToken();
    final decoded = await _api.get(
      ApiEndpoints.accountExport,
      authorized: true,
    );
    return JsonReaders.asMap(decoded) ?? <String, dynamic>{};
  }
}
