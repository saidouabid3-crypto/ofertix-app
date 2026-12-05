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
}
