import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../core/config/api_endpoints.dart';
import 'api_service.dart';
import 'auth_service.dart';
import 'firebase_service.dart';

/// Handles FCM token registration and persistence for authenticated users.
///
/// Sends the token to POST /api/devices/fcm-token. The API stores it.
///
/// Guest users (not logged in) are never written to — this service is
/// a no-op for unauthenticated sessions.
class FcmTokenService {
  FcmTokenService._();

  static final FcmTokenService instance = FcmTokenService._();

  final FirebaseMessaging _messaging = FirebaseService.instance.messaging;

  bool _refreshListenerStarted = false;

  /// Start listening for FCM token refreshes.
  ///
  /// Safe to call multiple times — only registers the listener once.
  /// Call this at app startup (e.g. inside NotificationService.initialize()).
  void startRefreshListener() {
    if (_refreshListenerStarted) return;
    _refreshListenerStarted = true;

    _messaging.onTokenRefresh.listen(
      (newToken) async {
        final uid = FirebaseService.instance.currentUserId;
        if (uid != null && uid.isNotEmpty) {
          await _persist(uid, newToken);
        }
      },
      onError: (_) {}, // silent
    );
  }

  /// Fetch the current FCM token and send it to the API.
  ///
  /// Silent on all errors — permission denied, Firebase not ready, or
  /// Firestore write failure never crash the caller.
  Future<void> registerForUser(String uid) async {
    if (uid.trim().isEmpty) return;
    try {
      final token = await _messaging.getToken();
      if (token == null || token.isEmpty) return;
      await _persist(uid, token);
    } catch (_) {
      // Permission denied or messaging not available — do nothing.
    }
  }

  Future<String?> _boundToken(String uid) async {
    final auth = AuthService.instance;
    final user = auth.currentUser;
    if (user == null || user.uid != uid) return null;
    final token = await user.getIdToken();
    if (auth.currentUserId != uid) return null;
    return token;
  }

  Future<void> detachForUser(String uid) async {
    try {
      final token = await _messaging.getToken();
      if (token == null || token.trim().length < 10) return;
      final bearer = await _boundToken(uid);
      if (bearer == null || bearer.isEmpty) return;
      await ApiService.instance.delete(
        ApiEndpoints.deviceFcmToken,
        extraHeaders: {HttpHeaders.authorizationHeader: 'Bearer $bearer'},
        body: {'token': token},
        timeout: const Duration(seconds: 2),
      );
    } catch (_) {
      // Unavailable/older API must not block Firebase logout.
    }
  }

  Future<void> _persist(String uid, String token) async {
    if (uid.trim().isEmpty || token.trim().length < 10) return;
    try {
      final bearer = await _boundToken(uid);
      if (bearer == null || bearer.isEmpty) return;
      await ApiService.instance.post(
        ApiEndpoints.deviceFcmToken,
        extraHeaders: {HttpHeaders.authorizationHeader: 'Bearer $bearer'},
        body: {'token': token, 'platform': _platformLabel},
      );
    } catch (_) {
      // Registration failed — silent.
    }
  }

  static String get _platformLabel {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return 'android';
      case TargetPlatform.iOS:
        return 'ios';
      default:
        return 'other';
    }
  }
}
