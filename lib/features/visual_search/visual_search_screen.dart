import 'package:flutter/material.dart';

import '../../core/navigation/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../search/search_screen.dart';

class VisualSearchScreen extends StatelessWidget {
  const VisualSearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final background = AppThemeColors.background(context);
    final text = AppThemeColors.text(context);
    final muted = AppThemeColors.muted(context);
    final surface = AppThemeColors.surface(context);

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        foregroundColor: text,
        title: const Text('Visual Search'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Container(
              height: 220,
              width: double.infinity,
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: AppColors.orange),
              ),
              child: const Icon(
                Icons.image_search,
                size: 90,
                color: AppColors.orange,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Photo matching is not connected yet. Scan a barcode or search by name to find the same kind of deal.',
              textAlign: TextAlign.center,
              style: TextStyle(color: muted, height: 1.45, fontSize: 16),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.orange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                onPressed: () => Navigator.pushNamed(context, AppRoutes.scan),
                icon: const Icon(Icons.qr_code_scanner_rounded),
                label: const Text('Scan a barcode'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => SearchScreen()),
                  );
                },
                icon: const Icon(Icons.search),
                label: const Text('Search by name'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
