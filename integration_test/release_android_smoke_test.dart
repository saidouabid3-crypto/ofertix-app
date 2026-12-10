// ignore_for_file: deprecated_member_use
import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ofertix/core/config/api_config.dart';
import 'package:ofertix/core/navigation/app_router.dart';
import 'package:ofertix/core/navigation/app_routes.dart';
import 'package:ofertix/core/navigation/app_shell.dart';
import 'package:ofertix/features/country_selection/country_selection_screen.dart';
import 'package:ofertix/features/onboarding/onboarding_screen.dart';
import 'package:ofertix/main.dart';
import 'package:ofertix/widgets/bottom_nav.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _staging = 'https://alvenook-release-staging.onrender.com';

Future<void> _until(WidgetTester tester, Finder finder) async {
  for (var attempt = 0; attempt < 75; attempt++) {
    await tester.pump(const Duration(milliseconds: 120));
    if (finder.evaluate().isNotEmpty) return;
  }
  expect(finder, findsOneWidget);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Android guest onboarding and access to staging', (tester) async {
    expect(Platform.isAndroid, isTrue);
    expect(
      ApiConfig.baseUrl,
      _staging,
      reason: 'Do not run the smoke test against production.',
    );
    final http = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    addTearDown(() => http.close(force: true));
    Future<(int, Map<String, dynamic>)> get(String path) async {
      final request = await http.getUrl(Uri.parse('$_staging$path'));
      final response = await request.close().timeout(
        const Duration(seconds: 60),
      );
      final body = await response.transform(utf8.decoder).join();
      return (response.statusCode, jsonDecode(body) as Map<String, dynamic>);
    }

    final health = await get('/health/ready');
    expect(health.$1, 200);
    expect(health.$2['data']['firebase'], 'not_configured');
    final admin = await get('/setup/admin');
    expect(admin.$1, 401);

    final preferences = await SharedPreferences.getInstance();
    await preferences.clear();
    await EasyLocalization.ensureInitialized();
    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const [
          Locale('es'),
          Locale('en'),
          Locale('fr'),
          Locale('ar'),
        ],
        path: 'assets/lang',
        fallbackLocale: const Locale('es'),
        startLocale: const Locale('es'),
        child: const OfertixApp(),
      ),
    );
    await _until(tester, find.byType(OnboardingScreen));
    final localizationContext = tester.element(find.byType(OnboardingScreen));
    final nextText = 'onboarding.next'.tr(context: localizationContext);
    final startText = 'onboarding.start'.tr(context: localizationContext);
    for (final caption in [nextText, nextText, startText]) {
      final button = find.widgetWithText(ElevatedButton, caption);
      await _until(tester, button);
      await tester.tap(button);
      await tester.pump(const Duration(milliseconds: 450));
    }
    await _until(tester, find.byType(CountrySelectionScreen));
    final countryContext = tester.element(find.byType(CountrySelectionScreen));
    await tester.tap(
      find.widgetWithText(
        ElevatedButton,
        'country.continue'.tr(context: countryContext),
      ),
    );
    await _until(tester, find.byType(AppShell));
    final tabs = find.descendant(
      of: find.byType(BottomNav),
      matching: find.byType(InkWell),
    );
    expect(tabs, findsNWidgets(5));
    for (final index in [1, 2, 3, 4, 0]) {
      await tester.tap(tabs.at(index));
      await tester.pump(const Duration(milliseconds: 600));
      expect(
        tester.widget<BottomNav>(find.byType(BottomNav)).currentIndex,
        index,
      );
      expect(tester.takeException(), isNull);
    }

    AppRouter.navigatorKey.currentState!.pushNamed(
      AppRoutes.adminCommandCenter,
    );
    await _until(tester, find.byIcon(Icons.lock_rounded));
    expect(find.byType(ErrorWidget), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
