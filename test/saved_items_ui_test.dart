import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/features/favorites/favorites_screen.dart';
import 'package:ofertix/features/watchlist/watchlist_screen.dart';
import 'package:ofertix/models/product.dart';
import 'package:ofertix/providers/watchlist_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  final saved = Product.fromMap({
    'id': 'saved-101',
    'name': 'Cafe saved',
    'newPrice': 13,
    'currency': 'EUR',
  }, 'saved-101');

  for (final watching in [false, true]) {
    final module = watching ? 'watchlist' : 'favorites';
    final tile = find.byKey(
      ValueKey('${watching ? 'watchlist' : 'fav'}-saved-101'),
    );
    Widget page(
      Future<List<Product>> Function() load,
      Future<bool> Function(String) remove,
    ) => watching
        ? WatchlistScreen(loadItems: load, removeItem: remove)
        : FavoritesScreen(loadItems: load, removeItem: remove);
    testWidgets('$module keeps the saved item when deletion is refused', (
      tester,
    ) async {
      final requests = <String>[];
      await _mount(
        tester,
        page(() async => [saved], (id) async {
          requests.add(id);
          return false;
        }),
      );
      await tester.drag(tile, const Offset(-240, 0));
      await tester.pumpAndSettle();
      expect(requests, ['saved-101']);
      expect(tile, findsOneWidget);
      expect(find.text('Try again later'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('$module removes the row after confirmation only', (
      tester,
    ) async {
      await _mount(
        tester,
        page(() async => [saved], (id) async => id == 'saved-101'),
      );
      await tester.drag(tile, const Offset(-240, 0));
      await tester.pumpAndSettle();
      expect(tile, findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('$module distinguishes a failed load from an empty list', (
      tester,
    ) async {
      await _mount(
        tester,
        page(() async => throw StateError('offline'), (_) async => false),
      );
      expect(find.text('Retry'), findsOneWidget);
    });
  }
}

Future<void> _mount(WidgetTester tester, Widget screen) async {
  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const [Locale('en')],
      startLocale: const Locale('en'),
      fallbackLocale: const Locale('en'),
      path: 'assets/lang',
      assetLoader: const _Translations(),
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
}

class _Translations extends AssetLoader {
  const _Translations();
  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async => {
    'errors.serviceBusy': 'Try again later',
    'common.retry': 'Retry',
  };
}
