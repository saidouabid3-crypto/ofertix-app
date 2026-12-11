import 'dart:io';

import '../core/config/api_endpoints.dart';
import '../core/errors/app_exception.dart';
import '../core/json/json_readers.dart';
import 'api_service.dart';
import 'auth_service.dart';

/// Deletes or exports the signed-in account through the API.
///
/// The API is responsible for deleting both the data and the Auth account.
class AccountApi {
  AccountApi({ApiService? api, AuthService? auth})
    : _api = api ?? ApiService.instance,
      _auth = auth ?? AuthService.instance;

  final ApiService _api;
  final AuthService _auth;

  Future<void> deleteAccount({required String freshIdToken}) async {
    final token = freshIdToken.trim();
    if (token.isEmpty) {
      throw const UnauthorizedException('Please confirm your sign-in again.');
    }
    final result = await _api.post(
      ApiEndpoints.accountDelete,
      extraHeaders: {HttpHeaders.authorizationHeader: 'Bearer $token'},
      timeout: const Duration(seconds: 60),
    );
    final response = JsonReaders.asMap(result);
    if (response?['ok'] != true || response?['authDeleted'] != true) {
      throw const ServerException(
        'The server did not confirm account deletion.',
      );
    }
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
