import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/core/utils/price_utils.dart';

String _visible(String value) => value
    .replaceAll('\u200E', '')
    .replaceAll('\u2066', '')
    .replaceAll('\u2069', '');

void main() {
  test('Spanish euros use a comma and a trailing symbol', () {
    expect(
      _visible(PriceUtils.formatPrice(67.94, 'EUR', languageCode: 'es')),
      '67,94 €',
    );
  });

  test('Spanish US dollars are not shown as euros', () {
    expect(
      _visible(PriceUtils.formatPrice(67.94, 'USD', languageCode: 'es')),
      '67,94 US\$',
    );
  });

  test('English US dollars use a dollar sign', () {
    expect(
      _visible(PriceUtils.formatPrice(67.94, 'USD', languageCode: 'en')),
      '\$67.94',
    );
  });

  test('a missing currency is not replaced with a euro sign', () {
    expect(PriceUtils.formatPrice(67.94, '', languageCode: 'es'), isEmpty);
    expect(
      PriceUtils.formatPrice(67.94, 'GLOBAL', languageCode: 'es'),
      isEmpty,
    );
  });

  test('Arabic US dollars keep the currency beside the amount', () {
    final raw = PriceUtils.formatPrice(1207.54, 'USD', languageCode: 'ar');
    expect(raw.startsWith('\u2066'), isTrue);
    expect(raw.endsWith('\u2069'), isTrue);
    expect(_visible(raw), '1.207,54 US\$');
  });

  test('a US dollar sign is accepted as USD', () {
    expect(
      _visible(PriceUtils.formatPrice(10, r'US$', languageCode: 'ar')),
      '10,00 US\$',
    );
  });

  test('a large euro amount is grouped and not divided', () {
    expect(
      _visible(PriceUtils.formatPrice(59900, 'EUR', languageCode: 'es')),
      '59.900,00 €',
    );
    expect(
      _visible(PriceUtils.formatPrice(32.99, 'GBP', languageCode: 'es')),
      '32,99 £',
    );
  });

  test('a missing currency still shows the amount and no euro sign', () {
    expect(
      _visible(PriceUtils.formatListed(67.94, '', languageCode: 'es')),
      '67,94',
    );
    expect(
      _visible(PriceUtils.formatListed(67.94, '', languageCode: 'es')),
      isNot(contains('€')),
    );
  });

  test('a monthly price keeps the caller suffix', () {
    expect(
      _visible(
        PriceUtils.formatPrice(
          304,
          'EUR',
          languageCode: 'es',
          monthly: true,
          monthlySuffix: '/mes',
        ),
      ),
      '304,00 €/mes',
    );
  });
}
