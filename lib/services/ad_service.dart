import '../core/ads/banner_session_cache.dart';
import '../core/config/api_endpoints.dart';
import '../models/ad_banner_model.dart';
import 'api_service.dart';

/// Active banners from `GET /ads/banners`. The phone does not read `ads`.
class AdService {
  AdService({ApiService? api}) : _api = api ?? ApiService.instance;

  final ApiService _api;

  Stream<List<AdBannerModel>> watchActiveAds({
    String placement = 'home_top',
    int limit = 5,
    String? country,
  }) {
    return Stream.fromFuture(
      loadActiveAds(placement: placement, limit: limit, country: country),
    );
  }

  Future<List<AdBannerModel>> loadActiveAds({
    String placement = 'home_top',
    int limit = 5,
    String? country,
  }) {
    final countryCode = country?.trim().toLowerCase() ?? '';
    final bounded = limit.clamp(1, 50);
    final cacheKey = 'banners|$placement|$countryCode|$bounded';
    return BannerSessionCache.instance.getOrLoad(cacheKey, () async {
      try {
        final response = await _api.get(
          ApiEndpoints.adsBanners,
          queryParameters: {
            'placement': placement,
            'limit': bounded,
            if (countryCode.isNotEmpty) 'country': countryCode,
          },
        );
        return bannersFromResponse(response);
      } catch (_) {
        return <AdBannerModel>[];
      }
    });
  }

  static List<AdBannerModel> bannersFromResponse(dynamic response) {
    final raw = response is Map
        ? (response['items'] ?? response['data'])
        : response;
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((item) => AdBannerModel.fromMap(Map<String, dynamic>.from(item)))
        .where((ad) => ad.hasValidLink)
        .toList(growable: false);
  }
}
