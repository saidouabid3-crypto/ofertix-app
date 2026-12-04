import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'app_routes.dart';
import '../../widgets/alvenook_app_bar.dart';

/// Shown for unknown routes and links that are missing their id.
class RouteFallbackScreen extends StatelessWidget {
  const RouteFallbackScreen({
    super.key,
    this.title = 'Page not found',
    this.message = 'That screen is not available. Head back to your deals.',
  });

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final background = AppThemeColors.background(context);
    final text = AppThemeColors.text(context);
    final muted = AppThemeColors.muted(context);

    return Scaffold(
      backgroundColor: background,
      appBar: AlvenookAppBar(
        backgroundColor: background,
        foregroundColor: text,
        title: Text(title),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.map_outlined, color: muted, size: 48),
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(color: text, fontSize: 16, height: 1.4),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  Navigator.pushNamedAndRemoveUntil(
                    context,
                    AppRoutes.home,
                    (_) => false,
                  );
                },
                child: const Text('Back to home'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
