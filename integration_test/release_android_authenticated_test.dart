import 'dart:convert';
import 'dart:io';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:ofertix/core/config/api_config.dart';
import 'package:ofertix/models/product.dart';
import 'package:ofertix/services/admin_access_service.dart';
import 'package:ofertix/services/api_service.dart';
import 'package:ofertix/services/scan_service.dart';
import 'package:ofertix/services/auth_service.dart';
import 'package:ofertix/services/favorite_service.dart';
import 'package:ofertix/services/smart_reel_service.dart';
import 'package:ofertix/services/watchlist_service.dart';
import 'package:video_player/video_player.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Android: native EAN-13 decoder to isolated offer lookup', (
    tester,
  ) async {
    const encoded =
        'iVBORw0KGgoAAAANSUhEUgAAAuIAAAFACAAAAADctEabAAALKUlEQVR4nO2SQWpDURDDcv9Lt9CtybdrHFoGaRWIybwIvb4ATvP66wcAfBYSh+OQOByHxOE4JA7HIXE4DonDcUgcjkPicBwSh+OQOByHxOE4JA7HIXE4DonDcUgcjkPicBwSh+OQOByHxOE4JA7HIXE4DonDcUgcjkPicBwSh+OQOByHxOE4JA7HIXE4DonDcUgcjkPicBwSh+OQOByHxOE4JA7HIXE4DonDcUgcjkPicBwSh+OQOByHxOE4JA7H+Ujirx/0s26el7p5Xj6/5LfvfPfC7h/ln5//dfKebvnu226pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bSJzEzcVuqX5yD1tInMTNxW6pfnIPW0icxM3Fbql+cg9bPvKjAP8HEofjkDgch8ThOCQOxyFxOA6Jw3FIHI5D4nAcEofjkDgch8ThOCQOxyFxOA6Jw3FIHI5D4nAcEofjkDgch8ThOCQOxyFxOA6Jw3FIHI5D4nAcEofjkDgch8ThOCQOxyFxOA6Jw3FIHI5D4nAcEofjkDgch8ThOCQOxyFxOA6Jw3FIHI5D4nAcEofjkDgch8ThOCQOxyFxOA6Jw3FIHI5D4nAcEofjfAMgnbnG3vSnCgAAAABJRU5ErkJggg==';
    final temp = await Directory.systemTemp.createTemp('alvenook-barcode');
    addTearDown(() => temp.delete(recursive: true));
    final image = await File('${temp.path}/ean13.png')
        .writeAsBytes(base64Decode(encoded));
    final scanner = MobileScannerController(autoStart: false);
    addTearDown(scanner.dispose);
    final decoded = await scanner.analyzeImage(
      image.path,
      formats: [BarcodeFormat.ean13],
    );
    expect(
      decoded?.barcodes.map((item) => item.rawValue),
      contains('3017620422003'),
    );
    final lookup = ScanService(country: () async => 'es');
    final result = await lookup.findByCode(decoded!.barcodes.first.rawValue!);
    expect(result.products.map((item) => item.id), ['qa-catalog-a']);
    expect(result.products.single.currency, 'EUR');
    expect(result.products.single.newPrice, 29.5);
  });

  testWidgets(
    'Android: watchlist and favorites isolation, plus reel lifecycle',
    (tester) async {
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
      final favorites = FavoriteService.instance;
      final watchlist = WatchlistService.instance;
      const validId = 'qa-catalog-a';
      const missingId = 'qa-missing-item';
      final available = Product.fromMap({
        'name': 'QA wireless headset',
        'newPrice': 29.5,
        'currency': 'EUR',
      }, validId);
      final unavailable = Product.fromMap({
        'name': 'QA unavailable item',
        'newPrice': 10,
        'currency': 'EUR',
      }, missingId);
      await firebase.signOut();
      await auth.syncCachedToken();
      expect(await watchlist.addWatch(available), isTrue);
      expect(await watchlist.addWatch(unavailable), isTrue);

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
      await watchlist.migrateLocalToFirestore();
      final saved = await watchlist.getWatchlistOnce(reportErrors: true);
      expect(saved.map((row) => row.id), [validId]);
      expect(saved.single.newPrice, 29.5);
      expect(saved.single.currency, 'EUR');
      expect(await favorites.addFavorite(available), isTrue);
      expect(
        (await favorites.getFavoritesOnce(reportErrors: true))
            .map((row) => row.id),
        [validId],
      );

      final temp = await Directory.systemTemp.createTemp('alvenook-reel');
      addTearDown(() => temp.delete(recursive: true));
      final video = await File('${temp.path}/fixture.mp4')
          .writeAsBytes(fixture);
      final token = await auth.getIdToken();
      final headers = {HttpHeaders.authorizationHeader: 'Bearer $token'};
      const acceptancePath = '/api/account/community-acceptance';
      final before = await ApiService.instance.get(
        acceptancePath,
        extraHeaders: headers,
      );
      expect(before['accepted'], isFalse);
      final accepted = await ApiService.instance.post(
        acceptancePath,
        extraHeaders: headers,
        body: {'version': before['version']},
      );
      expect(accepted['accepted'], isTrue);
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
      expect((await watchlist.getWatchlistOnce()).map((row) => row.id), [
        missingId,
      ]);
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
      expect(await favorites.getFavoritesOnce(reportErrors: true), isEmpty);
      expect(await watchlist.getWatchlistOnce(reportErrors: true), isEmpty);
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
      await firebase.signInWithEmailAndPassword(
        email: member,
        password: password,
      );
      await auth.syncCachedToken();
      expect(await favorites.removeFavorite(validId), isTrue);
      expect(await watchlist.removeWatch(validId), isTrue);
      expect(await favorites.getFavoritesOnce(reportErrors: true), isEmpty);
      expect(await watchlist.getWatchlistOnce(reportErrors: true), isEmpty);
      await firebase.signOut();
      await auth.syncCachedToken();
      expect(
        (await reels.getFeed()).items.any((row) => row.id == reel.id),
        isFalse,
      );
    },
  );
}
