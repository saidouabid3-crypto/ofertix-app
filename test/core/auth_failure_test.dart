import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/core/errors/auth_failure.dart';

void main() {
  test('a skipped Firebase startup is not reported as please log in', () {
    expect(authErrorKey(firebaseUnavailable), 'auth.signInUnavailable');
    expect(firebaseUnavailable.message, isNot('Please log in to continue.'));
  });

  test('wrong email or password stays a credential error', () {
    final error = authFailure(code: 'invalid-credential');
    expect(authErrorKey(error), 'auth.invalidCredentials');
  });

  test('an Android client blocked by the API key is an authorization error', () {
    final error = authFailure(
      code: 'unknown',
      message:
          'An internal error has occurred. [ Requests from this Android client application com.ofertix.app are blocked. ]',
    );
    expect(error.code, 'firebase_auth_app-not-authorized');
    expect(authErrorKey(error), 'auth.appNotAuthorized');
    expect(error.message, isNot(contains('AIza')));
  });

  test('a provider URL is not copied into the message', () {
    final error = authFailure(
      code: 'network-request-failed',
      message:
          'https://identitytoolkit.googleapis.com/v1/accounts?key=AIzaSecret',
    );
    expect(authErrorKey(error), 'auth.networkRequired');
    expect(error.message, isNot(contains('AIza')));
    expect(error.message, isNot(contains('identitytoolkit')));
  });
}
