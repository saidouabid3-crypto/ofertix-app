import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/features/product_details/offer_cost.dart';
import 'package:ofertix/features/product_details/offer_cost_sheet.dart';
import 'package:ofertix/models/product.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _locales = [Locale('es'), Locale('ar')];
late Map<String, Map<String, dynamic>> _values;

class _LocaleFiles extends AssetLoader {
  const _LocaleFiles();
  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async =>
      _values[locale.languageCode]!;
}

Widget _app(Locale locale, Widget home) => EasyLocalization(
  supportedLocales: _locales,
  path: 'assets/lang',
  assetLoader: const _LocaleFiles(),
  startLocale: locale,
  saveLocale: false,
  child: Builder(
    builder: (context) => MaterialApp(
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
      home: home,
    ),
  ),
);

Product _product([Map<String, dynamic> overrides = const {}]) =>
    Product.fromMap({
      'id': '',
      'name': 'OPPO SUPERVOOC 45W',
      'newPrice': 14.90,
      'currency': 'EUR',
      'isOnline': true,
      'store': 'OPPO',
      ...overrides,
    }, '');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
    _values = {
      for (final l in _locales)
        l.languageCode:
            jsonDecode(
                  File('assets/lang/${l.languageCode}.json').readAsStringSync(),
                )
                as Map<String, dynamic>,
    };
  });

  test('decimal input is exact; blank is not free shipping', () {
    expect(OfferCost.parseCents(''), isNull);
    expect(OfferCost.parseCents('14,90'), 1490);
    expect(OfferCost.parseCents('١٤٫٩٠'), 1490);
    expect(OfferCost.parseCents('۱۴.۹۰'), 1490);
    expect(OfferCost.parseCents('0', allowZero: true), 0);
    expect(OfferCost.parseCents('0'), isNull);
    for (final bad in [
      '1.234',
      '1,234.50',
      '1,2,3',
      '-1',
      '3€',
      '1e2',
      '1000000.01',
    ]) {
      expect(OfferCost.parseCents(bad, allowZero: true), isNull, reason: bad);
    }
    expect(OfferCost.listedCents(14.90), 1490);
    expect(OfferCost.listedCents(14.901), isNull);
    expect(OfferCost.listedCents(double.infinity), isNull);
  });

  for (final locale in _locales) {
    testWidgets(
      'compare from the product card action on a compact ${locale.languageCode} screen',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(360, 700));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          _app(locale, Scaffold(body: OfferCostButton(product: _product()))),
        );
        await tester.pumpAndSettle();
        final title =
            _values[locale.languageCode]!['offerCost']['title'] as String;
        final open = find.widgetWithText(OutlinedButton, title);
        await tester.ensureVisible(open);
        await tester.tap(open);
        await tester.pumpAndSettle();
        expect(find.byType(OfferCostSheet), findsOneWidget);
        final extras = find.byKey(const ValueKey('offer-cost-extras'));
        final other = find.byKey(const ValueKey('offer-cost-other'));
        final labels = _values[locale.languageCode]!['offerCost'] as Map;
        Finder label(String key) => find.textContaining(
          (labels[key] as String).split('{}').first.trim(),
        );
        expect(label('pending'), findsOneWidget);
        await tester.enterText(other, '17,95');
        await tester.pumpAndSettle();
        expect(label('otherLess'), findsNothing);
        await tester.enterText(extras, '4');
        await tester.pumpAndSettle();
        expect(find.textContaining('18,90'), findsOneWidget);
        expect(find.textContaining('0,95'), findsOneWidget);
        expect(label('otherLess'), findsOneWidget);
        await tester.enterText(extras, '0');
        await tester.pumpAndSettle();
        expect(label('thisLess'), findsOneWidget);
        await tester.enterText(other, '14,90');
        await tester.pumpAndSettle();
        expect(label('equal'), findsOneWidget);
        await tester.enterText(extras, '1.234');
        await tester.pumpAndSettle();
        expect(label('invalid'), findsOneWidget);
        expect(label('equal'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'comparison unavailable for USD, recurrence, or estimated pricing',
    (tester) async {
      for (final override in [
        {'currency': 'USD'},
        {'priceType': 'monthly'},
        {'priceAccuracy': 'estimated'},
        {'finalPriceInStore': true},
      ]) {
        await tester.pumpWidget(
          _app(
            _locales.first,
            Scaffold(body: OfferCostButton(product: _product(override))),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byIcon(Icons.calculate_outlined),
          findsNothing,
          reason: '$override',
        );
      }
    },
  );
}
