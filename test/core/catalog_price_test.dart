import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/core/text/html_text.dart';
import 'package:ofertix/core/utils/catalog_price.dart';
import 'package:ofertix/models/coupon_model.dart';

void main() {
  test('decimal strings follow the last separator', () {
    expect(CatalogPrice.parseDecimal('1,234.50'), 1234.5);
    expect(CatalogPrice.parseDecimal('1.234,50'), 1234.5);
    expect(CatalogPrice.parseDecimal('32.99'), 32.99);
    expect(CatalogPrice.parseDecimal('59900.0'), 59900);
    expect(CatalogPrice.parseDecimal('1,50'), 1.5);
    expect(CatalogPrice.parseDecimal('1.234'), 1.234);
    expect(CatalogPrice.parseDecimal('Infinity'), isNull);
    expect(CatalogPrice.parseDecimal('NaN'), isNull);
  });

  test('cents are applied only for currencies that have them', () {
    expect(CatalogPrice.applyUnit(59900, 'cents', 'EUR'), 599);
    expect(CatalogPrice.applyUnit(59900, 'minor', 'KWD'), closeTo(59.9, 0.001));
    expect(CatalogPrice.applyUnit(59900, 'cents', 'JPY'), 59900);
    expect(CatalogPrice.applyUnit(59900, 'approx', 'EUR'), 59900);
    expect(CatalogPrice.applyUnit(59900, null, 'EUR'), 59900);
  });

  test('html entities decode once, including a double-encoded pass', () {
    expect(HtmlText.decode("Men&#039;s"), "Men's");
    expect(HtmlText.decode('6.4&quot;'), '6.4"');
    expect(HtmlText.decode('&amp;#039;'), "'");
    expect(HtmlText.decode('&#x27;'), "'");
    expect(HtmlText.decode('a & b'), 'a & b');
  });

  test('coupon text is decoded and a missing currency stays empty', () {
    final coupon = CouponModel.fromJson({
      'id': '1',
      'title': 'Men&#039;s shoes',
      'store': 'DHgate',
      'description': 'don&#039;t miss it',
      'discount_label': '10',
    });
    expect(coupon.title, "Men's shoes");
    expect(coupon.description, "don't miss it");
    expect(coupon.currency, isEmpty);
  });
}
