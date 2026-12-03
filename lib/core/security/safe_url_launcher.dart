import 'package:url_launcher/url_launcher.dart';
import 'link_validator.dart';

class SafeUrlLauncher {
  static Future<bool> open(String url) async {
    final trimmed = url.trim();
    if (!LinkValidator.isSafeHttpUrl(trimmed)) return false;

    final uri = Uri.parse(trimmed);
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
