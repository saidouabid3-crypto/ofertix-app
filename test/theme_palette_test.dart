import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/core/config/environment.dart';
import 'package:ofertix/core/theme/app_theme.dart';

void main() {
  test('light and dark themes use the teal identity', () {
    final light = AppTheme.lightTheme;
    final dark = AppTheme.darkTheme;

    expect(light.colorScheme.primary, const Color(0xFF00675C));
    expect(light.colorScheme.onPrimary, const Color(0xFFFFFFFF));
    expect(light.colorScheme.secondary, const Color(0xFF004E46));
    expect(light.scaffoldBackgroundColor, const Color(0xFFE6F4F2));
    expect(AppColors.brandPressed, const Color(0xFF004E46));
    expect(AppColors.brandSoft, const Color(0xFFE6F4F2));
    expect(AppColors.orange, AppColors.brand);
    expect(light.colorScheme.primary, isNot(const Color(0xFF6B2FD0)));
    expect(light.colorScheme.tertiary, isNot(const Color(0xFFFF6A3D)));
    expect(dark.scaffoldBackgroundColor, const Color(0xFF071412));
    expect(dark.scaffoldBackgroundColor, isNot(const Color(0xFF12122A)));
    expect(dark.colorScheme.onPrimary, const Color(0xFFFFFFFF));
  });

  testWidgets('a primary button is teal with white text', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: ElevatedButton(onPressed: () {}, child: const Text('Open')),
        ),
      ),
    );

    final style = Theme.of(
      tester.element(find.byType(ElevatedButton)),
    ).elevatedButtonTheme.style;
    expect(
      style?.backgroundColor?.resolve(const <WidgetState>{}),
      const Color(0xFF00675C),
    );
    expect(
      style?.foregroundColor?.resolve(const <WidgetState>{}),
      const Color(0xFFFFFFFF),
    );
    expect(find.text('Open'), findsOneWidget);
  });

  test('legal links point at alvenook.com in the active language', () {
    expect(
      Environment.privacyFor(languageCode: 'es'),
      'https://alvenook.com/privacidad/',
    );
    expect(
      Environment.privacyFor(languageCode: 'en'),
      'https://alvenook.com/en/privacy/',
    );
    expect(
      Environment.privacyFor(languageCode: 'fr'),
      'https://alvenook.com/fr/confidentialite/',
    );
    expect(
      Environment.privacyFor(languageCode: 'ar'),
      'https://alvenook.com/ar/privacy/',
    );
    expect(
      Environment.deleteAccountFor(languageCode: 'en'),
      'https://alvenook.com/en/delete-account/',
    );
    expect(
      Environment.deleteAccountFor(languageCode: 'fr'),
      'https://alvenook.com/fr/supprimer-compte/',
    );
    expect(
      Environment.termsFor(languageCode: 'ar'),
      'https://alvenook.com/ar/terms/',
    );
    expect(Environment.defaultPrivacyPolicyUrl, contains('alvenook.com'));
    expect(Environment.defaultDeleteAccountUrl, contains('eliminar-cuenta'));
  });
}
