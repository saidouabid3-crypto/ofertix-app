import 'dart:io';

import '../core/config/api_endpoints.dart';
import '../core/errors/app_exception.dart';
import 'api_service.dart';
import 'auth_service.dart';
import 'saved_items_api.dart';

typedef _BlockRequest =
    Future<dynamic> Function(
      String method,
      String path,
      Map<String, String> headers,
      Map<String, dynamic>? body,
    );

/// Account-owned block state. The API is the source of truth; block lists are
/// intentionally not written to device-wide storage.
class BlockService {
  BlockService({
    required String? Function() currentUserId,
    required Future<String?> Function() getToken,
    required _BlockRequest request,
  }) : _currentUserId = currentUserId,
       _getToken = getToken,
       _request = request;

  static final BlockService instance = BlockService(
    currentUserId: () => AuthService.instance.currentUserId,
    getToken: () => AuthService.instance.getIdToken(),
    request: (method, path, headers, body) {
      final api = ApiService.instance;
      return switch (method) {
        'GET' => api.get(path, extraHeaders: headers),
        'POST' => api.post(path, extraHeaders: headers, body: body),
        'DELETE' => api.delete(path, extraHeaders: headers),
        _ => throw ArgumentError.value(method, 'method'),
      };
    },
  );

  final String? Function() _currentUserId;
  final Future<String?> Function() _getToken;
  final _BlockRequest _request;

  static const _signedOut = UnauthorizedException('Please log in to continue.');

  Future<dynamic> _forAccount(
    String? uid,
    String method,
    String path, [
    Map<String, dynamic>? body,
  ]) async {
    if (uid == null || uid.trim().isEmpty || uid != _currentUserId()) {
      throw _signedOut;
    }
    final token = (await _getToken())?.trim() ?? '';
    if (uid != _currentUserId() || token.isEmpty) throw _signedOut;
    final result = await _request(method, path, {
      HttpHeaders.authorizationHeader: 'Bearer $token',
    }, body);
    if (uid != _currentUserId()) throw _signedOut;
    return result;
  }

  Future<Set<String>> blockedIds() async {
    final uid = _currentUserId();
    if (uid == null || uid.trim().isEmpty) return {};
    final result = await _forAccount(uid, 'GET', ApiEndpoints.moderationBlocks);
    return SavedItemsApi.itemsFrom(result)
        .map((item) => (item['userId'] ?? '').toString().trim())
        .where((id) => id.isNotEmpty)
        .toSet();
  }

  Future<void> unblock(String userId) async {
    final id = userId.trim();
    if (id.isEmpty) return;
    await _forAccount(
      _currentUserId(),
      'DELETE',
      '${ApiEndpoints.moderationBlocks}/${Uri.encodeComponent(id)}',
    );
  }

  Future<void> block(String userId, {String reason = ''}) async {
    final id = userId.trim();
    if (id.isEmpty) return;
    await _forAccount(_currentUserId(), 'POST', ApiEndpoints.moderationBlocks, {
      'userId': id,
      if (reason.trim().isNotEmpty) 'reason': reason.trim(),
    });
  }
}
