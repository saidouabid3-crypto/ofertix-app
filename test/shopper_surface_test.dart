import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/core/theme/app_theme.dart';
import 'package:ofertix/features/product_details/product_details_screen.dart';
import 'package:ofertix/models/coupon_model.dart';
import 'package:ofertix/models/product.dart';
import 'package:ofertix/providers/watchlist_provider.dart';
import 'package:ofertix/widgets/coupon_ticket_card.dart';
import 'package:ofertix/widgets/product_grid_card.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

late Map<String, dynamic> _spanish;

class _MemoryLoader extends AssetLoader {
  const _MemoryLoader();

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) {
    return Future<Map<String, dynamic>?>.value(_spanish);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
    _spanish = Map<String, dynamic>.from(
      jsonDecode(await File('assets/lang/es.json').readAsString()) as Map,
    );
  });

  testWidgets('catalog cards keep each currency and the monthly label', (
    tester,
  ) async {
    final errors = <FlutterErrorDetails>[];
    final previous = FlutterError.onError;
    FlutterError.onError = errors.add;
    addTearDown(() => FlutterError.onError = previous);

    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final products = [
      Product.fromMap({
        'name': 'OPPO Reno13 Pro 5G',
        'newPrice': 599,
        'oldPrice': 799,
        'currency': 'EUR',
        'store': 'OPPO',
        'image':
            'https://www.oppo.com/es/product/oppo-reno13-pro-5g.P.P1100186',
      }, 'oppo'),
      Product.fromMap({
        'name': 'Jules | Comfortable',
        'newPrice': 32.99,
        'oldPrice': 45.99,
        'currency': 'GBP',
        'store': 'Fitory',
        'image': 'https://cdn.example/jules.jpg',
      }, 'gbp'),
      Product.fromMap({
        'name': 'Mulerun Plus (Monthly)',
        'newPrice': 20,
        'currency': 'USD',
        'priceType': 'monthly',
        'pricePeriod': 'month',
        'store': 'MuleRun',
        'image': 'https://mulerun.com/assets/static/mule_logo.svg',
      }, 'month'),
    ];

    await _pump(
      tester,
      ChangeNotifierProvider(
        create: (_) => WatchlistProvider(),
        child: Scaffold(
          body: ListView(
            children: [
              for (final product in products)
                SizedBox(
                  height: 280,
                  child: ProductGridCard(product: product, onTap: () {}),
                ),
            ],
          ),
        ),
      ),
    );
    FlutterError.onError = previous;

    expect(
      errors.map((error) => error.exceptionAsString()).join('\n'),
      isEmpty,
    );
    expect(find.textContaining('599,00 €'), findsOneWidget);
    expect(find.textContaining('799,00 €'), findsOneWidget);
    expect(find.textContaining('-25%'), findsOneWidget);
    expect(find.textContaining('32,99 £'), findsOneWidget);
    expect(find.textContaining('20,00 US\$'), findsOneWidget);
    expect(find.textContaining('/mes'), findsOneWidget);
    expect(find.textContaining('59.900'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('a coupon card shows the offer terms the API stored', (
    tester,
  ) async {
    final coupon = CouponModel.fromJson({
      'id': 'impact_ad_12108_2362463',
      'title': 'DH202435OFFDEC',
      'code': null,
      'store': 'DHgate',
      'description':
          'Enjoy \$600-\$35 With Coupon "DH202435OFFDEC" at Dhgate.com',
      'currency': 'EUR',
      'discount_label': '',
      'trust_score': 50,
    });

    await _pump(tester, Scaffold(body: CouponTicketCard(coupon: coupon)));

    expect(find.text('DH202435OFFDEC'), findsOneWidget);
    expect(find.textContaining('Enjoy \$600-\$35'), findsOneWidget);
    expect(find.textContaining('%'), findsNothing);
  });

  testWidgets('product details fit a phone and keep the Reno price in euros', (
    tester,
  ) async {
    final errors = <FlutterErrorDetails>[];
    final previous = FlutterError.onError;
    FlutterError.onError = errors.add;
    addTearDown(() => FlutterError.onError = previous);

    await tester.binding.setSurfaceSize(const Size(360, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final product = Product.fromMap({
      'name': 'OPPO Reno13 Pro 5G 12 GB RAM + 512 GB ROM Plume Purple',
      'description':
          '"Estética urbana vanguardista", "AI Livephoto", "AI Editor"',
      'newPrice': 599,
      'oldPrice': 799,
      'discount': 80,
      'currency': 'EUR',
      'store': 'OPPO',
      'category': 'phones',
      'image':
          'https://www.oppo.com/es/product/oppo-reno13-pro-5g.P.P1100186?sku=1',
      'images': [
        'https://www.oppo.com/es/product/oppo-reno13-pro-5g.P.P1100186?sku=1',
      ],
      'priceType': null,
    }, 'impact_38996_5011100430');

    await _pump(tester, ProductDetailsScreen(product: product));
    await tester.pump(const Duration(milliseconds: 100));
    FlutterError.onError = previous;

    final overflow = errors
        .map((error) => error.exceptionAsString())
        .where((message) => message.contains('overflowed'))
        .join('\n');
    expect(overflow, isEmpty);
    expect(find.textContaining('599,00 €'), findsWidgets);
    expect(find.textContaining('799,00 €'), findsWidgets);
    expect(find.textContaining('-25%'), findsWidgets);
    expect(find.textContaining('/mes'), findsNothing);
    expect(find.textContaining('Estética urbana vanguardista'), findsWidgets);
    expect(find.textContaining('"AI Livephoto"'), findsNothing);
    expect(find.byIcon(Icons.image_not_supported_rounded), findsOneWidget);

    final share = tester.widget<Icon>(find.byIcon(Icons.share_rounded));
    expect(share.color, AppColors.ink);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });
}

Future<void> _pump(WidgetTester tester, Widget home) async {
  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const [Locale('es')],
      path: 'assets/lang',
      assetLoader: const _MemoryLoader(),
      fallbackLocale: const Locale('es'),
      startLocale: const Locale('es'),
      child: Builder(
        builder: (context) {
          return MaterialApp(
            locale: context.locale,
            supportedLocales: context.supportedLocales,
            localizationsDelegates: context.localizationDelegates,
            theme: AppTheme.lightTheme,
            home: home,
          );
        },
      ),
    ),
  );
  await tester.pump();
}
