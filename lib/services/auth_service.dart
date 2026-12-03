import 'package:firebase_auth/firebase_auth.dart';

import '../core/errors/app_exception.dart';
import 'api_service.dart';
import 'fcm_token_service.dart';
import 'firebase_service.dart';
import 'push_identity_service.dart';

class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  factory AuthService() => instance;

  final FirebaseAuth _auth = FirebaseService.instance.auth;

  User? get currentUser => _auth.currentUser;

  String? get currentUserId => currentUser?.uid;

  bool get isLoggedIn => currentUser != null;

  Stream<User?> authStateChanges() {
    return _auth.authStateChanges();
  }

  Future<UserCredential> login({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    await _syncToken();

    final uid = credential.user?.uid;
    if (uid != null) {
      // Fire-and-forget — never blocks login flow.
      FcmTokenService.instance.registerForUser(uid);
      PushIdentityService.instance.login(uid);
    }

    return credential;
  }

  Future<UserCredential> register({
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    await _syncToken();

    final uid = credential.user?.uid;
    if (uid != null) {
      // Fire-and-forget — never blocks registration flow.
      FcmTokenService.instance.registerForUser(uid);
      PushIdentityService.instance.login(uid);
    }

    return credential;
  }

  Future<void> logout() async {
    ApiService.instance.clearToken();
    await PushIdentityService.instance.login(null);
    await _auth.signOut();
  }

  Future<void> resetPassword({required String email}) async {
    await _auth.sendPasswordResetEmail(email: email.trim());
  }

  Future<String?> getIdToken() async {
    return await currentUser?.getIdToken();
  }

  /// Keeps the API client in sync with a persisted Firebase session.
  /// Safe to call at startup when nobody is signed in.
  Future<void> syncCachedToken() async {
    final token = await getIdToken();
    ApiService.instance.setToken(token);
  }

  /// Refreshes the Firebase ID token and attaches it to [ApiService].
  /// Protected writes must call this before `authorized: true`.
  Future<void> ensureIdToken() async {
    final token = (await getIdToken())?.trim() ?? '';
    if (token.isEmpty) {
      ApiService.instance.clearToken();
      throw const UnauthorizedException('Please log in to continue.');
    }
    ApiService.instance.setToken(token);
  }

  Future<void> _syncToken() => syncCachedToken();
}
