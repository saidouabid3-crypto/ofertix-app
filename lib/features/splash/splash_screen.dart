import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../services/settings_service.dart';
import '../onboarding/onboarding_repository.dart';
import 'startup_route.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _openNext();
  }

  Future<void> _openNext() async {
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;

    final destination = await _destination().timeout(
      const Duration(seconds: 3),
      onTimeout: () => StartupDestination.onboarding,
    );
    if (!mounted) return;

    final route = switch (destination) {
      StartupDestination.onboarding => AppRoutes.onboarding,
      StartupDestination.country => AppRoutes.countrySelection,
      StartupDestination.home => AppRoutes.home,
    };
    Navigator.pushReplacementNamed(context, route);
  }

  Future<StartupDestination> _destination() async {
    try {
      final settings = SettingsService.instance;
      return resolveStartupDestination(
        onboardingCompleted: await OnboardingRepository().isCompleted(),
        firstLaunch: await settings.isFirstLaunch(),
        hasSavedCountry: await settings.hasSavedCountry(),
      );
    } catch (_) {
      return StartupDestination.onboarding;
    }
  }

  @override
  Widget build(BuildContext context) {
    final text = AppThemeColors.text(context);
    final muted = AppThemeColors.muted(context);

    return Scaffold(
      backgroundColor: AppThemeColors.background(context),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              'assets/images/logo.png',
              width: 120,
              height: 120,
              filterQuality: FilterQuality.high,
            ),
            const SizedBox(height: 20),
            Text(
              'Alvenook',
              style: TextStyle(
                color: text,
                fontSize: 28,
                fontFamily: 'Montserrat',
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'splash.tagline'.tr(),
              style: TextStyle(
                color: muted,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 28),
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ],
        ),
      ),
    );
  }
}
