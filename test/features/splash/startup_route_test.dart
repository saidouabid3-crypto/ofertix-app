import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/features/splash/startup_route.dart';

void main() {
  test('first launch without a country walks through setup', () {
    expect(
      resolveStartupDestination(
        onboardingCompleted: false,
        firstLaunch: true,
        hasSavedCountry: false,
      ),
      StartupDestination.onboarding,
    );
    expect(
      resolveStartupDestination(
        onboardingCompleted: true,
        firstLaunch: true,
        hasSavedCountry: false,
      ),
      StartupDestination.country,
    );
  });

  test('returning shoppers go straight home', () {
    expect(
      resolveStartupDestination(
        onboardingCompleted: true,
        firstLaunch: false,
        hasSavedCountry: true,
      ),
      StartupDestination.home,
    );
    expect(
      resolveStartupDestination(
        onboardingCompleted: true,
        firstLaunch: true,
        hasSavedCountry: true,
      ),
      StartupDestination.home,
    );
  });
}
