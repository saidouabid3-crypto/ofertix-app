import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/security/link_validator.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/alvenook_app_bar.dart';

/// Shows the hosted policy when a URL is configured, and the bundled draft otherwise.
class LegalScreen extends StatelessWidget {
  const LegalScreen({
    super.key,
    required this.title,
    required this.url,
    required this.draft,
  });

  final String title;
  final String url;
  final String draft;

  Future<void> _open(BuildContext context) async {
    final link = url.trim();
    if (!LinkValidator.isSafeHttpUrl(link)) return;
    final opened = await launchUrl(
      Uri.parse(link),
      mode: LaunchMode.externalApplication,
    );
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open the link.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final background = AppThemeColors.background(context);
    final text = AppThemeColors.text(context);
    final muted = AppThemeColors.muted(context);
    final hosted = LinkValidator.isSafeHttpUrl(url.trim());

    return Scaffold(
      backgroundColor: background,
      appBar: AlvenookAppBar(
        backgroundColor: background,
        foregroundColor: text,
        title: Text(title),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          if (hosted)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: FilledButton.icon(
                onPressed: () => _open(context),
                icon: const Icon(Icons.open_in_new_rounded),
                label: Text('Open the full $title'),
              ),
            ),
          Text(
            hosted
                ? 'A short copy is below. The full page is the link above.'
                : 'The owner has not published a public URL yet. This is the draft that ships with the app.',
            style: TextStyle(color: muted, height: 1.4),
          ),
          const SizedBox(height: 16),
          Text(draft, style: TextStyle(color: text, height: 1.45, fontSize: 15)),
        ],
      ),
    );
  }
}
