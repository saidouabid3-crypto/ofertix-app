import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';
import 'package:ofertix/core/config/api_config.dart';
import 'package:ofertix/services/admin_access_service.dart';
import 'package:ofertix/services/auth_service.dart';
import 'package:ofertix/services/smart_reel_service.dart';
import 'package:video_player/video_player.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Android: authenticate, upload, approve, play and hide a reel', (
    tester,
  ) async {
    expect(Platform.isAndroid, isTrue);
    expect(ApiConfig.baseUrl, 'http://10.0.2.2:8765');
    final fixture = base64Decode(const String.fromEnvironment('QA_REEL_MP4'));
    expect(fixture.length, greaterThan(1000));

    final app = await Firebase.initializeApp();
    expect(app.options.projectId, 'demo-alvenook-smoke');
    final firebase = FirebaseAuth.instance;
    await firebase.useAuthEmulator('10.0.2.2', 9099);
    final auth = AuthService.instance;
    final reels = SmartReelService.instance;
    const password = 'local-fixture-Password1';
    final member =
        'android-${DateTime.now().microsecondsSinceEpoch}@qa.invalid';
    await firebase.createUserWithEmailAndPassword(
      email: member,
      password: password,
    );
    await firebase.signOut();
    await firebase.signInWithEmailAndPassword(
      email: member,
      password: password,
    );
    await auth.syncCachedToken();
    expect(await AdminAccessService.instance.canAccess(), isFalse);

    final temp = await Directory.systemTemp.createTemp('alvenook-reel');
    addTearDown(() => temp.delete(recursive: true));
    final video = await File('${temp.path}/fixture.mp4').writeAsBytes(fixture);
    final reel = await reels.uploadSmartReel(
      videoFile: video,
      title: 'Android QA clip',
      description: 'Isolated test',
      store: 'QA Store',
      currentPrice: 10,
    );
    expect(reel.status, 'pending');

    await firebase.signOut();
    await auth.syncCachedToken();
    expect(
      (await reels.getFeed()).items.any((row) => row.id == reel.id),
      isFalse,
    );

    await firebase.signInWithEmailAndPassword(
      email: 'owner@qa.invalid',
      password: password,
    );
    await auth.syncCachedToken();
    expect(await AdminAccessService.instance.canAccess(), isTrue);
    Future<void> moderate(String action) async {
      final token = await auth.getIdToken();
      final response = await http
          .post(
            ApiConfig.uri('/admin/moderation/reels/${reel.id}/$action'),
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
            },
            body: '{}',
          )
          .timeout(const Duration(seconds: 20));
      expect(response.statusCode, 200);
    }

    await moderate('approve');
    final published = (await reels.getFeed()).items.singleWhere(
      (row) => row.id == reel.id,
    );
    expect(published.status, 'approved');
    final media = Uri.parse(published.bestVideoUrl);
    expect(media.origin, 'http://10.0.2.2:8765');
    expect(media.path, startsWith('/qa-media/'));
    final player = VideoPlayerController.networkUrl(media);
    try {
      await player.initialize().timeout(const Duration(seconds: 15));
      expect(player.value.duration, greaterThan(const Duration(seconds: 1)));
      await player.play();
      final limit = DateTime.now().add(const Duration(seconds: 5));
      var position = Duration.zero;
      while (position == Duration.zero && DateTime.now().isBefore(limit)) {
        await Future<void>.delayed(const Duration(milliseconds: 150));
        position = await player.position ?? Duration.zero;
      }
      expect(position, greaterThan(Duration.zero));
    } finally {
      await player.dispose();
    }
    await moderate('hide');
    await firebase.signOut();
    await auth.syncCachedToken();
    expect(
      (await reels.getFeed()).items.any((row) => row.id == reel.id),
      isFalse,
    );
  });
}
