import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ofertix/features/admin/admin_only.dart';
import 'package:ofertix/services/admin_access_service.dart';
import 'package:ofertix/services/api_service.dart';

void main() {
  test('uses the server gate and the active account bearer only', () async {
    String? uid = 'owner';
    int calls = 0;
    final api = ApiService.withClient(
      MockClient((request) async {
        calls++;
        expect(request.url.path, '/setup/admin');
        expect(request.headers['authorization'], 'Bearer ${uid}_token');
        return uid == 'owner'
            ? http.Response('{"ok":true}', 200)
            : http.Response('{"detail":"Admin access required"}', 403);
      }),
    )..setToken('old_shared_token');
    final access = AdminAccessService(
      api: api,
      currentUid: () => uid,
      readToken: () async => '${uid}_token',
    );
    expect(await access.canAccess(), isTrue);
    uid = 'ordinary';
    expect(await access.canAccess(), isFalse);
    expect(await access.canAccess(expectedUid: 'owner'), isFalse);
    uid = null;
    expect(await access.canAccess(), isFalse);
    expect(calls, 2);
  });

  test(
    'fail closed for missing token, invalid proof and a stale response',
    () async {
      String? uid = 'owner';
      String? token;
      int calls = 0;
      bool switchAccount = false;
      final access = AdminAccessService(
        api: ApiService.withClient(
          MockClient((request) async {
            calls++;
            if (switchAccount) {
              uid = 'different';
              return http.Response('{"ok":true}', 200);
            }
            return http.Response('{"ok":"true"}', 200);
          }),
        ),
        currentUid: () => uid,
        readToken: () async => token,
      );
      expect(await access.canAccess(), isFalse);
      expect(calls, 0);
      token = 'token';
      expect(await access.canAccess(), isFalse);
      switchAccount = true;
      expect(await access.canAccess(), isFalse);
      expect(calls, 2);
    },
  );

  testWidgets('owner entry updates after sign in, switch and sign out', (
    tester,
  ) async {
    final sessions = StreamController<String?>();
    addTearDown(sessions.close);
    String? uid;
    final owner = Completer<bool>();
    final ordinary = Completer<bool>();
    final checks = <String>[];
    Widget parent() => Directionality(
      textDirection: TextDirection.ltr,
      child: AdminOnly(
        sessions: sessions.stream,
        sessionUid: () => uid,
        checkAccess: (x) {
          checks.add(x);
          return x == 'owner' ? owner.future : ordinary.future;
        },
        builder: (_) => const Text('Command center'),
      ),
    );
    await tester.pumpWidget(parent());
    expect(find.text('Command center'), findsNothing);
    sessions.add(uid = 'owner');
    await tester.pumpAndSettle();
    expect(find.text('Command center'), findsNothing);
    owner.complete(true);
    await tester.pumpAndSettle();
    expect(find.text('Command center'), findsOneWidget);
    await tester.pumpWidget(parent());
    expect(checks, ['owner']);
    sessions.add(uid = 'ordinary');
    await tester.pumpAndSettle();
    expect(find.text('Command center'), findsNothing);
    ordinary.complete(false);
    await tester.pumpAndSettle();
    expect(find.text('Command center'), findsNothing);
    sessions.add(uid = null);
    await tester.pumpAndSettle();
    expect(find.text('Command center'), findsNothing);
    expect(checks, ['owner', 'ordinary']);
  });
}
