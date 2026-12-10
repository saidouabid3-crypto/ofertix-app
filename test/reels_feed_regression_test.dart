import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ofertix/core/errors/app_exception.dart';
import 'package:ofertix/features/smart_reels/smart_reels_screen.dart';
import 'package:ofertix/models/smart_reel_model.dart';
import 'package:ofertix/services/api_service.dart';
import 'package:ofertix/services/smart_reel_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

SmartReelModel _reel({String status = 'approved'}) => SmartReelModel.fromJson({
  'id': 'short-title',
  'title': 'Café',
  'creator_name': 'Creator',
  'status': status,
  'video_mp4_url': 'https://example.test/short.mp4',
});

class _FakeFeed extends SmartReelService {
  int requests = 0;
  bool failed = false;
  List<SmartReelModel> items = [];
  @override
  Future<ReelsFeedPage> getFeed({int limit = 10, String? cursor}) async {
    requests++;
    if (failed) throw const NetworkException('fixture only');
    return ReelsFeedPage(items: items, hasMore: false);
  }

  @override
  Future<void> trackView(String reelId) async {}
}

class _TestTranslations extends AssetLoader {
  const _TestTranslations();

  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async => {
    'reels.emptyTitle': 'Aún no hay reels',
    'reels.emptySubtitle': 'Aún no hay vídeos',
    'reels.loadError': 'No se pudieron cargar los reels',
    'reels.retry': 'Reintentar',
  };
}

Future<void> _mount(WidgetTester tester, Widget screen) async {
  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const [Locale('es')],
      startLocale: const Locale('es'),
      path: 'ignored',
      assetLoader: const _TestTranslations(),
      saveLocale: false,
      child: Builder(
        builder: (context) => MaterialApp(
          locale: context.locale,
          localizationsDelegates: context.localizationDelegates,
          supportedLocales: context.supportedLocales,
          home: screen,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  test(
    'explicit approval preserves valid short titles and unnamed authors',
    () {
      expect(_reel().isApprovedForFeed, isTrue);
      expect(_reel(status: '').isApprovedForFeed, isFalse);
      for (final state in [
        'pending',
        'hidden',
        'rejected',
        'deleted',
        'draft',
      ]) {
        expect(_reel(status: state).isApprovedForFeed, isFalse);
      }
    },
  );

  test('malformed transport response is not a successful empty feed', () async {
    final service = SmartReelService(
      api: ApiService.withClient(
        MockClient((_) async => http.Response('{}', 200)),
      ),
    );
    await expectLater(service.getFeed(), throwsA(isA<AppException>()));
  });

  testWidgets('returning to the Feed tab reloads a newly approved reel', (
    tester,
  ) async {
    final feed = _FakeFeed();
    final selected = ValueNotifier<bool>(true);
    addTearDown(selected.dispose);
    await _mount(
      tester,
      ValueListenableBuilder<bool>(
        valueListenable: selected,
        builder: (_, visible, _) => SmartReelsScreen(
          baseUrl: '',
          isVisible: visible,
          feedService: feed,
        ),
      ),
    );
    expect(feed.requests, 1);
    expect(find.text('Aún no hay reels'), findsOneWidget);
    selected.value = false;
    await tester.pumpAndSettle();
    feed.items = [_reel()];
    selected.value = true;
    await tester.pumpAndSettle();
    expect(feed.requests, 2);
    expect(find.byKey(const ValueKey('short-title')), findsOneWidget);
    expect(find.text('Aún no hay reels'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('going back from another screen reloads the Feed', (
    tester,
  ) async {
    final feed = _FakeFeed();
    await _mount(tester, SmartReelsScreen(baseUrl: '', feedService: feed));
    expect(feed.requests, 1);
    final navigator = Navigator.of(
      tester.element(find.byType(SmartReelsScreen)),
    );
    final pushed = navigator.push<void>(
      MaterialPageRoute(
        builder: (_) => const Scaffold(body: Text('Moderation fixture')),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Moderation fixture'), findsOneWidget);
    feed.items = [_reel()];
    navigator.pop();
    await tester.pumpAndSettle();
    await pushed;
    expect(feed.requests, 2);
    expect(find.byKey(const ValueKey('short-title')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('refresh failure is shown as an error instead of empty feed', (
    tester,
  ) async {
    final feed = _FakeFeed()..failed = true;
    await _mount(tester, SmartReelsScreen(baseUrl: '', feedService: feed));
    expect(find.text('No se pudieron cargar los reels'), findsOneWidget);
    expect(find.text('Aún no hay reels'), findsNothing);

    feed.failed = false;
    final retry = find.widgetWithText(ElevatedButton, 'Reintentar');
    expect(retry, findsOneWidget);
    await tester.tap(retry);
    await tester.pumpAndSettle();
    expect(feed.requests, 2);
    expect(find.text('Aún no hay reels'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
