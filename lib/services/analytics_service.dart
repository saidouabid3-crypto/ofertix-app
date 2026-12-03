import 'package:firebase_analytics/firebase_analytics.dart';

class AnalyticsService {
  static Future<void> track({
    required String event,
    Map<String, dynamic>? data,
  }) async {
    try {
      final parameters = <String, Object>{};
      data?.forEach((key, value) {
        if (value is num || value is String) {
          parameters[key] = value;
        } else if (value != null) {
          parameters[key] = value.toString();
        }
      });
      await FirebaseAnalytics.instance.logEvent(
        name: event.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '_').toLowerCase(),
        parameters: parameters.isEmpty ? null : parameters,
      );
    } catch (_) {}
  }
}
