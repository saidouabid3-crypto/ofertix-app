import 'package:flutter/material.dart';

import '../../core/config/environment.dart';
import '../../core/theme/app_theme.dart';
import 'legal_copy.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final background = AppThemeColors.background(context);
    final text = AppThemeColors.text(context);
    final muted = AppThemeColors.muted(context);
    final email = Environment.supportEmail.trim();

    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        foregroundColor: text,
        title: const Text('About Alvenook'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(
            LegalCopy.about,
            style: TextStyle(color: text, height: 1.45, fontSize: 16),
          ),
          const SizedBox(height: 16),
          Text(
            email.isEmpty
                ? 'Support email is not configured yet.'
                : 'Support: $email',
            style: TextStyle(color: muted, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
