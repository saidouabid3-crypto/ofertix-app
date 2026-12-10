import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:ofertix/core/errors/app_exception.dart';
import 'package:ofertix/services/account_api.dart';
import 'package:ofertix/services/api_service.dart';

void main() {
  test(
    'account deletion sends only the freshly reauthenticated token',
    () async {
      var calls = 0;
      final api = ApiService.withClient(
        MockClient((request) async {
          calls++;
          expect(request.method, 'POST');
          expect(request.url.path, '/api/account/delete');
          expect(request.headers['authorization'], 'Bearer fresh-token');
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {'ok': true, 'authDeleted': true},
            }),
            200,
          );
        }),
      );
      api.setToken('previous-session');
      await AccountApi(api: api).deleteAccount(freshIdToken: ' fresh-token ');
      expect(calls, 1);
    },
  );

  test(
    'a 200 response without confirmed Auth deletion is not success',
    () async {
      final api = ApiService.withClient(
        MockClient((_) async {
          return http.Response('{"ok":true,"authDeleted":false}', 200);
        }),
      );
      await expectLater(
        AccountApi(api: api).deleteAccount(freshIdToken: 'fresh-token'),
        throwsA(isA<ServerException>()),
      );
    },
  );

  test('an empty recent token never sends a deletion request', () async {
    final api = ApiService.withClient(
      MockClient((_) async {
        fail('A request must not be sent');
      }),
    );
    await expectLater(
      AccountApi(api: api).deleteAccount(freshIdToken: ' '),
      throwsA(isA<UnauthorizedException>()),
    );
  });
}
