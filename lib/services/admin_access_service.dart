import 'dart:io';

import '../core/config/api_endpoints.dart';
import 'api_service.dart';
import 'auth_service.dart';

typedef AdminTokenReader = Future<String?> Function();

/// Ask the same server-side gate that protects admin actions. A locally
/// visible profile field is neither required nor sufficient for access.
class AdminAccessService {
  AdminAccessService({
    required ApiService api,
    required String? Function() currentUid,
    required AdminTokenReader readToken,
  }) : _api = api,
       _currentUid = currentUid,
       _readToken = readToken;

  static final instance = AdminAccessService(
    api: ApiService.instance,
    currentUid: () => AuthService.instance.currentUserId,
    readToken: () async => AuthService.instance.currentUser?.getIdToken(),
  );

  final ApiService _api;
  final String? Function() _currentUid;
  final AdminTokenReader _readToken;

  Future<bool> canAccess({String? expectedUid}) async {
    final uid = expectedUid ?? _currentUid();
    if (uid == null || uid != _currentUid()) return false;
    try {
      final token = (await _readToken())?.trim();
      if (token == null || token.isEmpty || uid != _currentUid()) return false;
      final data = await _api.get(
        ApiEndpoints.setupAdmin,
        extraHeaders: {HttpHeaders.authorizationHeader: 'Bearer $token'},
        timeout: const Duration(seconds: 25),
      );
      return uid == _currentUid() && data is Map && data['ok'] == true;
    } catch (_) {
      // Unavailable/denied is not an entitlement. The backend still protects
      // every admin request; no local profile fallback and no guest access.
      return false;
    }
  }
}
