class LinkValidator {
  static bool isSafeUrl(String url) => isSafeHttpUrl(url);

  /// True only for http(s) URLs with a host and no embedded credentials.
  /// Blocks javascript:, data:, file:, and user:pass@host phishing links.
  static bool isSafeHttpUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty || trimmed.length > 2048) return false;
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) return false;
    if (uri.userInfo.isNotEmpty) return false;
    final scheme = uri.scheme.toLowerCase();
    return scheme == 'https' || scheme == 'http';
  }

  static bool isAffiliateUrl(String url) {
    final lower = url.toLowerCase();
    return lower.contains('tag=') ||
        lower.contains('affiliate') ||
        lower.contains('aff') ||
        lower.contains('tracking');
  }
}
