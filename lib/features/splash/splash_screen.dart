import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/navigation/app_routes.dart';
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

    final settings = SettingsService.instance;
    final destination = resolveStartupDestination(
      onboardingCompleted: await OnboardingRepository().isCompleted(),
      firstLaunch: await settings.isFirstLaunch(),
      hasSavedCountry: await settings.hasSavedCountry(),
    );
    if (!mounted) return;

    final route = switch (destination) {
      StartupDestination.onboarding => AppRoutes.onboarding,
      StartupDestination.country => AppRoutes.countrySelection,
      StartupDestination.home => AppRoutes.home,
    };
    Navigator.pushReplacementNamed(context, route);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: AppColors.orange,
                borderRadius: BorderRadius.circular(32),
              ),
              child: const Icon(
                Icons.local_offer_rounded,
                color: Colors.white,
                size: 62,
              ),
            ),
            const SizedBox(height: 32),
            const Text(
              'Ofertix',
              style: TextStyle(
                color: Colors.white,
                fontSize: 42,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'AI Shopping Revolution',
              style: TextStyle(color: AppColors.gray, fontSize: 18),
            ),
            const SizedBox(height: 45),
            const CircularProgressIndicator(color: AppColors.orange),
          ],
        ),
      ),
    );
  }
}
