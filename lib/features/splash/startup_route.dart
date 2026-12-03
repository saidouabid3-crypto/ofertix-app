/// Where the splash screen should send the user after local flags are read.
enum StartupDestination { onboarding, country, home }

StartupDestination resolveStartupDestination({
  required bool onboardingCompleted,
  required bool firstLaunch,
  required bool hasSavedCountry,
}) {
  if (!onboardingCompleted) return StartupDestination.onboarding;
  if (firstLaunch && !hasSavedCountry) return StartupDestination.country;
  return StartupDestination.home;
}
