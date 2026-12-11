import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/core/theme/app_theme.dart';
import 'package:ofertix/features/home/home_screen.dart';
import 'package:ofertix/models/home_feed.dart';
import 'package:ofertix/models/product.dart';
import 'package:ofertix/providers/watchlist_provider.dart';
import 'package:ofertix/widgets/daily_ai_hunt_section.dart';
import 'package:ofertix/widgets/home_section.dart';
import 'package:ofertix/widgets/product_grid_card.dart';
import 'package:ofertix/widgets/release_error_fallback.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A slice of the live `GET /home-feed` payload from 2026-12-06, plus the
/// rows that parsing used to reject or that blow out a phone-width card.
Map<String, dynamic> _liveFeed({String country = 'es'}) {
  return {
    'country': country,
    'currency': 'EUR',
    'aiStatus': null,
    'stores': [
      {'name': 'OPPO', 'count': 5},
      'not-a-facet',
    ],
    'categories': [
      {'name': 'phones', 'count': 4},
    ],
    'sections': {
      'hotDeals': [
        _liveOppo(),
        {
          'id': 'poison',
          'name': 'Broken row',
          'dealDNA': {1: 'not a string key'},
        },
      ],
      'globalOnline': [_liveMonthly(), _liveHtmlTitle()],
    },
    'products': [_liveOppo()],
  };
}

Map<String, dynamic> _liveOppo() {
  return {
    'id': 'impact_38996_5011100430',
    'name': 'OPPO Reno13 Pro 5G 12 GB RAM + 512 GB ROM',
    'fullTitle': 'OPPO Reno13 Pro 5G 12 GB RAM + 512 GB ROM Graphite',
    'newPrice': 59900.0,
    'oldPrice': 79900.0,
    'discount': 25,
    'currency': 'EUR',
    'currencyCode': 'EUR',
    'store': 'OPPO',
    'image': 'https://cdn.example/oppo.jpg',
    'images': ['https://cdn.example/oppo.jpg', 'not a url'],
    'aiVerdict': null,
    'priceType': null,
    'pricePeriod': null,
    'countryCode': 'global',
    'country': 'global',
    'availableCountries': ['es'],
    'shipsTo': ['es'],
    'isExplicitlyGlobal': true,
    'status': 'active',
    'visibleToUsers': true,
  };
}

Map<String, dynamic> _liveMonthly() {
  return {
    'id': 'impact_44028_Plus-Monthly',
    'name': 'Mulerun Plus (Monthly)',
    'newPrice': 20,
    'oldPrice': 0,
    'currency': r'US$',
    'priceType': 'monthly',
    'pricePeriod': 'month',
    'store': 'MuleRun',
    'image': 'http://cdn.example/plus.jpg',
    'aiVerdict': null,
    'status': 'active',
    'visibleToUsers': true,
    'countryCode': 'global',
  };
}

