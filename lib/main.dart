import 'dart:async';
import 'dart:ui' as ui;

import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'package:provider/provider.dart';

import 'package:easy_localization/easy_localization.dart';

import 'firebase_options.dart';

import 'core/navigation/app_router.dart';
import 'services/auth_service.dart';
import 'services/notification_service.dart';
import 'services/push_identity_service.dart';
import 'core/navigation/app_routes.dart';

import 'core/localization/language_config.dart';
import 'core/network/locale_resolver.dart';
import 'core/startup/startup_guard.dart';
import 'core/theme/app_theme.dart';
import 'widgets/release_error_fallback.dart';

import 'providers/theme_provider.dart';
import 'providers/locale_provider.dart';
import 'providers/country_provider.dart';
import 'providers/currency_provider.dart';
import 'providers/favorites_provider.dart';
import 'providers/watchlist_provider.dart';
import 'providers/notification_provider.dart';
import 'providers/rewards_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Local only. A failure here must not keep the window on the native splash.
  await runStartupStep(dotenv.load(fileName: '.env.example', isOptional: true));
  await runStartupStep(EasyLocalization.ensureInitialized());

  final firebaseReady =
      await runStartupStep<bool>(() async {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
        return true;
      }()) ??
      false;

  if (!kDebugMode) {
    ErrorWidget.builder = (FlutterErrorDetails details) {
      final message = details.exceptionAsString();
      debugPrint('Alvenook FlutterError: $message');
      return ReleaseErrorFallback(message: message);
    };
  }

  if (firebaseReady && !kIsWeb) {
    unawaited(
      runStartupStep(
        FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
          kReleaseMode,
        ),
      ),
    );
    final crashlytics = FirebaseCrashlytics.instance.recordFlutterFatalError;
    FlutterError.onError = (FlutterErrorDetails details) {
      debugPrint('Alvenook FlutterError: ${details.exceptionAsString()}');
      crashlytics(details);
    };
    ui.PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: false);
      return false;
    };
  }

  if (firebaseReady) {
    // Restore the existing API session, but do not hold the native splash
    // while slow Play services, push or Crashlytics start.
    await runStartupStep(
      AuthService.instance.syncCachedToken(),
      timeout: const Duration(seconds: 2),
    );
  }

  runApp(
    EasyLocalization(
      supportedLocales: const [
        Locale('es'),
        Locale('en'),
        Locale('fr'),
        Locale('ar'),
      ],

      path: 'assets/lang',

      fallbackLocale: const Locale('es'),

      child: const OfertixApp(),
    ),
  );

  // Notification permission needs a resumed activity. Waiting for it before
  // runApp deadlocks the first frame, so the phone stays on the launch window.
  if (firebaseReady) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(runStartupStep(NotificationService.instance.initialize()));
      unawaited(
        runStartupStep(
          PushIdentityService.instance.login(
            AuthService.instance.currentUserId,
          ),
        ),
      );
    });
  }
}

class OfertixApp extends StatelessWidget {
  const OfertixApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()..loadTheme()),

        ChangeNotifierProvider(create: (_) => LocaleProvider()),

        ChangeNotifierProvider(create: (_) => CountryProvider()),

        ChangeNotifierProvider(create: (_) => CurrencyProvider()),

        ChangeNotifierProvider(create: (_) => FavoritesProvider()),

        ChangeNotifierProvider(create: (_) => WatchlistProvider()),

        ChangeNotifierProvider(create: (_) => NotificationProvider()),

        ChangeNotifierProvider(create: (_) => RewardsProvider()),
      ],

      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, child) {
          return MaterialApp(
            title: 'Alvenook',

            debugShowCheckedModeBanner: false,

            navigatorKey: AppRouter.navigatorKey,

            locale: context.locale,

            supportedLocales: context.supportedLocales,

            localizationsDelegates: context.localizationDelegates,

            builder: (context, child) {
              LocaleResolver.instance.update(
                languageCode: context.locale.languageCode,
              );
              final rtl = LanguageConfig.isRtl(context.locale.languageCode);
              final width = MediaQuery.sizeOf(context).width;
              return Directionality(
                textDirection: rtl
                    ? ui.TextDirection.rtl
                    : ui.TextDirection.ltr,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: width >= 900 ? 1120 : width,
                    ),
                    child: child ?? const SizedBox.shrink(),
                  ),
                ),
              );
            },

            theme: themeProvider.isDark
                ? AppTheme.darkTheme
                : AppTheme.lightTheme,

            initialRoute: AppRoutes.splash,

            onGenerateRoute: AppRouter.onGenerateRoute,
          );
        },
      ),
    );
  }
}
