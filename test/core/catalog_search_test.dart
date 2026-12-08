import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/core/search/catalog_search.dart';
import 'package:ofertix/models/product.dart';
import 'package:ofertix/services/product_service.dart';

Product _product(
  String id,
  String name, {
  String store = 'Example',
  String category = 'phones',
  double price = 10,
  String currency = 'EUR',
}) {
  return Product.fromMap({
    'name': name,
    'store': store,
    'category': category,
    'categoryGroup': category,
    'newPrice': price,
    'currency': currency,
    'image': 'https://cdn.example/$id.jpg',
  }, id);
}

void main() {
  test(
    'a search for Reno13 Pro does not keep a product that only shares pro',
    () {
      final reno = _product('reno', 'OPPO Reno13 Pro 5G', store: 'OPPO');
      final other = _product(
        'f',
        'OPPO Reno13 F 5G',
        store: 'OPPO',
        price: 279,
      );
      final pump = _product(
        'pump',
        'MAX PUMP 2 PRO',
        store: 'FLEXTAIL',
        category: 'electronics',
        currency: 'USD',
        price: 46.99,
      );

      expect(CatalogSearch.matchesText(reno, 'OPPO Reno13 Pro'), isTrue);
      expect(CatalogSearch.matchesText(other, 'OPPO Reno13 Pro'), isTrue);
      expect(CatalogSearch.matchesText(pump, 'OPPO Reno13 Pro'), isFalse);
    },
  );

  test('a phones category chip keeps phones and drops other stores', () {
    final phone = _product('p', 'OPPO Reno14', store: 'OPPO');
    final shoe = _product(
      's',
      'Balance Sandals',
      store: 'Fitory',
      category: 'fashion',
      currency: 'GBP',
      price: 36.99,
    );

    expect(CatalogSearch.matches(phone, 'phones', category: 'phones'), isTrue);
    expect(CatalogSearch.matches(shoe, 'phones', category: 'phones'), isFalse);
    expect(
      CatalogSearch.matches(
        _product('car', 'CITROEN C3', store: 'REVEL', category: 'automotive'),
        'coches',
        category: 'coches',
      ),
      isTrue,
    );
  });

  test('similar products stay in the category and share a real word', () {
    final ranked = CatalogSearch.rankSimilar(
      [
        _product('self', 'OPPO Reno13 Pro', store: 'OPPO'),
        _product('f', 'OPPO Reno13 F 5G', store: 'OPPO', price: 279),
        _product('find', 'OPPO Find X9', store: 'OPPO', price: 899),
        _product(
          'case',
          'Durable Phone Case',
          store: 'DHgate',
          currency: 'USD',
          price: 10.96,
        ),
        _product(
          'feeder',
          'Bird Suet Feeder',
          store: 'Big Bat Box',
          category: 'home',
          price: 29.99,
        ),
      ],
      excludeId: 'self',
      category: 'phones',
      name: 'OPPO Reno13 Pro',
      store: 'OPPO',
    );

    expect(ranked.map((product) => product.id), ['f', 'find']);
  });

  test('a product detail envelope does not replace the stored currency', () {
    final product = ProductService.productFromDetailPayload({
      'ok': true,
      'currency': 'EUR',
      'product': {
        'id': 'dh',
        'name': 'Lcd Display Panels',
        'newPrice': 94.8,
        'currency': 'USD',
        'image': 'https://www.dhresource.com/600x600/panel.jpg',
      },
    }, 'dh');

    expect(product, isNotNull);
    expect(product!.newPrice, 94.8);
    expect(product.currency, 'USD');
    expect(product.image, contains('panel.jpg'));
    expect(
      ProductService.productFromDetailPayload({
        'ok': true,
        'currency': 'EUR',
      }, 'missing'),
      isNull,
    );
  });
}
