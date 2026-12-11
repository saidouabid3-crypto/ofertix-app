import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/models/price_history_model.dart';
import 'package:ofertix/models/product.dart';
import 'package:ofertix/services/price_truth_service.dart';

void main() {
  test('price history keeps the point currency from Firestore', () {
    final point = PriceHistoryModel.fromMap({
      'price': 19.95,
      'date': '2026-12-10T00:00:00Z',
      'currency': ' usd ',
    });
    expect(point.price, 19.95);
    expect(point.currency, 'USD');
  });

  test('a US product ignores EUR, missing and invalid history prices', () {
    final product = Product.fromMap({
      'name': 'US offer',
      'newPrice': 20,
      'oldPrice': 40,
      'currency': 'USD',
    }, 'p1');
    final date = DateTime.utc(2026, 12, 10);
    final result = PriceTruthService.instance.analyzeWithHistory(product, [
      PriceHistoryModel(price: 2, date: date, currency: 'EUR'),
      PriceHistoryModel(price: 1, date: date),
      PriceHistoryModel(price: double.infinity, date: date, currency: 'USD'),
      PriceHistoryModel(price: 25, date: date, currency: 'usd'),
      PriceHistoryModel(price: 30, date: date, currency: 'USD'),
      PriceHistoryModel(price: 35, date: date, currency: 'USD'),
    ]);
    expect(result.historyPoints, 3);
    expect(result.bestPrice, 25);
    expect(result.averagePrice, 30);
    expect(result.currency, 'USD');
  });
}
