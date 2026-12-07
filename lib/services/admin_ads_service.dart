import 'dart:async';

import '../core/ads/banner_session_cache.dart';
import '../core/config/api_endpoints.dart';
import '../models/ofertix_ad_model.dart';
import 'api_service.dart';
import 'auth_service.dart';
import 'profile_service.dart';

/// Banner admin and the public banner feed.
///
/// Display uses `GET /ads/banners`. Edits use `/admin/ads`. Neither path
/// reads or writes the Firestore `ads` collection.
class AdminAdsService {
  AdminAdsService._();

  static final AdminAdsService instance = AdminAdsService._();

  final ApiService _api = ApiService.instance;
  final AuthService _auth = AuthService.instance;

  /// Looked up on use. Constructing [ProfileService] touches Firestore, and
  /// Home must be able to ask for banners when Firebase startup was skipped.
  ProfileService get _profileService => ProfileService.instance;
  final StreamController<int> _refresh = StreamController<int>.broadcast();
  int _generation = 0;

  Stream<List<OfertixAdModel>> watchAds({OfertixAdPlacement? placement}) {
    return _watch(() => _listAdmin(placement: placement));
  }

  Stream<List<OfertixAdModel>> watchLiveAds({
    required OfertixAdPlacement placement,
    String countryCode = 'es',
  }) {
    return _watch(
      () => _listPublic(placement: placement, countryCode: countryCode),
    );
  }

  Future<void> createAd(OfertixAdModel ad) async {
    await _assertAdmin();
    _validate(ad);
    await _auth.ensureIdToken();
    await _api.post(
      ApiEndpoints.adminAds,
      authorized: true,
      body: ad.toApiBody(creating: true),
    );
    _notify();
  }

  Future<void> updateAd(OfertixAdModel ad) async {
    await _assertAdmin();
    if (ad.id.trim().isEmpty) throw Exception('Ad id is required.');
    _validate(ad);
    await _auth.ensureIdToken();
    await _api.patch(
      ApiEndpoints.adminAd(ad.id.trim()),
      authorized: true,
      body: ad.toApiBody(creating: false),
    );
    _notify();
  }

  Future<void> setActive(String adId, bool active) async {
    await _assertAdmin();
    await _auth.ensureIdToken();
    await _api.patch(
      ApiEndpoints.adminAd(adId.trim()),
      authorized: true,
      body: {'isActive': active},
    );
    _notify();
  }

  Future<void> deleteAd(String adId) async {
    await _assertAdmin();
    final cleanId = adId.trim();
    if (cleanId.isEmpty) throw Exception('Ad id is required.');
    await _auth.ensureIdToken();
    await _api.delete(ApiEndpoints.adminAd(cleanId), authorized: true);
    _notify();
  }

  Future<void> deleteAds(List<String> adIds) async {
    final cleanIds = adIds
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet();
    for (final id in cleanIds) {
      await deleteAd(id);
    }
  }

  Future<void> registerImpression(String adId) async {
    if (!BannerSessionCache.instance.claimImpression(adId)) return;
    try {
      await _api.post(ApiEndpoints.adsImpression, body: {'slot': adId.trim()});
    } catch (_) {}
  }

  Future<void> registerClick(String adId) async {
    if (adId.trim().isEmpty) return;
    try {
      await _api.post(ApiEndpoints.adsClick, body: {'slot': adId.trim()});
    } catch (_) {}
  }

  Future<List<OfertixAdModel>> _listAdmin({
    OfertixAdPlacement? placement,
  }) async {
    await _auth.ensureIdToken();
    final response = await _api.get(
      ApiEndpoints.adminAds,
      authorized: true,
      queryParameters: {
        if (placement != null)
          'placement': OfertixAdModel.placementKey(placement),
        'limit': 100,
      },
    );
    return OfertixAdModel.listFromResponse(response);
  }

  Future<List<OfertixAdModel>> _listPublic({
    required OfertixAdPlacement placement,
    required String countryCode,
  }) {
    final placementKey = OfertixAdModel.placementKey(placement);
    final country = countryCode.trim().toLowerCase();
    final cacheKey = 'public|$placementKey|$country';
    return BannerSessionCache.instance.getOrLoad(cacheKey, () async {
      try {
        final response = await _api.get(
          ApiEndpoints.adsBanners,
          queryParameters: {
            'placement': placementKey,
            if (country.isNotEmpty) 'country': country,
            'limit': 20,
          },
        );
        return OfertixAdModel.listFromResponse(response);
      } catch (_) {
        return <OfertixAdModel>[];
      }
    });
  }

  Stream<List<OfertixAdModel>> _watch(
    Future<List<OfertixAdModel>> Function() load,
  ) {
    late final StreamController<List<OfertixAdModel>> controller;
    StreamSubscription<int>? subscription;
    controller = StreamController<List<OfertixAdModel>>(
      onListen: () async {
        Future<void> emit() async {
          try {
            final items = await load();
            if (!controller.isClosed) controller.add(items);
          } catch (error, stack) {
            if (!controller.isClosed) controller.addError(error, stack);
          }
        }

        await emit();
        subscription = _refresh.stream.listen((_) => emit());
      },
      onCancel: () => subscription?.cancel(),
    );
    return controller.stream;
  }

  void _notify() {
    if (!_refresh.isClosed) _refresh.add(++_generation);
  }

  Future<void> _assertAdmin() async {
    final isAdmin = await _profileService.isCurrentUserAdmin();
    if (!isAdmin) throw Exception('Admin access required.');
  }

  void _validate(OfertixAdModel ad) {
    if (ad.title.trim().isEmpty) throw Exception('Title is required.');
    if (ad.trackingUrl.trim().isEmpty) {
      throw Exception('Tracking URL is required.');
    }
    final uri = Uri.tryParse(ad.trackingUrl.trim());
    if (uri == null || !uri.hasScheme || !uri.hasAuthority) {
      throw Exception('Tracking URL is not valid.');
    }
    if (ad.type == OfertixAdType.video && ad.mediaUrl.trim().isEmpty) {
      throw Exception('Video ads require a video URL or uploaded video.');
    }
    if (ad.priority < 0 || ad.priority > 9999) {
      throw Exception('Priority must be between 0 and 9999.');
    }
    if (ad.endAt != null &&
        ad.startAt != null &&
        ad.endAt!.isBefore(ad.startAt!)) {
      throw Exception('End date must be after start date.');
    }
  }
}
