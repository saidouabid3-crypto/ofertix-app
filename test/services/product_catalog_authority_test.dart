import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ofertix/services/api_service.dart';
import 'package:ofertix/services/product_service.dart';

void main() {
  test(
    'catalog outage reaches consumer instead of returning raw rows',
    () async {
      final service = ProductService(
        api: ApiService.withClient(
          MockClient((_) async => http.Response('{}', 503)),
        ),
      );
      await expectLater(service.getProductsOnce(), throwsException);
    },
  );

  test('similar offers disappear when the catalog withdraws them', () async {
    var withdrawn = false;
    final service = ProductService(
      api: ApiService.withClient(
        MockClient((request) async {
          expect(request.url.queryParameters['country'], 'us');
          final products = [
            if (!withdrawn)
              {
                'id': 'camera',
                'name': 'Camera',
                'category': 'electronics',
                'newPrice': 20,
                'currency': 'USD',
              },
          ];
          return http.Response(
            jsonEncode({'products': products}),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      ),
    );

    Future<List<String>> catalogIds() async =>
        (await service.getSimilarProducts(
          category: 'electronics',
          excludeId: 'original',
          countryCode: 'us',
        )).map((product) => product.id).toList();

    expect(await catalogIds(), ['camera']);
    withdrawn = true;
    expect(await catalogIds(), isEmpty);
  });
}
