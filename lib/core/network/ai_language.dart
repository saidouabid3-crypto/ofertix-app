import '../localization/language_config.dart';
import 'locale_resolver.dart';

/// Resolves the app language sent to AI routes.
///
/// Callers sometimes pass `auto`. The backend then answers in its default
/// language and the UI shows a raw key. This always sends a real language
/// code, both as `language` in the body and as the `lang` query parameter.
class AiLanguage {
  AiLanguage._();

  static String resolve(String? requested) {
    final raw = (requested ?? '').trim().toLowerCase();
    if (raw.isEmpty || raw == 'auto') {
      return LocaleResolver.instance.languageCode;
    }
    final normalized = LanguageConfig.normalize(raw);
    LocaleResolver.instance.update(languageCode: normalized);
    return normalized;
  }

  static String withLang(String endpoint, String? language) {
    final lang = resolve(language);
    final parsed = Uri.parse(endpoint.startsWith('/') ? endpoint : '/$endpoint');
    final params = Map<String, String>.from(parsed.queryParameters);
    params['lang'] = lang;
    return parsed.replace(queryParameters: params).toString();
  }
}
