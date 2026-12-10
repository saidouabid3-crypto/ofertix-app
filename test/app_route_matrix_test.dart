import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/core/config/store_flags.dart';
import 'package:ofertix/core/navigation/app_router.dart';
import 'package:ofertix/core/navigation/app_shell.dart';
import 'package:ofertix/features/country_selection/country_selection_screen.dart';
import 'package:ofertix/features/onboarding/onboarding_screen.dart';
import 'package:ofertix/widgets/bottom_nav.dart';
import 'package:ofertix/core/navigation/app_routes.dart';
import 'package:ofertix/core/navigation/route_fallback_screen.dart';
import 'package:ofertix/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

const surfaces = <String>[
  AppRoutes.onboarding,
  AppRoutes.countrySelection,
  AppRoutes.home,
  AppRoutes.auth,
  AppRoutes.login,
  AppRoutes.register,
  AppRoutes.passwordReset,
  AppRoutes.search,
  AppRoutes.deals,
  AppRoutes.dealFeed,
  AppRoutes.sell,
  AppRoutes.aiAssistant,
  AppRoutes.favorites,
  AppRoutes.watchlist,
  AppRoutes.alerts,
  AppRoutes.profile,
  AppRoutes.settings,
  AppRoutes.privacy,
  AppRoutes.terms,
  AppRoutes.about,
  AppRoutes.communityRules,
  AppRoutes.deleteAccount,
  AppRoutes.trending,
  AppRoutes.scan,
  AppRoutes.visualSearch,
  AppRoutes.voiceSearch,
  AppRoutes.coupons,
  AppRoutes.communityDeals,
  AppRoutes.aiDealBrain,
  AppRoutes.localNearby,
  AppRoutes.localStore,
  AppRoutes.merchantDashboard,
  AppRoutes.merchantAddStore,
  AppRoutes.merchantAddOffer,
  AppRoutes.notifications,
  AppRoutes.marketplaceMessages,
  '/product/route-test-item',
];

const _admin = <String>{
  AppRoutes.adminCommandCenter,
  AppRoutes.adminLocalReview,
};

const _gated = <String>{
  AppRoutes.rewards,
  AppRoutes.cashback,
  AppRoutes.mysteryBox,
  AppRoutes.geoAlerts,
};

late Map<String, Map<String, dynamic>> _translations;

class _LocalAssets extends AssetLoader {
  const _LocalAssets();
  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async =>
      _translations[locale.languageCode] ?? _translations['es']!;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
    _translations = {
      for (final code in ['es', 'ar', 'en', 'fr'])
        code:
            jsonDecode(File('assets/lang/$code.json').readAsStringSync())
                as Map<String, dynamic>,
    };
  });

  for (final route in [...surfaces, ..._gated, ..._admin]) {
    for (final lang in ['es', 'ar', 'en', 'fr']) {
      testWidgets('$lang opens $route on a compact phone without Firebase', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({
          'selected_theme': lang == 'ar' || lang == 'fr',
        });
        await tester.binding.setSurfaceSize(const Size(360, 800));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final captured = <FlutterErrorDetails>[];
        final oldErrorHandler = FlutterError.onError;
        FlutterError.onError = captured.add;
        addTearDown(() => FlutterError.onError = oldErrorHandler);
        var hasError = false;
        var hasFallback = false;
        var hasScreen = false;
        try {
          await tester.pumpWidget(
            EasyLocalization(
              supportedLocales: const [
                Locale('es'),
                Locale('ar'),
                Locale('en'),
                Locale('fr'),
              ],
              path: 'assets/lang',
              assetLoader: const _LocalAssets(),
              fallbackLocale: const Locale('es'),
              startLocale: Locale(lang),
              child: const OfertixApp(),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          AppRouter.navigatorKey.currentState!.pushNamedAndRemoveUntil(
            route,
            (_) => false,
            arguments: route == AppRoutes.localStore
                ? 'route-test-store'
                : null,
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pump(const Duration(seconds: 4));
          hasError = find.byType(ErrorWidget).evaluate().isNotEmpty;
          hasFallback = find.byType(RouteFallbackScreen).evaluate().isNotEmpty;
          hasScreen = find.byType(Scaffold).evaluate().isNotEmpty;
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(const Duration(seconds: 31));
          FlutterError.onError = oldErrorHandler;
        }
        expect(
          captured
              .map(
                (e) =>
                    '${e.exceptionAsString()} ${e.informationCollector?.call().take(2).join(' ')}',
              )
              .toList(),
          isEmpty,
          reason: route,
        );
        expect(hasError, isFalse, reason: route);
        expect(
          hasFallback,
          _gated.contains(route) ||
              (_admin.contains(route) &&
                  (!StoreFlags.includeAdmin ||
                      route == AppRoutes.adminLocalReview)),
          reason: route,
        );
        expect(hasScreen, isTrue, reason: route);
        expect(tester.takeException(), isNull, reason: route);
      });
    }
  }

  for (final code in ['es', 'ar']) {
    testWidgets(
      'fresh $code launch completes onboarding and opens all five tabs',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        await tester.binding.setSurfaceSize(const Size(320, 680));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          EasyLocalization(
            supportedLocales: const [
              Locale('es'),
              Locale('ar'),
              Locale('en'),
              Locale('fr'),
            ],
            path: 'assets/lang',
            assetLoader: const _LocalAssets(),
            fallbackLocale: const Locale('es'),
            startLocale: Locale(code),
            child: const OfertixApp(),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        expect(find.byType(OnboardingScreen), findsOneWidget);
        final translations = _translations[code]!;
        final next = find.widgetWithText(
          ElevatedButton,
          translations['onboarding.next'] as String,
        );
        for (var i = 0; i < 2; i++) {
          expect(next, findsOneWidget);
          await tester.tap(next);
          await tester.pumpAndSettle();
        }
        await tester.tap(
          find.widgetWithText(
            ElevatedButton,
            translations['onboarding.start'] as String,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(CountrySelectionScreen), findsOneWidget);
        await tester.tap(
          find.widgetWithText(
            ElevatedButton,
            translations['country.continue'] as String,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        expect(find.byType(AppShell), findsOneWidget);
        final tabs = find.descendant(
          of: find.byType(BottomNav),
          matching: find.byType(InkWell),
        );
        expect(tabs, findsNWidgets(5));
        for (final index in [1, 2, 3, 4, 0, 2]) {
          await tester.tap(tabs.at(index));
          await tester.pump();
          await tester.pump(const Duration(seconds: 2));
          expect(
            tester.widget<BottomNav>(find.byType(BottomNav)).currentIndex,
            index,
          );
          expect(tester.takeException(), isNull);
        }
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getBool('onboarding_completed'), isTrue);
        expect(prefs.getString('selected_country'), isNotEmpty);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 31));
        expect(tester.takeException(), isNull);
      },
    );
  }
}
