import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../services/settings_service.dart';
import '../../widgets/alvenook_brand.dart';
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
    final canvas = AppThemeColors.background(context);

    return Scaffold(
      backgroundColor: canvas,
      body: Stack(
        children: [
          Column(
            children: [
              Expanded(
                flex: 4,
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: AppColors.primaryGradient,
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
              Expanded(flex: 5, child: ColoredBox(color: canvas)),
            ],
          ),
          SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppThemeColors.surface(context),
                    borderRadius: BorderRadius.circular(28),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.brand.withValues(alpha: 0.18),
                        blurRadius: 28,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(28, 28, 28, 24),
                    child: AlvenookLockup(
                      markSize: 112,
                      wordSize: 32,
                      caption: 'splash.tagline'.tr(),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 48,
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
