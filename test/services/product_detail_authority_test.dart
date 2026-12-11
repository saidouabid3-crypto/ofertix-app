import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ofertix/services/api_service.dart';
import 'package:ofertix/services/product_service.dart';

void main() {
  test(
    'public product detail stays bound to its market and server response',
    () async {
      final service = ProductService(
        api: ApiService.withClient(
          MockClient((request) async {
            expect(request.url.path, startsWith('/product-detail/item'));
            expect(request.url.queryParameters['country'], 'us');
            return http.Response(
              jsonEncode({
                'product': {
                  'id': 'item',
                  'name': 'Published offer',
                  'newPrice': 20,
                  'currency': 'USD',
                },
              }),
              200,
              headers: {'content-type': 'application/json'},
            );
          }),
        ),
      );
      final product = await service.getProductById('item', countryCode: 'us');
      expect(product?.id, 'item');
      expect(product?.currency, 'USD');
    },
  );

  test(
    'a refused or unavailable offer never reopens via a local detail fallback',
    () async {
      for (final status in [404, 503]) {
        final service = ProductService(
          api: ApiService.withClient(
            MockClient((_) async => http.Response('{}', status)),
          ),
        );
        expect(await service.getProductById('item'), isNull);
      }
    },
  );
}
