/// Plain-text decoding for catalog titles and descriptions.
///
/// Feeds such as DHgate store apostrophes as `&#039;` or `&quot;`. The app
/// shows that text in a normal [Text] widget, so the characters have to be
/// decoded here. This never renders HTML.
class HtmlText {
  HtmlText._();

  static const Map<String, String> _named = {
    'amp': '&',
    'quot': '"',
    'apos': "'",
    'lt': '<',
    'gt': '>',
    'nbsp': ' ',
    'euro': '€',
    'pound': '£',
    'yen': '¥',
    'copy': '©',
    'reg': '®',
    'trade': '™',
    'ndash': '–',
    'mdash': '—',
    'hellip': '…',
    'rsquo': '’',
    'lsquo': '‘',
    'rdquo': '”',
    'ldquo': '“',
    'bull': '•',
    'middot': '·',
    'times': '×',
    'divide': '÷',
    'deg': '°',
  };

  static final RegExp _decimal = RegExp(r'&#(\d{1,7});');
  static final RegExp _hex = RegExp(r'&#x([0-9a-fA-F]{1,6});');
  static final RegExp _namedPattern = RegExp(r'&([a-zA-Z][a-zA-Z0-9]+);');

  /// Decodes numeric and named entities, including a second pass for
  /// values that arrived double-encoded (`&amp;#039;`).
  static String decode(String input) {
    if (!input.contains('&')) return input;
    var value = input;
    for (var pass = 0; pass < 3; pass++) {
      final next = _once(value);
      if (next == value) break;
      value = next;
    }
    return value;
  }

  static final RegExp _quotedPiece = RegExp('["“]([^"”]+)["”]');

  /// Turns a catalog value that is only a list of quoted fragments into text.
  ///
  /// OPPO feature lines arrive as `"AI Livephoto", "AI Editor"`. A normal
  /// sentence that happens to contain a quotation is left unchanged.
  static String unwrapQuotedList(String input) {
    final trimmed = input.trim();
    if (trimmed.length < 5) return input;
    final matches = _quotedPiece.allMatches(trimmed).toList();
    if (matches.length < 2) return input;
    final parts = matches
        .map((match) => match.group(1)!.trim())
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.length < 2) return input;
    var rest = trimmed;
    for (final match in matches) {
      rest = rest.replaceFirst(match.group(0)!, '');
    }
    if (rest.replaceAll(RegExp(r'[\s,]+'), '').isNotEmpty) return input;
    return parts.join(', ');
  }

  static String _once(String value) {
    final numeric = value
        .replaceAllMapped(_hex, (match) {
          return _character(
            int.tryParse(match.group(1)!, radix: 16),
            match.group(0)!,
          );
        })
        .replaceAllMapped(_decimal, (match) {
          return _character(int.tryParse(match.group(1)!), match.group(0)!);
        });
    return numeric.replaceAllMapped(_namedPattern, (match) {
      final name = match.group(1)!.toLowerCase();
      return _named[name] ?? match.group(0)!;
    });
  }

  static String _character(int? code, String original) {
    if (code == null || code <= 0 || code > 0x10FFFF) return original;
    if (code >= 0xD800 && code <= 0xDFFF) return original;
    return String.fromCharCodes([code]);
  }
}
