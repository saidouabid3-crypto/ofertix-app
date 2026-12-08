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

  /// True when [url] points at a bitmap the image widget can decode.
  ///
  /// A store page such as `https://www.oppo.com/.../product/...` is not a
  /// photo. SVG logos are not bitmaps either. Those URLs used to sit in the
  /// image field and render as a broken grey tile.
  static bool isValidImageUrl(String url) {
    final trimmed = url.trim();
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) return false;
    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'http' && scheme != 'https') return false;
    final path = uri.path.toLowerCase();
    if (path.endsWith('.svg')) return false;
    const extensions = [
      '.jpg',
      '.jpeg',
      '.png',
      '.webp',
      '.gif',
      '.avif',
      '.bmp',
    ];
    if (extensions.any(path.contains)) return true;
    return path.contains('/images/');
  }
}
