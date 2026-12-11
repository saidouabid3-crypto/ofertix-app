import 'dart:convert';

/// Reads a product id out of a push payload.
///
/// The price-drop job sends `productId` in the OneSignal `data` object
/// and in the Firebase message data.
///
/// OneSignal puts custom data in `additionalData`, or, when the same
/// notification arrives through Firebase, in a `custom` object whose `a`
/// map holds the fields. Either shape should open the product.
String? productIdFromPushData(Map<String, dynamic> data) {
  final direct = _id(data);
  if (direct != null) return direct;

  final additional = data['additionalData'] ?? data['additional_data'];
  if (additional is Map) {
    final nested = _id(Map<String, dynamic>.from(additional));
    if (nested != null) return nested;
  }

  final custom = _asMap(data['custom']);
  if (custom == null) return null;
  final inner = custom['a'];
  if (inner is Map) {
    final nested = _id(Map<String, dynamic>.from(inner));
    if (nested != null) return nested;
  }
  return _id(custom);
}

String? _id(Map<String, dynamic> data) {
  for (final key in ['productId', 'product_id', 'productID']) {
    final value = data[key]?.toString().trim() ?? '';
    if (value.isNotEmpty && value.toLowerCase() != 'null') return value;
  }
  return null;
}

Map<String, dynamic>? _asMap(dynamic value) {
  if (value is Map) {
    return value.map((key, item) => MapEntry(key.toString(), item));
  }
  if (value is String && value.trim().isNotEmpty) {
    try {
      final decoded = jsonDecode(value);
      if (decoded is Map) {
        return decoded.map((key, item) => MapEntry(key.toString(), item));
      }
    } catch (_) {
      return null;
    }
  }
  return null;
}

/// Account-scoped pushes must still target the signed-in user when displayed
/// or opened. Older deliveries without an owner remain backward compatible.
bool pushBelongsToAccount(Map<String, dynamic> data, String? activeUid) {
  final additional = _asMap(data['additionalData'] ?? data['additional_data']);
  final custom = _asMap(data['custom']);
  final nested = _asMap(custom?['a']);
  final recipients = [
    data['recipientUid'],
    additional?['recipientUid'],
    custom?['recipientUid'],
    nested?['recipientUid'],
  ].where((value) => value != null);
  return recipients.every(
    (value) => value is String && value.isNotEmpty && value == activeUid,
  );
}
