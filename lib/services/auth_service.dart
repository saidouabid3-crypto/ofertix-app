import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../core/errors/app_exception.dart';
import '../core/errors/auth_failure.dart';
import '../firebase_options.dart';
import 'api_service.dart';
import 'fcm_token_service.dart';
import 'push_identity_service.dart';

class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  factory AuthService() => instance;

  /// Null when [Firebase.initializeApp] was skipped or timed out.
  FirebaseAuth? get _auth {
    if (Firebase.apps.isEmpty) return null;
    return FirebaseAuth.instance;
  }

  User? get currentUser => _auth?.currentUser;

  String? get currentUserId => currentUser?.uid;

  bool get isLoggedIn => currentUser != null;

  Stream<User?> authStateChanges() {
    final auth = _auth;
    if (auth == null) return const Stream<User?>.empty();
    return auth.authStateChanges();
  }

  /// Startup gives Firebase a few seconds, then opens the app anyway.
  /// Sign-in tries again instead of treating that skip as "not logged in".
  Future<FirebaseAuth> _requireAuth() async {
    if (Firebase.apps.isEmpty) {
      try {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        ).timeout(const Duration(seconds: 20));
      } catch (_) {}
    }
    final auth = _auth;
    if (auth == null) throw firebaseUnavailable;
    return auth;
  }

  Future<T> _call<T>(Future<T> Function(FirebaseAuth auth) action) async {
    final auth = await _requireAuth();
    try {
      return await action(auth);
    } on FirebaseAuthException catch (error) {
      throw authFailure(code: error.code, message: error.message);
    }
  }

  Future<UserCredential> login({
    required String email,
    required String password,
  }) async {
    final credential = await _call(
      (auth) => auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      ),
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
    final credential = await _call(
      (auth) => auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      ),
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
    final uid = currentUserId;
    ApiService.instance.clearToken();
    if (uid != null) {
      try {
        await FcmTokenService.instance
            .detachForUser(uid)
            .timeout(const Duration(seconds: 3));
      } catch (_) {}
    }
    try {
      await _auth?.signOut();
    } finally {
      ApiService.instance.clearToken();
    }
    try {
      await PushIdentityService.instance
          .login(null)
          .timeout(const Duration(seconds: 2));
    } catch (_) {
      // Push logout and slow vendor SDKs do not keep the local user signed in.
    }
  }

  Future<void> resetPassword({required String email}) async {
    await _call((auth) => auth.sendPasswordResetEmail(email: email.trim()));
  }

  Future<String?> getIdToken() async {
    return await currentUser?.getIdToken();
  }

  /// Keeps the API client in sync with a persisted Firebase session.
  /// Safe to call at startup when nobody is signed in.
  Future<void> syncCachedToken() async {
    final user = currentUser;
    final token = await user?.getIdToken();
    if (currentUserId == user?.uid) ApiService.instance.setToken(token);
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
