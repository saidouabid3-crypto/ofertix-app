import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:ofertix/features/home/home_provider.dart';
import 'package:ofertix/models/home_feed.dart';
import 'package:ofertix/models/local_store_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

HomeFeed demo(String country, String title) => HomeFeed.fromMap({
  'country': country,
  'currency': 'EUR',
  'products': [
    {
      'id': title,
      'name': title,
      'newPrice': 11,
      'currency': 'EUR',
      'countryCode': country,
      'image': 'https://example.com/product.jpg',
    },
  ],
});

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'saved Home opens immediately; location and stores never block offers',
    () async {
      final network = Completer<({HomeFeed feed, bool fromCache})>();
      final position = Completer<Position?>();
      final stores = Completer<List<LocalStoreModel>>();
      final provider = HomeProvider(
        feed: (country, cached) {
          cached(demo(country, 'saved'));
          return network.future;
        },
        position: () => position.future,
        stores: (_) => stores.future,
      );
      final pending = provider.initialize(countryCode: 'es');
      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, 'home.feedSaved');
      expect(provider.products.single.id, 'saved');

      network.complete((feed: demo('es', 'fresh'), fromCache: false));
      await pending;
      expect(provider.products.single.id, 'fresh');
      expect(provider.errorMessage, isNull);
      expect(position.isCompleted, isFalse);
      expect(stores.isCompleted, isFalse);
      provider.dispose();
      position.complete(null);
      stores.complete([]);
    },
  );

  test(
    'an old country response cannot overwrite the most recent Home',
    () async {
      final spain = Completer<({HomeFeed feed, bool fromCache})>();
      final provider = HomeProvider(
        feed: (country, cached) {
          if (country == 'es') {
            cached(demo('es', 'old'));
            return spain.future;
          }
          return Future.value((feed: demo('fr', 'new'), fromCache: false));
        },
        position: () async => null,
        stores: (_) async => [],
      );
      final earlier = provider.initialize(countryCode: 'es');
      expect(provider.products.single.id, 'old');
      await provider.initialize(countryCode: 'fr');
      spain.complete((feed: demo('es', 'too-late'), fromCache: false));
      await earlier;

      expect(provider.homeFeed.country, 'fr');
      expect(provider.products.single.id, 'new');
      provider.dispose();
    },
  );
}
