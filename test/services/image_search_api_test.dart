import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:ofertix/core/errors/app_exception.dart';
import 'package:ofertix/models/price_alert.dart';
import 'package:ofertix/services/image_search_api.dart';
import 'package:ofertix/services/price_alerts_api.dart';

void main() {
  test('image search reads the visual-search product list', () {
    final matches = ImageSearchApi.parseProducts({
      'query': 'wireless charger',
      'currency': 'MAD',
      'count': 1,
      'products': [
        {'id': 'p1', 'name': 'Wireless charger', 'newPrice': 17},
      ],
    });
    expect(matches.single.id, 'p1');
    expect(matches.single.newPrice, 17);
  });

  test('503 from visual search becomes a friendly message', () {
    final error = ImageSearchApi.friendlyError(
      const ServerException(
        'Visual search is not configured.',
        statusCode: 503,
      ),
    );
    expect(error, isA<NetworkException>());
    expect(error.message, ImageSearchApi.unavailableMessage);
    expect((error as NetworkException).statusCode, 503);
  });

  test('photos over 5 MB are compressed to a jpeg the API accepts', () {
    final tiny = img.Image(width: 8, height: 8);
    img.fill(tiny, color: img.ColorRgb8(12, 80, 200));
    final jpg = Uint8List.fromList(img.encodeJpg(tiny));
    final padded = Uint8List(ImageSearchApi.maxBytes + 64);
    padded.setRange(0, jpg.length, jpg);

    final prepared = ImageSearchApi.prepareUpload(padded, 'phone.jpg');

    expect(prepared.bytes.length, lessThanOrEqualTo(ImageSearchApi.maxBytes));
    expect(prepared.mime, 'image/jpeg');
    expect(prepared.filename, 'phone.jpg');
    expect(prepared.bytes[0], 0xFF);
    expect(prepared.bytes[1], 0xD8);
  });

  test('a small png is uploaded unchanged', () {
    final picture = img.Image(width: 4, height: 4);
    img.fill(picture, color: img.ColorRgb8(1, 2, 3));
    final png = Uint8List.fromList(img.encodePng(picture));

    final prepared = ImageSearchApi.prepareUpload(png, 'shot.png');

    expect(prepared.mime, 'image/png');
    expect(prepared.bytes, png);
  });

  test('price alert body matches the backend fields', () {
    final anyDrop = const PriceAlertDraft(
      productId: 'p1',
      productName: 'Kettle',
      currentPrice: 20,
      currency: 'eur',
      country: 'ES',
    ).toJson();
    expect(anyDrop.keys.toSet(), {'productId', 'currency', 'countryCode'});
    expect(anyDrop['productId'], 'p1');
    expect(anyDrop['currency'], 'EUR');
    expect(anyDrop['countryCode'], 'es');

    final targeted = const PriceAlertDraft(
      productId: 'p1',
      productName: 'Kettle',
      targetPrice: 15,
    ).toJson();
    expect(targeted['targetPrice'], 15);
  });

  test('price alert responses use items and a nested alert', () {
    final alerts = PriceAlertsApi.parseList({
      'items': [
        {
          'id': 'al1',
          'productId': 'p1',
          'productName': 'Kettle',
          'productImage': 'https://example.com/k.jpg',
          'targetPrice': 15,
          'currentPrice': 20,
          'currency': 'EUR',
          'countryCode': 'es',
        },
      ],
      'count': 1,
    });
    expect(alerts.single.id, 'al1');
    expect(alerts.single.targetPrice, 15);
    expect(alerts.single.currentPrice, 20);
    expect(alerts.single.image, 'https://example.com/k.jpg');

    final created = PriceAlertsApi.parseOne({
      'created': true,
      'alert': {
        'id': 'al2',
        'productId': 'p2',
        'productName': 'Lamp',
        'targetPrice': null,
        'currentPrice': 99,
      },
    });
    expect(created.id, 'al2');
    expect(created.targetPrice, isNull);
    expect(created.currentPrice, 99);
  });
}
