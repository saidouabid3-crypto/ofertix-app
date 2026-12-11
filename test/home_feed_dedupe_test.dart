import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/features/home/home_screen.dart';
import 'package:ofertix/models/home_feed.dart';
import 'package:ofertix/models/product.dart';

Map<String, dynamic> _product(
  String id, {
  String store = 'Example',
  String status = 'active',
  bool visibleToUsers = true,
  bool active = true,
  String? affiliateUrl,
  String? productUrl,
  String? sku,
}) {
  return {
    'id': id,
    'name': 'Product $id',
    'status': status,
    'visibleToUsers': visibleToUsers,
    'active': active,
    'isActive': active,
    'store': store,
    'image': 'https://example.com/$id.jpg',
    'newPrice': 10,
    'currency': 'EUR',
    'countryCode': 'global',
    'country': 'global',
    'availableCountries': ['es'],
    'shipsTo': ['es'],
    'affiliateUrl': affiliateUrl ?? 'https://example.com/offer/$id',
    if (productUrl != null) 'productUrl': productUrl,
    if (sku != null) 'sku': sku,
  };
}

List<String> _ids(List products) =>
    products.map((p) => p.id as String).toList();

void main() {
  test('Spain feed keeps only consistently declared EUR offer prices', () {
    final rows = [
      _product('eur'),
      _product('alias')
        ..remove('currency')
        ..['currency_code'] = 'eur',
      {..._product('usd'), 'currency': 'USD'},
      {..._product('conflict'), 'priceCurrency': 'GBP'},
      _product('missing')..remove('currency'),
      _product('invalid')..['currency'] = '??',
      {
        ..._product('nested'),
        'newPrice': {'amount': 10, 'currency': 'USD'},
      },
    ];
    final feed = HomeFeed.fromMap({
      'country': 'ES',
      'currency': 'EUR',
      'sections': {'hotDeals': rows},
      'products': rows,
    });
    expect(_ids(feed.hotDeals), ['eur', 'alias']);
    expect(_ids(feed.products), ['eur', 'alias']);
    expect(feed.products.last.currency, 'EUR');

    final gb = HomeFeed.fromMap({'country': 'gb', 'products': rows});
    expect(_ids(gb.products), contains('usd'));
  });
  test('US home excludes EUR, GBP and inconsistent source currencies', () {
    final rows = [
      {..._product('usd'), 'currency': 'USD'},
      {..._product('eur'), 'currency': 'EUR'},
      {..._product('gbp'), 'currency': 'GBP'},
      {
        ..._product('nested'),
        'currency': 'USD',
        'newPrice': {'amount': 10, 'currency': 'EUR'},
      },
      {
        ..._product('source'),
        'currency': 'USD',
        'merchantDefaultCurrency': 'GBP',
      },
      _product('unknown')..remove('currency'),
    ];
    final feed = HomeFeed.fromMap({
      'country': 'us',
      'currency': 'USD',
      'sections': {'hotDeals': rows},
      'products': rows,
    });
    expect(_ids(feed.hotDeals), ['usd']);
    expect(_ids(feed.products), ['usd']);
  });

  test('OPPO photos use only the official exact-SKU replacement', () {
    final known = Product.fromMap(
      _product('impact_38996_5011100430', store: 'OPPO'),
      'impact_38996_5011100430',
    );
    final unknown = Product.fromMap(
      _product('impact_38996_9999999999', store: 'OPPO'),
      'impact_38996_9999999999',
    );
    expect(Uri.parse(known.image).host, 'opsg-imgcdn-eu.heytapimg.com');
    expect(Uri.parse(unknown.image).host, 'example.com');
  });

  test('HomeFeed sections dedupe by id, URL, and SKU across source lists', () {
    final feed = HomeFeed.fromMap({
      'sections': {
        'hotDeals': [
          _product(
            'same-id',
            affiliateUrl: 'https://shop.test/a?utm_source=hot',
          ),
        ],
        'globalOnline': [
          _product(
            'same-id',
            affiliateUrl: 'https://shop.test/a?utm_source=online',
          ),
          _product(
            'same-url-a',
            affiliateUrl: 'https://shop.test/b?utm_source=one',
          ),
          _product('same-sku-a', sku: 'SKU-1'),
          _product('online-unique'),
        ],
        'topRated': [
          _product(
            'same-url-b',
            affiliateUrl: 'https://shop.test/b?utm_campaign=two',
          ),
          _product('same-sku-b', sku: 'SKU-1'),
          _product('trending-unique'),
        ],
      },
      'products': [],
    });

    expect(_ids(feed.hotDeals), ['same-id']);
    expect(_ids(feed.globalOnline), [
      'same-url-a',
      'same-sku-a',
      'online-unique',
    ]);
    expect(_ids(feed.topRated), ['trending-unique']);
  });

  test('HomeFeed parser excludes hidden inactive and DHgate products', () {
    final feed = HomeFeed.fromMap({
      'sections': {
        'hotDeals': [
          _product('hidden', status: 'hidden'),
          _product('inactive', active: false),
          _product('invisible', visibleToUsers: false),
          _product('dhgate', store: 'DHgate'),
          _product('safe'),
        ],
      },
      'products': [
        _product('flat-hidden', status: 'removed'),
        _product('flat-dhgate', productUrl: 'https://www.dhgate.com/product/x'),
        _product('flat-safe'),
      ],
    });

    expect(_ids(feed.hotDeals), ['safe']);
    expect(_ids(feed.products), ['flat-safe']);
  });

  test('home category chips are shown by the surface visibility helper', () {
    expect(HomeSurfaceVisibility.showTopCategoryRail, isTrue);
  });
}
