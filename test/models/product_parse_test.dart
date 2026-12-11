import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/models/product.dart';

void main() {
  test('keeps the scanned size without treating unknown shipping as free', () {
    final offer = Product.fromMap({
      'name': 'Samba OG',
      'size': '36 2/3',
      'newPrice': 40,
      'currency': 'EUR',
      'priceAccuracy': 'estimated',
    }, 'variant-eur');
    expect(offer.selectedSize, '36 2/3');
    expect(offer.needsCheckoutShipping, true);
    expect(offer.freeShipping, false);
    expect(Product.fromMap(offer.toMap(), offer.id).selectedSize, '36 2/3');
    final confirmedFree = Product.fromMap({
      ...offer.toMap(),
      'freeShipping': true,
    }, offer.id);
    expect(confirmedFree.needsCheckoutShipping, false);
  });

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
    expect(product.currency, isEmpty);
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

  test(
    'keeps an unmarked cent-sized price and the currency the API stored',
    () {
      final product = Product.fromMap({
        'name': 'OPPO Reno13 Pro',
        'newPrice': 59900.0,
        'oldPrice': 79900.0,
        'discount': 80,
        'currency': 'EUR',
      }, 'oppo');

      expect(product.newPrice, 59900);
      expect(product.oldPrice, 79900);
      expect(product.currency, 'EUR');
      expect(product.compareAtCurrency, 'EUR');
      expect(product.discount, 25);
      expect(product.showsDiscount, isTrue);
    },
  );

  test('scales a price only when the response marks the unit', () {
    final marked = Product.fromMap({
      'name': 'OPPO Reno13 Pro',
      'newPrice': 59900,
      'oldPrice': 79900,
      'currency': 'EUR',
      'priceUnit': 'cents',
    }, 'cents');
    expect(marked.newPrice, 599);
    expect(marked.oldPrice, 799);
    expect(marked.discount, 25);

    final centsField = Product.fromMap({
      'name': 'Headset',
      'newPriceCents': 1999,
      'currency': 'USD',
    }, 'field');
    expect(centsField.newPrice, closeTo(19.99, 0.001));
    expect(centsField.currency, 'USD');

    final majorWins = Product.fromMap({
      'name': 'Headset',
      'newPrice': 19.99,
      'newPriceCents': 1999,
      'currency': 'USD',
    }, 'major');
    expect(majorWins.newPrice, 19.99);

    final yen = Product.fromMap({
      'name': 'Camera',
      'newPrice': 59900,
      'currency': 'JPY',
      'priceUnit': 'cents',
    }, 'yen');
    expect(yen.newPrice, 59900);
    expect(yen.currency, 'JPY');
  });

  test('a discount the two prices do not support is not shown', () {
    final unsupported = Product.fromMap({
      'name': 'Cable',
      'newPrice': 90,
      'oldPrice': 100,
      'discount': 80,
      'currency': 'EUR',
    }, 'cable');
    expect(unsupported.discount, 10);

    final missingOld = Product.fromMap({
      'name': 'Cable',
      'newPrice': 90,
      'oldPrice': 0,
      'discount': 50,
      'currency': 'EUR',
    }, 'no-old');
    expect(missingOld.discount, 0);
    expect(missingOld.showsDiscount, isFalse);

    final mixed = Product.fromMap({
      'name': 'Cable',
      'newPrice': 10,
      'oldPrice': 20,
      'discount': 50,
      'currency': 'USD',
      'oldPriceCurrency': 'EUR',
    }, 'mixed');
    expect(mixed.currency, 'USD');
    expect(mixed.compareAtCurrency, 'EUR');
    expect(mixed.discount, 0);
    expect(mixed.showsDiscount, isFalse);
  });

  test('US and European price strings keep the same amount', () {
    final us = Product.fromMap({
      'name': 'Bundle',
      'price': r'US$ 1,234.50',
      'oldPrice': '2,000.00',
      'currency': 'USD',
    }, 'us');
    expect(us.newPrice, 1234.5);
    expect(us.oldPrice, 2000);
    expect(us.currency, 'USD');

    final eu = Product.fromMap({
      'name': 'Bundle',
      'price': '1.234,50 €',
      'currency': 'EUR',
    }, 'eu');
    expect(eu.newPrice, 1234.5);
  });

  test('DHgate descriptions do not keep raw HTML entities', () {
    const raw = "the screen don&#039;t come with frame &amp; a 6.4&quot; panel";
    final product = Product.fromMap({
      'name': 'Panel',
      'description': raw,
      'newPrice': 94.8,
      'currency': 'USD',
    }, 'dh');

    expect(product.description, contains("don't"));
    expect(product.description, contains('6.4"'));
    expect(product.description, contains('frame & a'));
    expect(product.description, isNot(contains('&#039;')));
    expect(product.description, isNot(contains('&quot;')));
    expect(product.description, isNot(contains('&amp;')));
  });

  test('a store page is not used as the product photo', () {
    final product = Product.fromMap({
      'name': 'OPPO Reno13 Pro 5G',
      'newPrice': 599,
      'oldPrice': 799,
      'currency': 'EUR',
      'image': 'https://www.oppo.com/es/product/oppo-reno13-pro-5g.P.P1100186?sku=5011100430',
      'images': [
        'https://www.oppo.com/es/product/oppo-reno13-pro-5g.P.P1100186?sku=5011100430',
        'https://cdn.example/reno.webp',
      ],
      'description':
          '"Estética urbana vanguardista", "AI Livephoto", "AI Editor"',
    }, 'oppo');

    expect(product.newPrice, 599);
    expect(product.oldPrice, 799);
    expect(product.currency, 'EUR');
    expect(product.discount, 25);
    expect(product.isMonthlyPrice, isFalse);
    expect(product.image, 'https://cdn.example/reno.webp');
    expect(product.images, ['https://cdn.example/reno.webp']);
    expect(
      product.description,
      'Estética urbana vanguardista, AI Livephoto, AI Editor',
    );
  });

  test(
    'quoted feature lines stay readable when a quote is extra or cut off',
    () {
      final extra = Product.fromMap({
        'name': 'OPPO Find X9 Ultra',
        'newPrice': 1499,
        'currency': 'EUR',
        'description': '"Teleobjetivo óptico Hasselblad de 50 MP con zoom óptico 10×", "Cámaras Hasselblad | doble sensor de 200 MP", "Video Ultra Nítido 8K""',
      }, 'ultra');
      expect(
        extra.description,
        'Teleobjetivo óptico Hasselblad de 50 MP con zoom óptico 10×, Cámaras Hasselblad | doble sensor de 200 MP, Video Ultra Nítido 8K',
      );

      final single = Product.fromMap({
        'name': 'OPPO SUPERVOOC',
        'newPrice': 29,
        'currency': 'EUR',
        'description': '"SUPERVOOC 45W丨Carga rápida丨Adaptador de doble puerto"',
      }, 'charger');
      expect(
        single.description,
        'SUPERVOOC 45W丨Carga rápida丨Adaptador de doble puerto',
      );

      final clipped = Product.fromMap({
        'name': 'OPPO Reno13 F',
        'newPrice': 279,
        'currency': 'EUR',
        'description':
            '"Livephoto Pro", "Diseño Iridiscente", "AI Flash Photo: brilla',
      }, 'f');
      expect(
        clipped.description,
        'Livephoto Pro, Diseño Iridiscente, AI Flash Photo: brilla',
      );

      final sentence = Product.fromMap({
        'name': 'Panel',
        'newPrice': 10,
        'currency': 'USD',
        'description': '"Hello" is a normal sentence, not a list',
      }, 'sentence');
      expect(sentence.description, '"Hello" is a normal sentence, not a list');
    },
  );

  test('an svg logo is not treated as a product photo', () {
    final product = Product.fromMap({
      'name': 'Mulerun Plus (Monthly)',
      'newPrice': 20,
      'currency': 'USD',
      'priceType': 'monthly',
      'image': 'https://mulerun.com/assets/static/mule_logo.CJBZava4.svg',
    }, 'mule');

    expect(product.image, isEmpty);
    expect(product.currency, 'USD');
    expect(product.isMonthlyPrice, isTrue);
  });

  test('the product page title keeps the longer title the API sent', () {
    final product = Product.fromMap({
      'name': 'OPPO Reno14 5G',
      'fullTitle': 'OPPO Reno14 5G, 12+512GB, Luminous Green',
      'newPrice': 499,
      'currency': 'EUR',
    }, 'reno');

    expect(product.name, 'OPPO Reno14 5G');
    expect(product.catalogTitle, 'OPPO Reno14 5G, 12+512GB, Luminous Green');
  });

  test('glued gallery photos split and a cut-off tail is dropped', () {
    final glued =
        'https://cdn.example/keep.jpghttps://cdn.example/${'a' * 2100}';
    expect(glued.length, greaterThan(2048));
    final product = Product.fromMap({
      'name': 'Lamp',
      'newPrice': 12,
      'currency': 'EUR',
      'images': [glued],
      'image': 'https://cdn.example/front.webphttps://cdn.example/side.png',
    }, 'lamp');

    expect(product.images, [
      'https://cdn.example/front.webp',
      'https://cdn.example/side.png',
      'https://cdn.example/keep.jpg',
    ]);
  });

  test('a cloudinary comma stays inside one photo URL', () {
    const url =
        'https://res.cloudinary.com/demo/image/upload/c_fill,w_400/a.jpg';
    final product = Product.fromMap({
      'name': 'Cloud',
      'newPrice': 9,
      'currency': 'USD',
      'images': [url],
    }, 'cloud');
    expect(product.images, [url]);
  });
}
