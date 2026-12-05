import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/core/theme/app_theme.dart';
import 'package:ofertix/features/home/home_provider.dart';
import 'package:ofertix/features/home/home_screen.dart';
import 'package:ofertix/models/home_feed.dart';
import 'package:ofertix/providers/watchlist_provider.dart';
import 'package:ofertix/widgets/skeleton_box.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

late Map<String, dynamic> _spanish;

class _MemoryLoader extends AssetLoader {
  const _MemoryLoader();

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) async {
    return _spanish;
  }
}

HomeFeed _feedWith(String name) {
  return HomeFeed.fromMap({
    'sections': {
      'hotDeals': [
        {
          'id': 'p1',
          'name': name,
          'newPrice': 19.9,
          'oldPrice': 40,
          'currency': 'EUR',
          'image': 'https://example.com/a.jpg',
          'store': 'Tienda',
          'isHot': true,
          'isOnline': true,
          'countryCode': 'es',
        },
      ],
    },
  });
}

Future<void> _pump(WidgetTester tester, {required HomeCatalog catalog}) async {
  tester.view.devicePixelRatio = 2.625;
  tester.view.physicalSize = const Size(1080, 2400);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const [
        Locale('es'),
        Locale('en'),
        Locale('fr'),
        Locale('ar'),
      ],
      path: 'assets/lang',
      assetLoader: const _MemoryLoader(),
      fallbackLocale: const Locale('es'),
      startLocale: const Locale('es'),
      child: Builder(
        builder: (context) {
          return MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.15)),
            child: MultiProvider(
              providers: [
                ChangeNotifierProvider(create: (_) => WatchlistProvider()),
              ],
              child: MaterialApp(
                locale: context.locale,
                supportedLocales: context.supportedLocales,
                localizationsDelegates: context.localizationDelegates,
                theme: AppTheme.lightTheme,
                home: HomeScreen(catalog: catalog, showRemoteSections: false),
              ),
            ),
          );
        },
      ),
    ),
  );
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({'selected_country': 'es'});
    await EasyLocalization.ensureInitialized();
    _spanish = Map<String, dynamic>.from(
      jsonDecode(await File('assets/lang/es.json').readAsString()) as Map,
    );
  });

  test('Home can be created when Firebase was not initialized', () {
    expect(HomeProvider.new, returnsNormally);
  });

  test('a broken catalog payload does not throw', () {
    final feed = HomeFeed.fromMap({
      'country': null,
      'sections': {
        'hotDeals': [
          null,
          'nope',
          {
            'id': null,
            'name': null,
            'price': null,
            'image': null,
            'store': null,
            'discount': 'nope',
            'dealDNA': 'bad',
            'mediaQuality': ['x'],
            'variants': {'not': 'list'},
          },
        ],
      },
      'stores': [
        null,
        'x',
        {'name': 'Tienda'},
      ],
      'categories': 'nope',
      'products': [
        {'name': 'Solo nombre', 'newPrice': 4, 'currency': 'EUR'},
      ],
    });

    expect(feed.stores.map((facet) => facet.name), ['Tienda']);
    expect(feed.products, isNotEmpty);
  });

  testWidgets('slow catalog shows skeletons then the product', (tester) async {
    await _pump(
      tester,
      catalog: HomeCatalog(
        loadFeed: (_) async {
          await Future<void>.delayed(const Duration(milliseconds: 400));
          return _feedWith('Auriculares');
        },
      ),
    );

    expect(find.byType(SkeletonBox), findsWidgets);
    expect(find.text('Auriculares'), findsNothing);
    expect(find.byType(ErrorWidget), findsNothing);

    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();

    expect(find.text('Auriculares'), findsWidgets);
    expect(find.byType(ErrorWidget), findsNothing);
    await tester.pump(const Duration(milliseconds: 200));
  });

  testWidgets('timeout shows a Spanish retry state', (tester) async {
    await _pump(
      tester,
      catalog: HomeCatalog(
        loadFeed: (_) async => throw TimeoutException('catalog'),
        loadProducts: (_) async => throw TimeoutException('catalog'),
      ),
    );
    await tester.pump();

    expect(
      find.text(
        'El catálogo está ocupado ahora. Desliza para actualizar o inténtalo en un momento.',
      ),
      findsOneWidget,
    );
    expect(find.text('Reintentar'), findsOneWidget);
    expect(find.byType(ErrorWidget), findsNothing);
  });

  testWidgets('an API error shows a friendly retry and can recover', (
    tester,
  ) async {
    var calls = 0;
    await _pump(
      tester,
      catalog: HomeCatalog(
        loadFeed: (_) async {
          calls += 1;
          if (calls == 1) throw Exception('HTTP 500');
          return _feedWith('Cafetera');
        },
        loadProducts: (_) async => throw Exception('HTTP 500'),
      ),
    );
    await tester.pump();

    expect(
      find.text(
        'No se pudieron cargar las ofertas. Revisa tu conexión e inténtalo de nuevo.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('HTTP 500'), findsNothing);
    expect(find.byType(ErrorWidget), findsNothing);

    await tester.tap(find.text('Reintentar'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Cafetera'), findsWidgets);
    expect(find.byType(ErrorWidget), findsNothing);
    await tester.pump(const Duration(milliseconds: 200));
  });

  testWidgets('an empty catalog offers a retry', (tester) async {
    await _pump(
      tester,
      catalog: HomeCatalog(
        loadFeed: (_) async => HomeFeed.empty(),
        loadProducts: (_) async => const [],
      ),
    );
    await tester.pump();

    expect(find.text('Aún no hay ofertas'), findsOneWidget);
    expect(find.text('Reintentar'), findsOneWidget);
    expect(find.textContaining('HTTP'), findsNothing);
    expect(find.byType(ErrorWidget), findsNothing);
  });
}
