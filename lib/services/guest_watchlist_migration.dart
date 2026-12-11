import 'dart:convert';

/// Removes a guest row only when the server accepted that specific row.
/// Failed rows remain available for the next attempt.
Future<void> migrateGuestWatchlist({
  required Future<List<Map<String, dynamic>>> Function() readLocal,
  required Future<bool> Function(List<Map<String, dynamic>>) writeLocal,
  required bool Function() sessionIsCurrent,
  required Future<void> Function(String) save,
}) async {
  final confirmed = <String>{};
  for (final row in await readLocal()) {
    if (!sessionIsCurrent()) break;
    final id = row['id']?.toString().trim() ?? '';
    if (id.isEmpty) continue;
    try {
      await save(id);
      confirmed.add(jsonEncode(row));
    } catch (_) {
      // A stale catalog item or a network failure must not discard the row.
    }
  }
  if (confirmed.isEmpty) return;
  final latest = await readLocal();
  final remaining = latest
      .where((row) => !confirmed.contains(jsonEncode(row)))
      .toList();
  if (latest.length != remaining.length) await writeLocal(remaining);
}
