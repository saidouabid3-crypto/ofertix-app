import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/core/config/store_flags.dart';
import 'package:ofertix/services/feed_cache.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('home feed cache round-trips the last payload', () async {
    SharedPreferences.setMockInitialValues({});
    await FeedCache.instance.save('es', {
      'products': [
        {'id': 'p1'},
      ],
    });
    final cached = await FeedCache.instance.read('es');
    expect(cached?['products'], isA<List>());
  });

  test('store build hides admin, experiments, and premium by default', () {
    expect(StoreFlags.includeAdmin, isFalse);
    expect(StoreFlags.showExperimental, isFalse);
    expect(StoreFlags.premiumPurchasesEnabled, isFalse);
  });
}
