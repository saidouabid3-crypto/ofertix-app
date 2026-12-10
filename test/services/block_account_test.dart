import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/core/errors/app_exception.dart';
import 'package:ofertix/services/block_service.dart';

void main() {
  test(
    'each signed-in account sees only its own blocks; guests fetch none',
    () async {
      String? uid = 'a';
      final headers = <String?>[];
      final service = BlockService(
        currentUserId: () => uid,
        getToken: () async => uid,
        request: (method, path, values, body) async {
          final bearer = values['authorization'];
          headers.add(bearer);
          return {
            'data': {
              'items': [
                {'userId': bearer == 'Bearer a' ? 'first' : 'second'},
              ],
            },
          };
        },
      );
      expect(await service.blockedIds(), {'first'});
      uid = 'b';
      expect(await service.blockedIds(), {'second'});
      uid = null;
      expect(await service.blockedIds(), isEmpty);
      expect(headers, ['Bearer a', 'Bearer b']);
    },
  );

  test(
    'does not send a block if account changes before token is ready',
    () async {
      var uid = 'a';
      final token = Completer<String>();
      final service = BlockService(
        currentUserId: () => uid,
        getToken: () => token.future,
        request: (_, _, _, _) async => fail('Unexpected mutation'),
      );
      final sent = service.block('person');
      final assertion = expectLater(
        sent,
        throwsA(isA<UnauthorizedException>()),
      );
      uid = 'b';
      token.complete('b');
      await assertion;
    },
  );

  test('drops a delayed block list after switching accounts', () async {
    var uid = 'a';
    final requested = Completer<void>();
    final result = Completer<dynamic>();
    final service = BlockService(
      currentUserId: () => uid,
      getToken: () async => 'a',
      request: (_, _, _, _) {
        requested.complete();
        return result.future;
      },
    );
    final assertion = expectLater(
      service.blockedIds(),
      throwsA(isA<UnauthorizedException>()),
    );
    await requested.future;
    uid = 'b';
    result.complete({
      'items': [
        {'userId': 'private'},
      ],
    });
    await assertion;
  });
}
