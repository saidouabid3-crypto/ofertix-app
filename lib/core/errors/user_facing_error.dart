import 'package:easy_localization/easy_localization.dart';

/// Turns raw API and Firestore failures into a sentence the user can act on.
String userFacingError(String raw) {
  final text = raw.toLowerCase();
  if (text.contains('503') ||
      text.contains('service_unavailable') ||
      text.contains('errors.servicebusy') ||
      text.contains('temporarily busy') ||
      text.contains('ofertix data service')) {
    return 'errors.serviceBusy'.tr();
  }
  if (text.contains('firestore_quota') ||
      text.contains('quota_exceeded') ||
      text.contains('resource_exhausted') ||
      text.contains('timeoutexception') ||
      text.contains('future not completed')) {
    return 'errors.catalogBusy'.tr();
  }
  if (raw.startsWith('home.') ||
      raw.startsWith('errors.') ||
      raw.startsWith('search.')) {
    return raw.tr();
  }
  return raw.replaceAll(RegExp('Ofertix', caseSensitive: false), 'Alvenook');
}
