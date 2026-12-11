import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ofertix/features/scan/scan_provider.dart';
import 'package:ofertix/services/api_service.dart';
import 'package:ofertix/services/scan_service.dart';

void main() {
  test(
    'scans exact code with current market and separates reference from price',
    () async {
      final service = ScanService(
        api: ApiService.withClient(
          MockClient((request) async {
            expect(request.url.path, '/api/scan/product');
            expect(jsonDecode(request.body), {
              'code': '036000291452',
              'countryCode': 'es',
            });
            return http.Response(
              jsonEncode({
                'success': true,
                'data': {
                  'products': [
                    {
                      'id': 'outside',
                      'name': 'Different market',
                      'newPrice': 1,
                      'currency': 'USD',
                    },
                    {
                      'id': 'legacy',
                      'name': 'Legacy reference',
                      'source': 'open_food_facts',
                      'newPrice': 0,
                    },
                  ],
                  'catalogAvailable': false,
                  'reference': {
                    'name': 'Barcode reference',
                    'source': 'Open Products Facts',
                    'sourceUrl':
                        'https://world.openproductsfacts.org/product/036000291452',
                  },
                },
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }),
        ),
        country: () async => 'es',
      );
      final result = await service.findByCode('٠٣٦٠٠٠٢٩١٤٥٢');
      expect(result.products, isEmpty);
      expect(result.referenceName, 'Barcode reference');
      expect(result.catalogAvailable, isFalse);
      expect(result.referenceUrl?.host, 'world.openproductsfacts.org');
    },
  );

  test(
    'reset permits rescanning the same code and drops a stale response',
    () async {
      final first = Completer<ScanLookup>();
      var calls = 0;
      final provider = ScanProvider(
        lookup: (_) {
          if (++calls == 1) return first.future;
          return Future.value(
            const ScanLookup([], referenceName: 'Current scan'),
          );
        },
      );
      final oldRequest = provider.scanCode('3017620422003');
      await provider.scanCode('3017620422003');
      expect(calls, 1);
      provider.resetScanner();
      await provider.scanCode('3017620422003');
      first.complete(const ScanLookup([], referenceName: 'Previous scan'));
      await oldRequest;
      expect(provider.referenceName, 'Current scan');
      expect(calls, 2);
      provider.dispose();
    },
  );

  test('separates lookup failure from not in catalog', () async {
    final provider = ScanProvider(
      lookup: (_) async => throw StateError('offline'),
    );
    await provider.scanCode('3017620422003');
    expect(provider.failed, isTrue);
    expect(provider.isLoading, isFalse);
    provider.dispose();
  });
  test(
    'keeps reference visible without claiming offers were checked',
    () async {
      final provider = ScanProvider(
        lookup: (_) async => const ScanLookup(
          [],
          referenceName: 'Known product',
          catalogAvailable: false,
        ),
      );
      await provider.scanCode('3017620422003');
      expect(provider.referenceName, 'Known product');
      expect(provider.catalogAvailable, isFalse);
      expect(provider.failed, isFalse);
      provider.resetScanner();
      expect(provider.catalogAvailable, isTrue);
      provider.dispose();
    },
  );
}
