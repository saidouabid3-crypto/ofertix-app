import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/core/text/html_text.dart';
import 'package:ofertix/core/utils/image_utils.dart';
import 'package:ofertix/models/product.dart';
import 'package:ofertix/services/product_service.dart';

void main() {
  test('product pages and SVG logos are not treated as photos', () {
    expect(
      ImageUtils.displayUrl(
        'https://www.oppo.com/es/product/oppo-reno13-pro-5g.P.P1100186?sku=5011100430',
      ),
      isEmpty,
    );
    expect(
      ImageUtils.displayUrl(
        'https://mulerun.com/assets/static/mule_logo.CJBZava4.svg',
      ),
      isEmpty,
    );
    expect(
      ImageUtils.displayUrl('http://cdn.example/photo.jpg'),
      'https://cdn.example/photo.jpg',
    );
    expect(
      ImageUtils.displayUrl(
        'https://www.dhresource.com/600x600/f2/albu/g15/photo.jpg',
      ),
      'https://www.dhresource.com/600x600/f2/albu/g15/photo.jpg',
    );
  });

  test(
    'quoted feature lists become readable text, including a cut-off tail',
    () {
      final product = Product.fromMap({
        'name': 'OPPO Reno13 Pro',
        'description':
            '"Estética urbana vanguardista", "AI Livephoto", "AI Editor"',
        'newPrice': 599,
        'currency': 'EUR',
      }, 'reno');

      expect(
        product.description,
        'Estética urbana vanguardista, AI Livephoto, AI Editor',
      );
      expect(product.description, isNot(contains('"')));

      final clipped = Product.fromMap({
        'name': 'OPPO Reno13 F',
        'description':
            '"Livephoto Pro", "Diseño Iridiscente", "AI Flash Photo: brilla',
        'newPrice': 279,
        'currency': 'EUR',
      }, 'f');
      expect(
        clipped.description,
        'Livephoto Pro, Diseño Iridiscente, AI Flash Photo: brilla',
      );

      expect(
        HtmlText.featureList('"Hello" is a normal sentence, not a list'),
        '"Hello" is a normal sentence, not a list',
      );
      expect(
        HtmlText.featureList('the panel is 6.4" and ready'),
        'the panel is 6.4" and ready',
      );
    },
  );

  test(
    'live OPPO and monthly rows keep the API amount, currency, and period',
    () {
      final oppo = Product.fromMap({
        'name': 'OPPO Reno13 Pro 5G',
        'newPrice': 599.0,
        'oldPrice': 799.0,
        'discount': 40,
        'currency': 'EUR',
        'priceScale': 'major',
        'priceType': null,
        'pricePeriod': null,
        'image':
            'https://www.oppo.com/es/product/oppo-reno13-pro-5g.P.P1100186?sku=1',
      }, 'impact_38996_5011100430');

      expect(oppo.newPrice, 599);
      expect(oppo.oldPrice, 799);
      expect(oppo.currency, 'EUR');
      expect(oppo.discount, 25);
      expect(oppo.showsDiscount, isTrue);
      expect(oppo.isMonthlyPrice, isFalse);

      final shoes = Product.fromMap({
        'name': 'Jules | Comfortable',
        'newPrice': 32.99,
        'oldPrice': 45.99,
        'discount': 50,
        'currency': 'GBP',
      }, 'shoes');
      expect(shoes.currency, 'GBP');
      expect(shoes.newPrice, 32.99);
      expect(shoes.discount, 28);
      expect(shoes.isMonthlyPrice, isFalse);

      final monthly = Product.fromMap({
        'name': 'Mulerun Plus (Monthly)',
        'newPrice': 20,
        'currency': 'USD',
        'priceType': 'monthly',
        'pricePeriod': 'month',
      }, 'plus');
      final annual = Product.fromMap({
        'name': 'Mulerun Plus (Annual)',
        'newPrice': 192,
        'currency': 'USD',
        'priceType': null,
        'pricePeriod': null,
      }, 'annual');
      expect(monthly.isMonthlyPrice, isTrue);
      expect(annual.isMonthlyPrice, isFalse);
    },
  );

  test(
    'similar products stay with the same store instead of the first catalog page',
    () {
      final current = _product(
        'impact_38996_5011100430',
        store: 'OPPO',
        category: 'phones',
        name: 'OPPO Reno13 Pro',
      );
      final otherColour = _product(
        'impact_38996_5011100431',
        store: 'OPPO',
        category: 'phones',
        name: 'OPPO Reno13 Pro Graphite',
      );
      final screen = _product(
        'dhgate-lcd',
        store: 'DHgate',
        category: 'phones',
        name: 'Lcd Display Panels',
      );
      final credits = _product(
        'credits',
        store: 'MuleRun',
        category: 'software',
        name: 'Mulerun Credits',
      );

      final picked = ProductService.pickSimilar(
        candidates: [current, screen, otherColour, credits],
        excludeId: current.id,
        store: current.store,
        category: current.category,
      );

      expect(picked.map((product) => product.id), [otherColour.id]);
      expect(
        ProductService.similarQuery(store: 'OPPO', name: current.name),
        'OPPO',
      );
      expect(
        ProductService.similarQuery(store: 'Store', name: 'Camera'),
        'Camera',
      );
    },
  );

  test('product detail payload reads the nested product and its currency', () {
    final product = ProductService.productFromDetailPayload({
      'ok': true,
      'currency': 'EUR',
      'product': {
        'id': 'impact_38996_5011100430',
        'name': 'OPPO Reno13 Pro',
        'newPrice': 599,
        'oldPrice': 799,
        'currency': 'EUR',
        'store': 'OPPO',
      },
      'sections': {'similarProducts': []},
    }, 'fallback');

    expect(product, isNotNull);
    expect(product!.id, 'impact_38996_5011100430');
    expect(product.newPrice, 599);
    expect(product.currency, 'EUR');
    expect(product.discount, 25);
    expect(ProductService.productFromDetailPayload({'ok': true}, 'x'), isNull);
  });
}

Product _product(
  String id, {
  required String store,
  required String category,
  required String name,
}) {
  return Product.fromMap({
    'name': name,
    'store': store,
    'category': category,
    'newPrice': 10,
    'currency': 'EUR',
    'image': 'https://cdn.example/$id.jpg',
  }, id);
}
