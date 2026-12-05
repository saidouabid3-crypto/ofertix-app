import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/security/link_validator.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/alvenook_app_bar.dart';

/// Opens the hosted policy and keeps a short copy on this screen.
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
        SnackBar(content: Text('legal.openFailed'.tr())),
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
        title: Text(_localizedTitle(title)),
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
                label: Text('legal.openFull'.tr(namedArgs: {'title': _localizedTitle(title)})),
              ),
            ),
          Text(
            'legal.hostedNote'.tr(),
            style: TextStyle(color: muted, height: 1.4),
          ),
          if (hosted) ...[
            const SizedBox(height: 8),
            SelectableText(url.trim(), style: TextStyle(color: text, height: 1.4)),
          ],
          const SizedBox(height: 16),
          Text(draft, style: TextStyle(color: text, height: 1.45, fontSize: 15)),
        ],
      ),
    );
  }

  String _localizedTitle(String value) {
    switch (value) {
      case 'Privacy Policy':
        return 'settings.privacy'.tr();
      case 'Terms of Use':
        return 'settings.terms'.tr();
      default:
        return value;
    }
  }
}
