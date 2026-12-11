import 'firebase_service.dart';
import '../models/price_history_model.dart';

class PriceHistoryService {
  static final PriceHistoryService instance = PriceHistoryService();

  static Future<void> addPrice({
    required String productId,
    required double price,
  }) async {
    // The API price job owns history. Client writes are rejected.
    if (productId.trim().isEmpty || price.isNaN) return;
  }

  Future<List<PriceHistoryModel>> getHistory(
    String productId, {
    required String currency,
  }) async {
    final currencyCode = currency.trim().toUpperCase();
    if (productId.trim().isEmpty ||
        !RegExp(r'^[A-Z]{3}$').hasMatch(currencyCode)) {
      return [];
    }
    try {
      final snapshot = await FirebaseService.db
          .collection('price_history')
          .where('productId', isEqualTo: productId)
          .where('currency', isEqualTo: currencyCode)
          .where('priceHistoryVersion', isEqualTo: 2)
          .orderBy('date', descending: true)
          .limit(60)
          .get();

      return snapshot.docs
          .map((doc) => PriceHistoryModel.fromMap(doc.data()))
          .toList();
    } catch (_) {
      return [];
    }
  }
}
