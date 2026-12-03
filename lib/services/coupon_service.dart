import '../core/errors/app_exception.dart';
import '../core/json/json_readers.dart';
import '../core/network/api_client.dart';
import '../models/coupon_model.dart';
import 'auth_service.dart';

/// Coupons service routed through the unified, locale-aware transport.
class CouponService {
  CouponService._();

  static final CouponService instance = CouponService._();

  final ApiService _api = ApiService.instance;
  final AuthService _auth = AuthService.instance;

  Future<List<CouponModel>> listCoupons({
    String? country,
    String? store,
  }) async {
    final decoded = await _api.get(
      ApiEndpoints.coupons,
      queryParameters: {
        if (country != null && country.trim().isNotEmpty) 'country': country,
        if (store != null && store.trim().isNotEmpty) 'store': store,
      },
    );

    return JsonReaders.asMapList(decoded).map(CouponModel.fromJson).toList();
  }

  Future<CouponModel> createCoupon({
    required String title,
    required String code,
    required String store,
    String description = '',
    String country = 'ES',
    String currency = 'EUR',
    String discountLabel = '',
    String? expiresAt,
    String? sourceUrl,
  }) async {
    await _auth.ensureIdToken();
    final decoded = await _api.post(
      ApiEndpoints.coupons,
      authorized: true,
      body: {
        'title': title,
        'code': code,
        'store': store,
        'description': description,
        'country': country,
        'currency': currency,
        'discount_label': discountLabel,
        'expires_at': expiresAt,
        'source_url': sourceUrl,
        'created_by': _auth.currentUserId ?? 'mobile_user',
      },
    );

    return CouponModel.fromJson(_requireCoupon(decoded));
  }

  Future<CouponModel> verifyCoupon({
    required String couponId,
    required bool works,
  }) async {
    await _auth.ensureIdToken();
    final decoded = await _api.post(
      ApiEndpoints.couponVerify(couponId),
      authorized: true,
      body: {'user_id': _auth.currentUserId ?? 'mobile_user', 'works': works},
    );

    return CouponModel.fromJson(_requireCoupon(decoded));
  }

  Map<String, dynamic> _requireCoupon(dynamic decoded) {
    final map = JsonReaders.asMap(decoded);
    if (map == null) {
      throw const NetworkException(
        'The server returned an unexpected coupon.',
        code: 'bad_payload',
      );
    }
    return map;
  }
}
