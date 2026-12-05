import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ofertix/core/errors/app_exception.dart';
import 'package:ofertix/services/api_service.dart';

void main() {
  test('unwraps a successful envelope', () async {
    final api = ApiService.withClient(
      MockClient((request) async {
        expect(request.url.path, '/products');
        return http.Response('{"success":true,"data":{"ok":true}}', 200);
      }),
    );

    final body = await api.get('/products');
    expect(body, {'ok': true});
  });

  test('maps server and auth failures to typed errors', () async {
    final denied = ApiService.withClient(
      MockClient(
        (_) async => http.Response('{"message":"Please log in again."}', 401),
      ),
    );
    expect(denied.get('/me'), throwsA(isA<UnauthorizedException>()));

    final down = ApiService.withClient(
      MockClient(
        (_) async => http.Response(
          '{"message":"Ofertix data service is temporarily busy"}',
          503,
        ),
      ),
    );
    expect(
      down.get('/home-feed'),
      throwsA(
        isA<ServerException>()
            .having((error) => error.statusCode, 'status', 503)
            .having((error) => error.message, 'message', 'errors.serviceBusy')
            .having(
              (error) => error.message.toLowerCase().contains('ofertix'),
              'brand',
              isFalse,
            ),
      ),
    );
  });

  test('retries a catalog timeout once', () async {
    var calls = 0;
    final api = ApiService.withClient(
      MockClient((_) async {
        calls += 1;
        if (calls == 1) {
          await Future<void>.delayed(const Duration(milliseconds: 40));
        }
        return http.Response('{"success":true,"data":{"ok":true}}', 200);
      }),
    );

    final body = await api.get(
      '/products',
      timeout: const Duration(milliseconds: 10),
      retries: 1,
    );
    expect(body, {'ok': true});
    expect(calls, 2);
    await Future<void>.delayed(const Duration(milliseconds: 50));
  });

  test('maps a slow response to a timeout', () async {
    final api = ApiService.withClient(
      MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 80));
        return http.Response('{}', 200);
      }),
    );

    await expectLater(
      api.get('/health', timeout: const Duration(milliseconds: 10)),
      throwsA(isA<TimeoutAppException>()),
    );
    await Future<void>.delayed(const Duration(milliseconds: 100));
  });

  test('maps offline sockets to a network error', () async {
    final api = ApiService.withClient(
      MockClient((_) async => throw const SocketException('offline')),
    );
    expect(api.get('/products'), throwsA(isA<NetworkException>()));
  });
}
