import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/features/home/catalog_screen.dart';
import 'package:ofertix/models/product.dart';
import 'package:ofertix/models/products_page.dart';
import 'package:ofertix/providers/watchlist_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Texts extends AssetLoader {
  const _Texts();
  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async => {
    'catalog.browseAll': 'Ver todos los productos',
    'catalog.loadMore': 'Cargar más productos',
    'catalog.empty': 'Sin productos',
  };
}

Product _item(String id, String label, String currency) => Product.fromMap({
  'id': id,
  'name': label,
  'newPrice': 20,
  'currency': currency,
  'store': 'Fixture',
  'countryCode': 'es',
}, id);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets(
    'catalog loads a second page without showing mismatched currencies',
    (tester) async {
      final called = <int>[];
      final screen = CatalogScreen(
        loadCountry: () async => 'es',
        loadPage: (page, market) async {
          called.add(page);
          expect(market, 'es');
          final first = _item('first', 'Primero', 'EUR');
          return page == 1
              ? ProductsPage(
                  products: [first, _item('usd', 'Foreign', 'USD')],
                  count: 2,
                  hasMore: true,
                )
              : ProductsPage(
                  products: [first, _item('second', 'Segundo', 'EUR')],
                  count: 2,
                  hasMore: false,
                );
        },
      );
      await tester.pumpWidget(
        EasyLocalization(
          supportedLocales: const [Locale('es')],
          path: 'unused',
          saveLocale: false,
          assetLoader: const _Texts(),
          child: Builder(
            builder: (context) => ChangeNotifierProvider(
              create: (_) => WatchlistProvider(),
              child: MaterialApp(
                locale: context.locale,
                supportedLocales: context.supportedLocales,
                localizationsDelegates: context.localizationDelegates,
                home: screen,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Primero'), findsOneWidget);
      expect(find.text('Foreign'), findsNothing);
      expect(called, [1]);
      await tester.tap(find.byKey(const ValueKey('catalog-load-more')));
      await tester.pumpAndSettle();
      expect(called, [1, 2]);
      expect(find.text('Primero'), findsOneWidget);
      expect(find.text('Segundo'), findsOneWidget);
      expect(find.byKey(const ValueKey('catalog-load-more')), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    },
  );
}
