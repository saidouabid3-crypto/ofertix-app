import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/core/errors/user_facing_error.dart';
import 'package:ofertix/widgets/load_error_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _english = {
  'errors.catalogBusy':
      'The catalog is busy right now. Pull to refresh or try again in a moment.',
};

class _MemoryLoader extends AssetLoader {
  const _MemoryLoader();

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) {
    return Future<Map<String, dynamic>?>.value(_english);
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('a Firestore quota failure becomes a retryable message', (
    tester,
  ) async {
    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('en')],
        path: 'assets/lang',
        assetLoader: const _MemoryLoader(),
        fallbackLocale: const Locale('en'),
        startLocale: const Locale('en'),
        child: Builder(
          builder: (context) {
            return MaterialApp(
              locale: context.locale,
              supportedLocales: context.supportedLocales,
              localizationsDelegates: context.localizationDelegates,
              home: Builder(
                builder: (context) {
                  return Text(userFacingError('FIRESTORE_QUOTA_EXCEEDED'));
                },
              ),
            );
          },
        ),
      ),
    );
    await tester.pump();
    expect(find.textContaining('catalog is busy'), findsOneWidget);
    expect(find.text('FIRESTORE_QUOTA_EXCEEDED'), findsNothing);

    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('en')],
        path: 'assets/lang',
        assetLoader: const _MemoryLoader(),
        fallbackLocale: const Locale('en'),
        startLocale: const Locale('en'),
        child: Builder(
          builder: (context) {
            return MaterialApp(
              locale: context.locale,
              supportedLocales: context.supportedLocales,
              localizationsDelegates: context.localizationDelegates,
              home: Builder(
                builder: (context) {
                  return Text(
                    userFacingError(
                      'TimeoutException after 0:00:12.000000: Future not completed',
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
    await tester.pump();
    expect(find.textContaining('catalog is busy'), findsOneWidget);
  });

  testWidgets('load error offers a retry', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LoadErrorView(
            message: 'Could not load deals',
            retryLabel: 'Try again',
            onRetry: () => taps++,
          ),
        ),
      ),
    );
    await tester.tap(find.text('Try again'));
    expect(taps, 1);
  });
}
