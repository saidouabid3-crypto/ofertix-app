import 'package:shared_preferences/shared_preferences.dart';

import '../core/config/api_endpoints.dart';
import 'api_service.dart';
import 'auth_service.dart';
import 'saved_items_api.dart';

/// Blocks another member on the server and remembers the id on this phone
/// so their reels and listings disappear immediately.
class BlockService {
  BlockService._();
  static final BlockService instance = BlockService._();

  static const _key = 'blocked_user_ids';

  final ApiService _api = ApiService.instance;
  final AuthService _auth = AuthService.instance;
  final Set<String> _ids = {};
  bool _loaded = false;

  Future<void> _load() async {
    if (_loaded) return;
    _loaded = true;
    final prefs = await SharedPreferences.getInstance();
    _ids.addAll(prefs.getStringList(_key) ?? const []);
    final uid = _auth.currentUserId;
    if (uid == null || uid.trim().isEmpty) return;
    try {
      await _auth.ensureIdToken();
      final response = await _api.get(
        ApiEndpoints.moderationBlocks,
        authorized: true,
      );
      final remote = SavedItemsApi.itemsFrom(response)
          .map((item) => (item['userId'] ?? '').toString().trim())
          .where((id) => id.isNotEmpty);
      _ids
        ..clear()
        ..addAll(remote);
      await prefs.setStringList(_key, _ids.toList());
    } catch (_) {}
  }

  Future<bool> isBlocked(String userId) async {
    await _load();
    return _ids.contains(userId.trim());
  }

  Future<Set<String>> blockedIds() async {
    await _load();
    return Set<String>.from(_ids);
  }

  Future<void> refresh() async {
    _loaded = false;
    _ids.clear();
    await _load();
  }

  Future<void> unblock(String userId) async {
    final id = userId.trim();
    if (id.isEmpty) return;
    await _auth.ensureIdToken();
    await _api.delete(
      '${ApiEndpoints.moderationBlocks}/${Uri.encodeComponent(id)}',
      authorized: true,
    );
    _ids.remove(id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, _ids.toList());
  }

  Future<void> block(String userId, {String reason = ''}) async {
    final id = userId.trim();
    if (id.isEmpty) return;
    await _auth.ensureIdToken();
    await _api.post(
      ApiEndpoints.moderationBlocks,
      authorized: true,
      body: {
        'userId': id,
        if (reason.trim().isNotEmpty) 'reason': reason.trim(),
      },
    );
    _ids.add(id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_key, _ids.toList());
  }
}
