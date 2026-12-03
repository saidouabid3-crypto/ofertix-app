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
  }) async {
    try {
      final response = await _api.get(
        ApiEndpoints.adsBanners,
        queryParameters: {
          'placement': placement,
          'limit': limit.clamp(1, 50),
          if (country != null && country.trim().isNotEmpty)
            'country': country.trim(),
        },
      );
      return bannersFromResponse(response);
    } catch (_) {
      return const [];
    }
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
