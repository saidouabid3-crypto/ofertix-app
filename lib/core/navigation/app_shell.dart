import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/config/api_config.dart';
import '../../widgets/bottom_nav.dart';

import '../../features/home/home_screen.dart';

import '../../features/ai_assistant/ai_assistant_screen.dart';

import '../../features/scan/scan_screen.dart';

import '../../features/marketplace/marketplace_home_screen.dart';

import '../../features/smart_reels/smart_reels_screen.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int currentIndex = 0;
  final List<Widget?> _pages = List<Widget?>.filled(5, null);
  final GlobalKey _reelsKey = GlobalKey();

  void _ensurePage(int index) {
    if (index == 2) {
      _pages[2] = SmartReelsScreen(
        key: _reelsKey,
        baseUrl: ApiConfig.baseUrl,
        isVisible: currentIndex == 2,
      );
      return;
    }
    if (_pages[index] != null) return;
    _pages[index] = switch (index) {
      0 => HomeScreen(),
      1 => const ScanScreen(),
      3 => const MarketplaceHomeScreen(),
      _ => AIAssistantScreen(),
    };
  }

  @override
  Widget build(BuildContext context) {
    _ensurePage(currentIndex);
    if (_pages[2] != null) _ensurePage(2);
    final pages = [
      for (var i = 0; i < 5; i++) _pages[i] ?? const SizedBox.shrink(),
    ];

    return Scaffold(
      extendBody: true,
      body: IndexedStack(index: currentIndex, children: pages),

      bottomNavigationBar: BottomNav(
        currentIndex: currentIndex,

        onTap: (index) {
          if (kDebugMode && index == 3) {
            debugPrint(
              '[Marketplace16B-A] bottom_nav_sell_opened target=MarketplaceHomeScreen',
            );
          }
          setState(() {
            currentIndex = index;
          });
        },
      ),
    );
  }
}
