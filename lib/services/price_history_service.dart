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

  Future<List<PriceHistoryModel>> getHistory(String productId) async {
    try {
      final snapshot = await FirebaseService.products()
          .doc(productId)
          .collection('price_history')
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
