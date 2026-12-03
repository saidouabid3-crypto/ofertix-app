import 'package:onesignal_flutter/onesignal_flutter.dart';

import '../core/config/environment.dart';
import '../core/navigation/app_router.dart';
import '../core/navigation/app_routes.dart';
import '../core/notifications/push_product_route.dart';

/// Registers this phone with OneSignal using the Firebase user id.
///
/// Does nothing when ONESIGNAL_APP_ID is empty, so a build without the
/// owner's OneSignal app still runs.
class PushIdentityService {
  PushIdentityService._();
  static final PushIdentityService instance = PushIdentityService._();

  bool _started = false;

  Future<void> start() async {
    final appId = Environment.oneSignalAppId.trim();
    if (appId.isEmpty || _started) return;
    _started = true;
    OneSignal.initialize(appId);
    OneSignal.Notifications.addClickListener((event) {
      final extra = event.notification.additionalData;
      if (extra == null) return;
      final productId = productIdFromPushData(Map<String, dynamic>.from(extra));
      if (productId == null) return;
      AppRouter.navigatorKey.currentState?.pushNamed(
        AppRoutes.productById(productId),
      );
    });
  }

  Future<void> login(String? uid) async {
    await start();
    if (!_started) return;
    final id = uid?.trim() ?? '';
    if (id.isEmpty) {
      await OneSignal.logout();
      return;
    }
    await OneSignal.login(id);
  }
}
