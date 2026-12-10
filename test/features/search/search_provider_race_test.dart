import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ofertix/features/search/search_provider.dart';
import 'package:ofertix/services/api_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  http.Response found(String name) => http.Response(
    jsonEncode({
      'success': true,
      'data': {
        'products': [
          {
            'id': name,
            'name': name,
            'store': 'Demo',
            'newPrice': 20,
            'currency': 'EUR',
          },
        ],
      },
    }),
    200,
    headers: {'content-type': 'application/json'},
  );

  test(
    'versioned backend matching keeps a valid multilingual result',
    () async {
      final provider = SearchProvider(
        api: ApiService.withClient(
          MockClient(
            (_) async => http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'relevanceVersion': 2,
                  'products': [
                    {
                      'id': 'maker-1',
                      'name': 'Espresso machine',
                      'store': 'Demo',
                      'newPrice': 40,
                      'currency': 'EUR',
                    },
                  ],
                },
              }),
              200,
              headers: {'content-type': 'application/json'},
            ),
          ),
        ),
      );
      addTearDown(provider.dispose);
      await provider.search('cafetera', countryCode: 'es');
      expect(provider.results.map((p) => p.id), ['maker-1']);
    },
  );

  test('an older response cannot overwrite a more recent search', () async {
    final waiting = Completer<http.Response>();
    final provider = SearchProvider(
      api: ApiService.withClient(
        MockClient((request) {
          final query = (jsonDecode(request.body) as Map)['query'];
          return query == 'cafetera'
              ? waiting.future
              : Future.value(found('Auriculares'));
        }),
      ),
    );
    addTearDown(provider.dispose);
    final old = provider.search('cafetera', countryCode: 'es');
    await provider.search('auriculares', countryCode: 'es');
    expect(provider.results.map((p) => p.name), ['Auriculares']);
    waiting.complete(found('Cafetera'));
    await old;
    expect(provider.results.map((p) => p.name), ['Auriculares']);
    expect(provider.isLoading, isFalse);
  });

  test(
    'clearing the query cancels the visible effect of an in-flight response',
    () async {
      final waiting = Completer<http.Response>();
      final provider = SearchProvider(
        api: ApiService.withClient(MockClient((_) => waiting.future)),
      );
      addTearDown(provider.dispose);
      final pending = provider.search('cafetera', countryCode: 'es');
      provider.onQueryChanged('');
      waiting.complete(found('Cafetera'));
      await pending;
      expect(provider.results, isEmpty);
      expect(provider.isLoading, isFalse);
      expect(provider.recentSearches, isEmpty);
    },
  );
}
