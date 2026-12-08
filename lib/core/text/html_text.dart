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

  static final RegExp _quotedPiece = RegExp('["“]([^"”]*)["”]');
  static final RegExp _truncatedQuote = RegExp('^[\\s,]*["“]([^"”]*)\$');
  static final RegExp _strayQuotes = RegExp('^["“”]+\$');

  /// Turns a catalog value that is only a list of quoted fragments into text.
  ///
  /// OPPO feature lines arrive as `"AI Livephoto", "AI Editor"`. A single
  /// quoted feature, a list cut off mid-quote, and a trailing extra quote
  /// (`8K""`) are still readable text. A normal sentence that happens to
  /// contain a quotation is left unchanged.
  static String unwrapQuotedList(String input) {
    final trimmed = input.trim();
    if (trimmed.length < 2) return input;
    if (!trimmed.startsWith('"') && !trimmed.startsWith('“')) return input;
    final matches = _quotedPiece.allMatches(trimmed).toList();
    if (matches.isEmpty) return input;

    final parts = <String>[];
    var cursor = 0;
    for (var i = 0; i < matches.length; i++) {
      final match = matches[i];
      if (!_quotedGap(trimmed.substring(cursor, match.start), first: i == 0)) {
        return input;
      }
      final piece = match.group(1)!.trim();
      if (piece.isNotEmpty) parts.add(piece);
      cursor = match.end;
    }

    final tail = trimmed.substring(cursor);
    final tailTrim = tail.trim();
    if (tailTrim.isNotEmpty && !_strayQuotes.hasMatch(tailTrim)) {
      final truncated = _truncatedQuote.firstMatch(tail);
      if (truncated == null) return input;
      final piece = truncated.group(1)!.trim();
      if (piece.isNotEmpty) parts.add(piece);
    }

    if (parts.isEmpty) return input;
    final singleComplete =
        matches.length == 1 && tailTrim.isEmpty && parts.length == 1;
    if (parts.length < 2 && !singleComplete) return input;
    return parts.join(', ');
  }

  static bool _quotedGap(String gap, {required bool first}) {
    final trimmed = gap.trim();
    if (first) return trimmed.isEmpty;
    return trimmed == ',';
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
