import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/models/product.dart';

void main() {
  test('parses messy prices and drops unsafe image links', () {
    final product = Product.fromMap({
      'title': 'Auriculares',
      'price': '1.234,50 €',
      'oldPrice': '2.000,00',
      'image': 'javascript:alert(1)',
      'images': 'https://cdn.example/a.jpg, not a url',
      'dealDNA': 'not-a-map',
      'mediaQuality': 'bad',
      'currency': 'eur',
    }, 'p1');

    expect(product.id, 'p1');
    expect(product.name, 'Auriculares');
    expect(product.newPrice, 1234.5);
    expect(product.oldPrice, 2000);
    expect(product.image, 'https://cdn.example/a.jpg');
    expect(product.dealDNA, isEmpty);
    expect(product.mediaQuality, isNull);
    expect(product.currency, 'EUR');
    expect(product.discount, greaterThan(0));
    expect(product.hasApiVerdict, isFalse);
    expect(product.isMonthlyPrice, isFalse);
  });

  test('does not throw when optional fields are null', () {
    final product = Product.fromMap({'name': null, 'price': null}, '');
    expect(product.name, 'Product');
    expect(product.newPrice, 0);
    expect(product.id, isEmpty);
    expect(product.currency, 'EUR');
    expect(product.aiVerdict, isEmpty);
  });

  test('reads a real currency, a monthly flag, and a real verdict', () {
    final product = Product.fromMap({
      'name': 'Seat Ibiza',
      'newPrice': 304,
      'currencyCode': 'EUR',
      'priceType': 'monthly',
      'aiVerdict': 'safe_deal',
    }, 'car');

    expect(product.currency, 'EUR');
    expect(product.isMonthlyPrice, isTrue);
    expect(product.hasApiVerdict, isTrue);
  });

  test('catalog currency is used only when the product currency is null', () {
    final product = Product.fromMap({
      'name': 'Gift card',
      'newPrice': 30,
      'currency': null,
      'currencyCode': null,
      'catalogCurrency': 'usd',
    }, 'gift');

    expect(product.currency, 'USD');
  });

  test('a wait placeholder is not a verdict', () {
    final product = Product.fromMap({
      'name': 'Box',
      'newPrice': 10,
      'currency': 'USD',
      'aiVerdict': 'wait',
      'aiVerdictLabel': 'Wait',
    }, 'box');

    expect(product.currency, 'USD');
    expect(product.aiVerdict, isEmpty);
    expect(product.aiVerdictLabel, isEmpty);
    expect(product.hasApiVerdict, isFalse);
  });
}
