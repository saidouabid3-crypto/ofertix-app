import 'package:easy_localization/easy_localization.dart';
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
    this.localize = false,
  });

  final String title;
  final String message;
  final bool localize;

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
        title: Text(_text(title, 'route.notFoundTitle')),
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
                _text(message, 'route.notFoundMessage'),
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
                child: Text(_trOr('route.backHome', 'Back to home')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _text(String value, String fallbackKey) {
    if (localize) return _trOr(value, value);
    if (value == 'Page not found') {
      return _trOr('route.notFoundTitle', value);
    }
    if (value == 'That screen is not available. Head back to your deals.') {
      return _trOr('route.notFoundMessage', value);
    }
    if (value == 'Not available') return _trOr(fallbackKey, value);
    return value;
  }

  String _trOr(String key, String fallback) {
    final value = key.tr();
    return value == key ? fallback : value;
  }
}