Map<String, dynamic> _liveHtmlTitle() {
  return {
    'id': 'impact_12108_1106461399537045519',
    'name': 'Mens shirt New Men&#039;s Casual Blouse',
    'newPrice': null,
    'oldPrice': 'Infinity',
    'discount': 'nope',
    'currency': null,
    'store': null,
    'image': null,
    'images': const [],
    'aiVerdict': null,
    'status': 'active',
    'visibleToUsers': true,
  };
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    setupFirebaseCoreMocks();
    await Firebase.initializeApp();
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  test(
    'live home-feed rows parse, and a bad nested field does not drop the row',
    () {
      final feed = HomeFeed.fromMap(_liveFeed(country: 'gb'));

      expect(feed.hotDeals.map((p) => p.id), [
        'impact_38996_5011100430',
        'poison',
      ]);
      expect(feed.hotDeals.last.name, 'Broken row');
      expect(feed.hotDeals.last.newPrice, 0);
      final oppo = feed.hotDeals.first;
      expect(oppo.newPrice, 59900);
      expect(oppo.oldPrice, 79900);
      expect(oppo.discount, 25);
      expect(oppo.currency, 'EUR');
      expect(oppo.newPrice.isFinite, isTrue);
      expect(Uri.parse(oppo.image).host, 'opsg-imgcdn-eu.heytapimg.com');

      final monthly = feed.globalOnline.first;
      expect(monthly.isMonthlyPrice, isTrue);
      expect(monthly.currency, 'USD');
      expect(monthly.image, 'https://cdn.example/plus.jpg');

      final shirt = feed.globalOnline[1];
      expect(shirt.name, "Mens shirt New Men's Casual Blouse");
      expect(shirt.newPrice, 0);
      expect(shirt.oldPrice, 0);
      expect(shirt.currency, isEmpty);
      expect(shirt.image, isEmpty);

      expect(feed.stores.map((s) => s.name), ['OPPO']);
      expect(feed.categories.single.name, 'phones');
    },
  );

  test('non-finite prices do not throw while formatting', () {
    final product = Product.fromMap({
      'name': 'Broken',
      'newPrice': 'NaN',
      'oldPrice': 'Infinity',
      'currency': 'EUR',
    }, 'nan');
    expect(product.newPrice, 0);
    expect(product.oldPrice, 0);
    expect(product.discount, 0);
  });

  testWidgets('hunt loading row fits a phone width', (tester) async {
    final errors = <FlutterErrorDetails>[];
    final previous = FlutterError.onError;
    FlutterError.onError = errors.add;
    addTearDown(() => FlutterError.onError = previous);

    await tester.binding.setSurfaceSize(const Size(406, 904));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('es')],
        path: 'assets/lang',
        assetLoader: const _Loader(),
        fallbackLocale: const Locale('es'),
        startLocale: const Locale('es'),
        child: Builder(
          builder: (context) {
            return MaterialApp(
              locale: context.locale,
              supportedLocales: context.supportedLocales,
              localizationsDelegates: context.localizationDelegates,
              theme: AppTheme.lightTheme,
              home: const Scaffold(
                body: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: DailyAiHuntSection(forceLoading: true),
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    FlutterError.onError = previous;

    expect(errors.map((e) => e.exceptionAsString()).join('\n'), isEmpty);
    expect(find.text('Alvenook AI buscando ofertas...'), findsWidgets);
  });

  testWidgets('live catalog cards lay out on a phone', (tester) async {
    final feed = HomeFeed.fromMap(_liveFeed(country: 'gb'));
    final products = [...feed.hotDeals, ...feed.globalOnline];
    final errors = <FlutterErrorDetails>[];
    final previous = FlutterError.onError;
    FlutterError.onError = errors.add;
    addTearDown(() => FlutterError.onError = previous);

    await tester.binding.setSurfaceSize(const Size(406, 904));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('es')],
        path: 'assets/lang',
        assetLoader: const _Loader(),
        fallbackLocale: const Locale('es'),
        startLocale: const Locale('es'),
        child: Builder(
          builder: (context) {
            return ChangeNotifierProvider(
              create: (_) => WatchlistProvider(),
              child: MaterialApp(
                locale: context.locale,
                supportedLocales: context.supportedLocales,
                localizationsDelegates: context.localizationDelegates,
                theme: AppTheme.lightTheme,
                home: Scaffold(
                  body: GridView.builder(
                    itemCount: products.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.58,
                        ),
                    itemBuilder: (context, index) {
                      return ProductGridCard(
                        product: products[index],
                        onTap: () {},
                      );
                    },
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
    await tester.pump();
    FlutterError.onError = previous;

    expect(errors.map((e) => e.exceptionAsString()).join('\n'), isEmpty);
    expect(find.textContaining('OPPO Reno13'), findsOneWidget);
    expect(find.textContaining("Men's"), findsOneWidget);
    expect(find.textContaining('59.900'), findsWidgets);
    expect(find.textContaining('599,00'), findsNothing);
    expect(find.textContaining(r'US$'), findsWidgets);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('spanish Home shows the header and a live-shaped product', (
    tester,
  ) async {
    final feed = HomeFeed.fromMap(_liveFeed());
    await tester.binding.setSurfaceSize(const Size(411, 914));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('es')],
        path: 'assets/lang',
        assetLoader: const _Loader(),
        fallbackLocale: const Locale('es'),
        startLocale: const Locale('es'),
        child: Builder(
          builder: (context) {
            return ChangeNotifierProvider(
              create: (_) => WatchlistProvider(),
              child: MaterialApp(
                locale: context.locale,
                supportedLocales: context.supportedLocales,
                localizationsDelegates: context.localizationDelegates,
                theme: AppTheme.lightTheme,
                home: HomeScreen(initialFeed: feed),
              ),
            );
          },
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Alvenook'), findsOneWidget);
    expect(find.textContaining('OPPO Reno13'), findsWidgets);
    expect(find.text('No se pudo mostrar esta sección'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('a section error stays one row and leaves the rest visible', (
    tester,
  ) async {
    final previous = ErrorWidget.builder;
    ErrorWidget.builder = (details) =>
        ReleaseErrorFallback(message: details.exception.toString());
    addTearDown(() => ErrorWidget.builder = previous);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: const [
              Text('Inicio sigue aquí'),
              _Boom(),
              Text('El resto del inicio sigue aquí'),
            ],
          ),
        ),
      ),
    );
    expect(tester.takeException(), isA<StateError>());
    await tester.pump();

    expect(find.text('Inicio sigue aquí'), findsOneWidget);
    expect(find.text('El resto del inicio sigue aquí'), findsOneWidget);
    expect(find.byType(ReleaseErrorFallback), findsOneWidget);
    expect(find.text('No se pudo mostrar esta sección'), findsOneWidget);
    final box = tester.getSize(find.byType(ReleaseErrorFallback));
    expect(box.height, lessThan(160));

    await tester.longPress(find.byIcon(Icons.error_outline));
    await tester.pump();
    expect(find.textContaining('section failed'), findsOneWidget);
    // The binding checks this before tearDown. Leaving the fallback builder
    // in place fails the test even though tearDown would restore it.
    ErrorWidget.builder = previous;
  });

  testWidgets(
    'one broken Home section leaves the header and the next section',
    (tester) async {
      final previous = FlutterError.onError;
      FlutterError.onError = (_) {};
      addTearDown(() => FlutterError.onError = previous);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                Text('Alvenook'),
                HomeSection(builder: _boomSection),
                Text('Ofertas'),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Alvenook'), findsOneWidget);
      expect(find.text('Ofertas'), findsOneWidget);
      expect(find.text('No se pudo mostrar esta sección'), findsOneWidget);
      await tester.longPress(find.byIcon(Icons.error_outline));
      await tester.pump();
      expect(find.textContaining('section failed'), findsOneWidget);
    },
  );
}

Widget _boomSection(BuildContext context) {
  throw StateError('section failed');
}

class _Boom extends StatelessWidget {
  const _Boom();

  @override
  Widget build(BuildContext context) {
    throw StateError('section failed');
  }
}

class _Loader extends AssetLoader {
  const _Loader();

  static const _copy = {
    'home.aiHunt.loading': 'Alvenook AI buscando ofertas...',
    'home.aiHunt.title': 'Caza IA',
    'home.aiHunt.unavailable': 'No disponible',
    'home.aiHunt.retry': 'Reintentar',
    'product.cardMeta': '{reviews} reseñas · {sold} ventas',
    'product.priceCurrent': 'Precio actual',
    'product.approxPrice': 'Precio aprox.',
    'productTrust.priceNeedsReviewShort': 'Precio por revisar',
    'price.perMonth': '/mes',
    'product.watchlist.added': 'Guardado',
    'product.watchlist.removed': 'Quitado',
    'watchlist.guestSaved': 'Guardado en el teléfono',
    'common.saveFailed': 'No se pudo guardar',
  };

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) async => _copy;
}
