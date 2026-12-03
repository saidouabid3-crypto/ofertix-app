/// Defensive parsers for API payloads.
///
/// Backend envelopes and third-party feeds sometimes return a list, a string,
/// or null where a map was expected. These helpers never throw on shape.
class JsonReaders {
  JsonReaders._();

  static Map<String, dynamic>? asMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((key, item) => MapEntry(key.toString(), item));
    }
    return null;
  }

  static List<dynamic> asList(dynamic value) {
    if (value is List) return value;
    final map = asMap(value);
    final items = map?['items'] ?? map?['products'] ?? map?['data'];
    if (items is List) return items;
    return const [];
  }

  static List<Map<String, dynamic>> asMapList(dynamic value) {
    final maps = <Map<String, dynamic>>[];
    for (final item in asList(value)) {
      final map = asMap(item);
      if (map != null) maps.add(map);
    }
    return maps;
  }
}
