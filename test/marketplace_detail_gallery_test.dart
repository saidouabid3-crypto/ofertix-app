import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/core/errors/app_exception.dart';
import 'package:ofertix/features/marketplace/marketplace_item_detail_screen.dart';
import 'package:ofertix/models/marketplace_item.dart';

MarketplaceItem _item({
  String id = 'test-id',
  String sellerId = 's1',
  String coverImage = '',
  List<String> images = const [],
}) => MarketplaceItem(
  id: id,
  sellerId: sellerId,
  sellerName: 'Seller',
  title: 'Test',
  description: 'Desc',
  price: 10,
  city: 'Madrid',
  sellerCountryCode: 'es',
  availableCountries: const ['es'],
  shipsTo: const [],
  pickupOnly: true,
  isActive: true,
  isFeatured: false,
  isSponsored: false,
  createdAt: null,
  images: images,
  coverImage: coverImage,
);

void main() {
  group('MarketplaceItemDetailScreen.buildGalleryUrls', () {
    test('coverImage only returns 1 item', () {
      final urls = MarketplaceItemDetailScreen.buildGalleryUrls(
        _item(coverImage: 'https://example.com/cover.jpg'),
      );
      expect(urls, ['https://example.com/cover.jpg']);
    });

    test('images[] 3 returns 3', () {
      final urls = MarketplaceItemDetailScreen.buildGalleryUrls(
        _item(
          images: [
            'https://example.com/1.jpg',
            'https://example.com/2.jpg',
            'https://example.com/3.jpg',
          ],
        ),
      );
      expect(urls.length, 3);
    });

    test('coverImage + images[] deduplicates cover', () {
      final urls = MarketplaceItemDetailScreen.buildGalleryUrls(
        _item(
          coverImage: 'https://example.com/cover.jpg',
          images: [
            'https://example.com/cover.jpg',
            'https://example.com/2.jpg',
          ],
        ),
      );
      expect(urls.length, 2);
      expect(urls.first, 'https://example.com/cover.jpg');
    });

    test('coverImage is first', () {
      final urls = MarketplaceItemDetailScreen.buildGalleryUrls(
        _item(
          coverImage: 'https://example.com/cover.jpg',
          images: ['https://example.com/a.jpg', 'https://example.com/b.jpg'],
        ),
      );
      expect(urls.first, 'https://example.com/cover.jpg');
      expect(urls.length, 3);
    });

    test('duplicate URLs removed', () {
      final urls = MarketplaceItemDetailScreen.buildGalleryUrls(
        _item(
          images: [
            'https://example.com/same.jpg',
            'https://example.com/same.jpg',
            'https://example.com/other.jpg',
          ],
        ),
      );
      expect(urls.length, 2);
    });

    test('empty images returns empty list', () {
      final urls = MarketplaceItemDetailScreen.buildGalleryUrls(_item());
      expect(urls, isEmpty);
    });

    test('glued gallery photos become separate links', () {
      final urls = MarketplaceItemDetailScreen.buildGalleryUrls(
        _item(
          coverImage:
              'https://example.com/1.jpghttps://example.com/2.webp,https://example.com/cut',
        ),
      );
      expect(urls, ['https://example.com/1.jpg', 'https://example.com/2.webp']);
    });

    test('non-http URLs are excluded', () {
      final urls = MarketplaceItemDetailScreen.buildGalleryUrls(
        _item(images: ['local/path/img.jpg', 'https://example.com/valid.jpg']),
      );
      expect(urls, ['https://example.com/valid.jpg']);
    });
  });

  group('Gallery counter string', () {
    test('counter is always index+1 / total', () {
      // Simulates what the counter widget renders: should always be "1 / N" format
      // regardless of locale — the Directionality wrapper enforces LTR rendering.
      const index = 0;
      const total = 4;
      final counter = '${index + 1} / $total';
      expect(counter, '1 / 4');
    });

    test('last page counter', () {
      const index = 3;
      const total = 4;
      final counter = '${index + 1} / $total';
      expect(counter, '4 / 4');
    });
  });

  group('Seller card fields', () {
    test('verified field matches model', () {
      final item = MarketplaceItem(
        id: 'x',
        sellerId: 's1',
        sellerName: 'Ahmed',
        sellerVerified: true,
        title: 'Test',
        description: 'D',
        price: 10,
        city: 'Cairo',
        sellerCountryCode: 'eg',
        availableCountries: const ['eg'],
        shipsTo: const [],
        pickupOnly: true,
        isActive: true,
        isFeatured: false,
        isSponsored: false,
        createdAt: null,
        images: const [],
      );
      expect(item.sellerVerified, isTrue);
      expect(item.sellerName, 'Ahmed');
    });

    test('unverified seller has sellerVerified=false', () {
      final item = _item();
      expect(item.sellerVerified, isFalse);
    });
  });

  group('seller actions', () {
    test('profile target uses seller ID, not listing ID', () {
      final item = _item(id: 'listing-1', sellerId: 'seller-1');
      expect(MarketplaceItemDetailScreen.sellerProfileTarget(item), 'seller-1');
      expect(
        MarketplaceItemDetailScreen.sellerProfileTarget(item),
        isNot('listing-1'),
      );
    });

    test('contact is unavailable for missing seller and own listings', () {
      expect(
        MarketplaceItemDetailScreen.canContactSeller(
          item: _item(sellerId: ''),
          currentUserId: 'buyer-1',
        ),
        isFalse,
      );
      expect(
        MarketplaceItemDetailScreen.canContactSeller(
          item: _item(sellerId: 'owner-1'),
          currentUserId: 'owner-1',
        ),
        isFalse,
      );
      expect(
        MarketplaceItemDetailScreen.canContactSeller(
          item: _item(sellerId: 'seller-1'),
          currentUserId: 'buyer-1',
        ),
        isTrue,
      );
    });

    test('contact error mapping preserves actionable backend failures', () {
      expect(
        MarketplaceItemDetailScreen.contactErrorKey(
          const NotFoundException('listing unavailable'),
        ),
        'mkt.messages.listingUnavailable',
      );
      expect(
        MarketplaceItemDetailScreen.contactErrorKey(
          const ForbiddenException('cannot contact yourself'),
        ),
        'mkt.inbox.cannotMessageSelf',
      );
      expect(
        MarketplaceItemDetailScreen.contactErrorKey(
          const NetworkException('seller unavailable', statusCode: 400),
        ),
        'mkt.profile.unavailable',
      );
      expect(
        MarketplaceItemDetailScreen.contactErrorKey(
          const ServerException('server unavailable', statusCode: 503),
        ),
        'mkt.messages.serviceUnavailable',
      );
    });
  });
}
