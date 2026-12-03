import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/core/theme/app_theme.dart';
import 'package:ofertix/features/auth/register_screen.dart';
import 'package:ofertix/features/country_selection/country_selection_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

late Map<String, dynamic> _spanish;

class _MemoryLoader extends AssetLoader {
  const _MemoryLoader();

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) {
    return Future<Map<String, dynamic>?>.value(_spanish);
  }
}

Future<void> _pump(WidgetTester tester, Widget home) async {
  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const [Locale('es'), Locale('ar')],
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
  await tester.pump(const Duration(milliseconds: 50));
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

  testWidgets('register uses the light theme and Spanish copy', (tester) async {
    await _pump(tester, RegisterScreen());
    expect(find.text('Crear cuenta'), findsWidgets);
    expect(find.text('Entrar'), findsOneWidget);
    expect(tester.widget<Scaffold>(find.byType(Scaffold)).backgroundColor,
        AppColors.canvas);
  });

  testWidgets('country picker is light and in Spanish', (tester) async {
    await _pump(tester, const CountrySelectionScreen());
    expect(find.text('Elige tu país'), findsOneWidget);
    expect(find.text('España'), findsOneWidget);
  });

}
