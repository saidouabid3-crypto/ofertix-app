class ImageUtils {
  /// DHgate and some affiliate feeds still publish `http://` image URLs.
  /// Phones block those. Load the https form instead.
  static String secureImageUrl(String url) {
    final trimmed = url.trim();
    if (trimmed.toLowerCase().startsWith('http://')) {
      return 'https://${trimmed.substring(7)}';
    }
    return trimmed;
  }

  static bool isValidImageUrl(String url) {
    final lower = url.toLowerCase();
    return lower.startsWith('http') &&
        (lower.contains('.jpg') ||
            lower.contains('.jpeg') ||
            lower.contains('.png') ||
            lower.contains('.webp') ||
            lower.contains('images'));
  }

  /// A URL the phone image decoder can show.
  ///
  /// Catalog feeds sometimes store a product page, or an SVG logo, in the
  /// image field. Flutter cannot decode those. Treating them as a photo
  /// leaves a grey spinner and then a broken-image icon.
  static bool canDecode(String url) {
    final secured = secureImageUrl(url.trim());
    final uri = Uri.tryParse(secured);
    if (uri == null || uri.host.isEmpty) return false;
    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'http' && scheme != 'https') return false;
    final path = uri.path.toLowerCase();
    if (path.endsWith('.svg')) return false;
    return RegExp(r'\.(jpe?g|png|webp|gif|bmp)$').hasMatch(path);
  }

  /// HTTPS image URL, or empty when the value is not a decodable photo.
  static String displayUrl(String url) {
    final secured = secureImageUrl(url.trim());
    return canDecode(secured) ? secured : '';
  }
}
