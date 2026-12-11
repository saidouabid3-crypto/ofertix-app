import 'app_exception.dart';

/// Maps Firebase Auth failures to stable codes. The raw provider message is
/// not kept: it can include request URLs and the client API key.
AppException authFailure({required String code, String? message}) {
  final raw = (message ?? '').toLowerCase();
  var mapped = code.trim();
  if (mapped.isEmpty || mapped == 'unknown') {
    if (raw.contains('blocked') ||
        raw.contains('api key') ||
        raw.contains('app identifier') ||
        raw.contains('not authorized')) {
      mapped = 'app-not-authorized';
    } else {
      mapped = 'failed';
    }
  }
  return AppException('Sign-in failed.', code: 'firebase_auth_$mapped');
}

const firebaseUnavailable = AppException(
  'Sign-in is unavailable right now.',
  code: 'firebase_unavailable',
);

/// Translation key for a sign-in failure, when one exists.
String? authErrorKey(Object error) {
  if (error is! AppException) return null;
  switch (error.code) {
    case 'firebase_unavailable':
      return 'auth.signInUnavailable';
    case 'firebase_auth_invalid-credential':
    case 'firebase_auth_wrong-password':
    case 'firebase_auth_user-not-found':
    case 'firebase_auth_invalid-email':
      return 'auth.invalidCredentials';
    case 'firebase_auth_user-disabled':
      return 'auth.accountRestrictedMessage';
    case 'firebase_auth_network-request-failed':
      return 'auth.networkRequired';
    case 'firebase_auth_too-many-requests':
      return 'auth.tooManyAttempts';
    case 'firebase_auth_app-not-authorized':
    case 'firebase_auth_invalid-api-key':
    case 'firebase_auth_unauthorized-domain':
      return 'auth.appNotAuthorized';
    default:
      if (error.code?.startsWith('firebase_auth_') == true) {
        return 'auth.signInFailed';
      }
      return null;
  }
}
