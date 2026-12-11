import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/network/network_checker.dart';

/// Remembers the last home-feed payload so the app can open offline.
class FeedCache {
  FeedCache._();
  static final FeedCache instance = FeedCache._();

  static String _key(String country) =>
      'home_feed_cache_${country.trim().toLowerCase()}';

  Future<void> save(String country, Map<String, dynamic> payload) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(country), jsonEncode(payload));
  }

  Future<Map<String, dynamic>?> read(String country) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(country));
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
    } on FormatException {
      // A damaged saved payload must never prevent an online reload.
    }
    return null;
  }

  Future<bool> get isOffline async => !(await NetworkChecker.hasInternet());
}
