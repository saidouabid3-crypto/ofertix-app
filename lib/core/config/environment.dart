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

  static const String defaultPrivacyPolicyUrl =
      'https://alvenook.com/privacidad/';
  static const String defaultTermsUrl = 'https://alvenook.com/terminos/';
  static const String defaultSupportEmail = 'ofertix.app.help@gmail.com';
  static const String defaultDeleteAccountUrl =
      'https://alvenook.com/eliminar-cuenta/';

  static String _orDefault(String value, String fallback) =>
      value.trim().isEmpty ? fallback : value.trim();

  static String get privacyPolicyUrl =>
      privacyFor(languageCode: 'es');

  static String get termsUrl => termsFor(languageCode: 'es');

  /// Hosted page for [languageCode] (`es`, `en`, `fr`, `ar`).
  /// A non-empty `PRIVACY_POLICY_URL` replaces every language.
  static String privacyFor({required String languageCode}) {
    return _localized(
      languageCode: languageCode,
      override: _read('PRIVACY_POLICY_URL', privacyPolicyUrlFromDefine),
      es: defaultPrivacyPolicyUrl,
      en: 'https://alvenook.com/en/privacy/',
      fr: 'https://alvenook.com/fr/confidentialite/',
      ar: 'https://alvenook.com/ar/privacy/',
    );
  }

  static String termsFor({required String languageCode}) {
    return _localized(
      languageCode: languageCode,
      override: _read('TERMS_URL', termsUrlFromDefine),
      es: defaultTermsUrl,
      en: 'https://alvenook.com/en/terms/',
      fr: 'https://alvenook.com/fr/conditions/',
      ar: 'https://alvenook.com/ar/terms/',
    );
  }

  static String deleteAccountFor({required String languageCode}) {
    return _localized(
      languageCode: languageCode,
      override: '',
      es: defaultDeleteAccountUrl,
      en: 'https://alvenook.com/en/delete-account/',
      fr: 'https://alvenook.com/fr/supprimer-compte/',
      ar: 'https://alvenook.com/ar/delete-account/',
    );
  }

  static String _localized({
    required String languageCode,
    required String override,
    required String es,
    required String en,
    required String fr,
    required String ar,
  }) {
    final custom = override.trim();
    if (custom.isNotEmpty) return custom;
    switch (languageCode.trim().toLowerCase()) {
      case 'en':
        return en;
      case 'fr':
        return fr;
      case 'ar':
        return ar;
      default:
        return es;
    }
  }

  static String get supportEmail => _orDefault(
    _read('SUPPORT_EMAIL', supportEmailFromDefine),
    defaultSupportEmail,
  );

  static String get deleteAccountUrl => deleteAccountFor(languageCode: 'es');
}
