import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ofertix/features/rewards/rewards_provider.dart';
import 'package:ofertix/features/rewards/rewards_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _copy = {
  'rewards.title': 'Rewards',
  'rewards.coins': 'Alvenook coins',
  'rewards.level': 'Level {level}',
  'rewards.missionsTitle': 'Missions',
  'rewards.missionsHint': 'These missions are not tracked yet.',
  'rewards.comingSoon': 'Not active',
  'rewards.missionSearch': 'Search 5 products',
  'rewards.missionOpenDeal': 'Open a deal',
  'rewards.missionInvite': 'Invite a friend',
  'rewards.missionDailyLogin': 'Daily login',
  'home.retry': 'Try again',
  'errors.catalogBusy': 'The catalog is busy right now.',
};

class _MemoryLoader extends AssetLoader {
  const _MemoryLoader();

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) {
    return Future<Map<String, dynamic>?>.value(_copy);
  }
}

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('rewards shows the saved balance and no invented booster', (
    tester,
  ) async {
    final provider = RewardsProvider(autoload: false)..coins = 42;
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
              home: RewardsScreen(provider: provider),
            );
          },
        ),
      ),
    );
    await tester.pump();

    expect(find.text('42'), findsOneWidget);
    expect(find.text('Not active'), findsWidgets);
    expect(find.textContaining('AI'), findsNothing);
    expect(find.textContaining('booster'), findsNothing);
  });
}
