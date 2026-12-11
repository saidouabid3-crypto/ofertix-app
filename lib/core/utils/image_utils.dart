class ImageUtils {
  static final RegExp _httpScheme = RegExp(
    r'https?:\/\/',
    caseSensitive: false,
  );

  /// Split a gallery value that contains several photo URLs stuck together.
  ///
  /// Affiliate feeds sometimes store `https://a.jpghttps://b.jpg` as one
  /// string, and a length cap can cut the last URL off. A single URL is left
  /// intact, including Cloudinary commas. Trailing separators are removed.
  static List<String> separateGluedUrls(Iterable<String> values) {
    final out = <String>[];
    for (final value in values) {
      final text = value.trim();
      if (text.isEmpty) continue;
      final matches = _httpScheme.allMatches(text).toList();
      if (matches.length <= 1) {
        out.add(text);
        continue;
      }
      for (var i = 0; i < matches.length; i++) {
        final start = matches[i].start;
        final end = i + 1 < matches.length ? matches[i + 1].start : text.length;
        var piece = text.substring(start, end).trim();
        piece = piece.replaceFirst(RegExp(r'[\s,|;]+$'), '');
        // The last fragment of a glued string is often cut off mid-URL.
        if (piece.isNotEmpty && isValidImageUrl(piece)) out.add(piece);
      }
    }
    return out;
  }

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
