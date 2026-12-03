import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/models/price_alert.dart';
import 'package:ofertix/services/image_search_api.dart';
import 'package:ofertix/services/price_alerts_api.dart';

void main() {
  test('image search reads products from several response shapes', () {
    final fromList = ImageSearchApi.parseProducts([
      {'id': 'a', 'name': 'Kettle', 'price': 19.5},
      'skip-me',
    ]);
    expect(fromList, hasLength(1));
    expect(fromList.single.name, 'Kettle');

    final fromEnvelope = ImageSearchApi.parseProducts({
      'products': [
        {'id': 'b', 'title': 'Lamp', 'newPrice': 12},
      ],
    });
    expect(fromEnvelope.single.id, 'b');
    expect(fromEnvelope.single.newPrice, 12);
  });

  test('price alert draft omits an empty target price', () {
    final anyDrop = const PriceAlertDraft(
      productId: 'p1',
      productName: 'Kettle',
      currentPrice: 20,
    ).toJson();
    expect(anyDrop.containsKey('target_price'), isFalse);
    expect(anyDrop['product_id'], 'p1');

    final targeted = const PriceAlertDraft(
      productId: 'p1',
      productName: 'Kettle',
      currentPrice: 20,
      targetPrice: 15,
    ).toJson();
    expect(targeted['target_price'], 15);
  });

  test('price alert list accepts alerts, items, or a bare list', () {
    final alerts = PriceAlertsApi.parseList({
      'alerts': [
        {
          'id': 'al1',
          'product_id': 'p1',
          'product_name': 'Kettle',
          'target_price': 15,
          'current_price': 20,
        },
      ],
    });
    expect(alerts.single.id, 'al1');
    expect(alerts.single.targetPrice, 15);
    expect(alerts.single.currentPrice, 20);

    final anyDrop = PriceAlert.fromJson({
      'id': 'al2',
      'productId': 'p2',
      'name': 'Lamp',
    });
    expect(anyDrop.targetPrice, isNull);
  });
}
