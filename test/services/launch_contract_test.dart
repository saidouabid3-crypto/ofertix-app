import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/core/config/api_endpoints.dart';
import 'package:ofertix/services/api_service.dart';
import 'package:ofertix/services/purchase_service.dart';
import 'package:ofertix/services/saved_items_api.dart';

void main() {
  test('premium receipts go to the store routes with the published fields', () {
    expect(ApiEndpoints.premiumGoogle, '/api/premium/google');
    expect(ApiEndpoints.premiumApple, '/api/premium/apple');
    expect(
      PurchaseService.verificationBody(
        productId: 'premium_monthly',
        proof: 'play-token',
        apple: false,
      ),
      {'productId': 'premium_monthly', 'purchaseToken': 'play-token'},
    );
    expect(
      PurchaseService.verificationBody(
        productId: 'premium_monthly',
        proof: 'apple-receipt',
        apple: true,
      ),
      {'productId': 'premium_monthly', 'receiptData': 'apple-receipt'},
    );
  });

  test('saved item lists accept the API envelope and a bare payload', () {
    expect(
      SavedItemsApi.itemsFrom({
        'items': [
          {'productId': 'p1', 'name': 'Shoes'},
        ],
        'count': 1,
      }).single['productId'],
      'p1',
    );
    expect(
      SavedItemsApi.itemsFrom({
        'data': {
          'items': [
            {'productId': 'p2'},
          ],
        },
      }).single['productId'],
      'p2',
    );
  });

  test('offer click opens affiliateUrl and ignores a plain url', () {
    expect(
      ApiService.preferredAffiliateUrl({
        'affiliateUrl': 'https://partner.example/p',
        'url': 'https://shop.example/p',
      }),
      'https://partner.example/p',
    );
    expect(
      ApiService.preferredAffiliateUrl({'url': 'https://shop.example/p'}),
      isNull,
    );
  });

  test('account, blocks, devices, and review paths match the API', () {
    expect(ApiEndpoints.accountExport, '/api/account/export');
    expect(ApiEndpoints.accountDelete, '/api/account/delete');
    expect(ApiEndpoints.moderationBlocks, '/api/moderation/blocks');
    expect(ApiEndpoints.deviceFcmToken, '/api/devices/fcm-token');
    expect(ApiEndpoints.favorites, '/api/favorites');
    expect(ApiEndpoints.watchlist, '/api/watchlist');
    expect(ApiEndpoints.cashback, '/api/cashback');
    expect(ApiEndpoints.adminReview, '/admin/review');
  });
}
