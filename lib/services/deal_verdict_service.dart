import '../core/config/api_endpoints.dart';
import '../core/network/ai_language.dart';
import '../core/network/locale_resolver.dart';
import '../models/deal_verdict.dart';
import 'api_service.dart';
import 'settings_service.dart';

class DealVerdictService {
  DealVerdictService._();

  static final DealVerdictService instance = DealVerdictService._();

  final Map<String, DealVerdict> _cache = {};

  Future<DealVerdict> getForProduct(String productId) async {
    final country = await SettingsService.instance.getCountry();
    final language = await SettingsService.instance.getLanguage();
    LocaleResolver.instance.update(
      languageCode: language,
      countryCode: country,
    );
    final cacheKey = '${productId}_${country}_$language';
    final cached = _cache[cacheKey];
    if (cached != null) return cached;
    final response = await ApiService.instance.get(
      AiLanguage.withLang(
        ApiEndpoints.productDealVerdict(productId, country),
        language,
      ),
    );
    if (response is! Map) {
      throw const FormatException('Invalid deal verdict response');
    }
    final verdict = DealVerdict.fromMap(Map<String, dynamic>.from(response));
    _cache[cacheKey] = verdict;
    return verdict;
  }
}
