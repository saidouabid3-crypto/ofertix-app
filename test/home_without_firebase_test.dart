import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/core/theme/app_theme.dart';
import 'package:ofertix/features/home/home_screen.dart';
import 'package:ofertix/models/home_feed.dart';
import 'package:ofertix/providers/watchlist_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Home used to throw `[core/no-app]` while constructing its provider when
/// Firebase startup timed out, which replaced the whole tab with the error row.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('Home renders a product when Firebase was not initialized', (
    tester,
  ) async {
    final feed = HomeFeed.fromMap({
      'country': 'es',
      'currency': 'EUR',
      'sections': {
        'hotDeals': [
          {
            'id': 'live-1',
            'name': 'EVO LANTERN',
            'newPrice': 129,
            'oldPrice': 279,
            'discount': 54,
            'currency': 'USD',
            'store': 'FLEXTAIL',
            'image': 'https://cdn.example/lantern.jpg',
            'status': 'active',
            'visibleToUsers': true,
            'countryCode': 'global',
          },
        ],
      },
      'products': [],
    });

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
    expect(find.textContaining('EVO LANTERN'), findsWidgets);
    expect(find.text('No se pudo mostrar esta sección'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });
}

class _Loader extends AssetLoader {
  const _Loader();

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) async =>
      const {
        'coupons.title': 'Cupones',
        'home.searchHint': 'Buscar',
        'home.hotDeals': 'Ofertas destacadas',
        'common.viewAll': 'Ver todo',
        'home.dealOfDay': 'Oferta del día',
        'product.priceCurrent': 'Precio actual',
        'product.approxPrice': 'Precio aprox.',
        'productTrust.priceNeedsReviewShort': 'Precio por revisar',
        'price.perMonth': '/mes',
        'product.cardMeta': '{reviews} reseñas · {sold} ventas',
        'categories.fashion': 'Moda',
        'categories.electronics': 'Electrónica',
        'categories.cars': 'Coches',
        'categories.home': 'Casa',
        'categories.beauty': 'Belleza',
        'categories.sports': 'Deportes',
        'categories.kids': 'Niños',
        'categories.gaming': 'Gaming',
        'categories.food': 'Comida',
        'categories.supermarket': 'Supermercado',
        'categories.pharmacy': 'Farmacia',
        'categories.travel': 'Viajes',
        'categories.tools': 'Herramientas',
        'categories.phones': 'Móviles',
        'categories.computers': 'Ordenadores',
        'categories.pets': 'Mascotas',
        'home.photoSearch': 'Foto',
        'common.profile': 'Perfil',
      };
}
