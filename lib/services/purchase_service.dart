import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../core/config/api_endpoints.dart';
import '../core/config/store_flags.dart';
import '../core/errors/app_exception.dart';
import 'api_service.dart';
import 'auth_service.dart';

/// Buys the configured premium product and asks the API to verify the receipt.
///
/// If [StoreFlags.premiumProductId] is empty this service is never shown.
/// A purchase is not treated as premium until the API accepts the receipt.
class PurchaseService {
  PurchaseService({ApiService? api, AuthService? auth, InAppPurchase? store})
    : _api = api ?? ApiService.instance,
      _auth = auth ?? AuthService.instance,
      _store = store ?? InAppPurchase.instance;

  final ApiService _api;
  final AuthService _auth;
  final InAppPurchase _store;

  Future<void> buyPremium() async {
    final productId = StoreFlags.premiumProductId.trim();
    if (productId.isEmpty) {
      throw const NetworkException(
        'Premium is not available yet.',
        code: 'iap_unconfigured',
      );
    }
    final available = await _store.isAvailable();
    if (!available) {
      throw const NetworkException(
        'The store is not available on this device.',
        code: 'store_unavailable',
      );
    }
    final response = await _store.queryProductDetails({productId});
    if (response.productDetails.isEmpty) {
      throw const NetworkException(
        'That product is not set up in the store yet.',
        code: 'product_missing',
      );
    }
    final product = response.productDetails.first;
    final purchase = await _waitForPurchase(product);
    await _verify(productId, purchase);
    if (purchase.pendingCompletePurchase) {
      await _store.completePurchase(purchase);
    }
  }

  Future<PurchaseDetails> _waitForPurchase(ProductDetails product) async {
    final done = _store.purchaseStream.firstWhere((purchases) {
      return purchases.any((purchase) {
        return purchase.productID == product.id &&
            (purchase.status == PurchaseStatus.purchased ||
                purchase.status == PurchaseStatus.error ||
                purchase.status == PurchaseStatus.canceled);
      });
    });
    final started = await _store.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: product),
    );
    if (!started) {
      throw const NetworkException(
        'The store could not start the purchase.',
        code: 'purchase_not_started',
      );
    }
    final purchases = await done.timeout(const Duration(minutes: 5));
    final purchase = purchases.firstWhere(
      (item) => item.productID == product.id,
    );
    if (purchase.status == PurchaseStatus.canceled) {
      throw const NetworkException('Purchase canceled.', code: 'canceled');
    }
    if (purchase.status == PurchaseStatus.error) {
      throw NetworkException(
        purchase.error?.message ?? 'Purchase failed.',
        code: 'purchase_failed',
      );
    }
    return purchase;
  }

  static Map<String, dynamic> verificationBody({
    required String productId,
    required String proof,
    required bool apple,
  }) {
    return apple
        ? {'productId': productId, 'receiptData': proof}
        : {'productId': productId, 'purchaseToken': proof};
  }

  Future<void> _verify(String productId, PurchaseDetails purchase) async {
    await _auth.ensureIdToken();
    final proof = purchase.verificationData.serverVerificationData;
    final apple = !kIsWeb && Platform.isIOS;
    try {
      await _api.post(
        apple ? ApiEndpoints.premiumApple : ApiEndpoints.premiumGoogle,
        authorized: true,
        body: verificationBody(
          productId: productId,
          proof: proof,
          apple: apple,
        ),
      );
    } on NetworkException catch (error) {
      if (error.statusCode == 503) {
        throw const NetworkException(
          'Premium checkout is not available yet.',
          code: 'premium_unavailable',
          statusCode: 503,
        );
      }
      rethrow;
    }
  }
}
