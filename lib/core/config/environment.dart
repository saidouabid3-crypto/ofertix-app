import 'package:flutter_dotenv/flutter_dotenv.dart';

class Environment {
  /// Build-time override. Wins over the bundled `.env.example` value.
  static const String apiUrlFromDefine = String.fromEnvironment('API_URL');
  static const String firebaseProjectIdFromDefine = String.fromEnvironment(
    'FIREBASE_PROJECT_ID',
  );
  static const String oneSignalAppIdFromDefine = String.fromEnvironment(
    'ONESIGNAL_APP_ID',
  );
  static const String amazonTagFromDefine = String.fromEnvironment(
    'AMAZON_AFFILIATE_TAG',
  );
  static const String privacyPolicyUrlFromDefine = String.fromEnvironment(
    'PRIVACY_POLICY_URL',
  );
  static const String termsUrlFromDefine = String.fromEnvironment('TERMS_URL');
  static const String supportEmailFromDefine = String.fromEnvironment(
    'SUPPORT_EMAIL',
  );

  static String _read(String key, String fromDefine) {
    final defined = fromDefine.trim();
    if (defined.isNotEmpty) return defined;
    try {
      if (!dotenv.isInitialized) return '';
      return (dotenv.env[key] ?? '').trim();
    } catch (_) {
      return '';
    }
  }

  static String get apiUrl => _read('API_URL', apiUrlFromDefine);

  static String get firebaseProjectId =>
      _read('FIREBASE_PROJECT_ID', firebaseProjectIdFromDefine);

  static String get oneSignalAppId =>
      _read('ONESIGNAL_APP_ID', oneSignalAppIdFromDefine);

  static String get amazonTag =>
      _read('AMAZON_AFFILIATE_TAG', amazonTagFromDefine);

  static String get privacyPolicyUrl =>
      _read('PRIVACY_POLICY_URL', privacyPolicyUrlFromDefine);

  static String get termsUrl => _read('TERMS_URL', termsUrlFromDefine);

  static String get supportEmail =>
      _read('SUPPORT_EMAIL', supportEmailFromDefine);
}
