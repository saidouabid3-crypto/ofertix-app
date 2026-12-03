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
  });

  test('does not throw when optional fields are null', () {
    final product = Product.fromMap({'name': null, 'price': null}, '');
    expect(product.name, 'Product');
    expect(product.newPrice, 0);
    expect(product.id, isEmpty);
  });
}
