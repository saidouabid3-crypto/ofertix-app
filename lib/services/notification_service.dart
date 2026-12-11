import 'dart:convert';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../core/navigation/app_router.dart';
import '../core/navigation/app_routes.dart';
import '../core/notifications/push_product_route.dart';
import 'fcm_token_service.dart';
import 'firebase_service.dart';
import 'settings_service.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FirebaseMessaging _messaging = FirebaseService.instance.messaging;

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'ofertix_channel',
    'Alvenook Notifications',
    description: 'Smart shopping alerts and AI deal notifications',
    importance: Importance.high,
  );

  Future<void> initialize() async {
    try {
      await _messaging
          .requestPermission(alert: true, badge: true, sound: true)
          .timeout(const Duration(seconds: 12));
    } catch (_) {
      // Permission UI can be dismissed or Play services can stall.
    }

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const settings = InitializationSettings(android: androidSettings);

    await _local.initialize(
      settings,
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload ?? '';
        if (payload.startsWith('product:')) {
          _openProduct(payload.substring('product:'.length));
          return;
        }
        try {
          final data = jsonDecode(payload);
          if (data is! Map<String, dynamic> ||
              !pushBelongsToAccount(
                data,
                FirebaseService.instance.currentUserId,
              )) {
            return;
          }
          final productId = productIdFromPushData(data);
          if (productId != null) _openProduct(productId);
        } catch (_) {
          // Ignore old or malformed notification payloads.
        }
      },
    );

    await _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);

    FirebaseMessaging.onMessage.listen((message) {
      final data = Map<String, dynamic>.from(message.data);
      if (!pushBelongsToAccount(data, FirebaseService.instance.currentUserId)) {
        return;
      }
      final productId = productIdFromPushData(data);
      showLocalNotification(
        title: message.notification?.title ?? 'Alvenook',
        body: message.notification?.body ?? 'New smart deal available',
        payload: productId == null ? null : jsonEncode(data),
      );
    });

    // Route user to the messages screen when tapping a message notification
    // from the background or terminated state.
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageTap);
    try {
      final initial = await _messaging.getInitialMessage().timeout(
        const Duration(seconds: 5),
      );
      if (initial != null) _handleMessageTap(initial);
    } catch (_) {}

    // Start token-refresh listener once and register token for any user
    // who is already logged in when the app starts.
    FcmTokenService.instance.startRefreshListener();
    final uid = FirebaseService.instance.currentUserId;
    if (uid != null && uid.isNotEmpty) {
      // Fire-and-forget — do not block notification setup.
      FcmTokenService.instance.registerForUser(uid);
    }
  }

  void _handleMessageTap(RemoteMessage message) {
    final data = Map<String, dynamic>.from(message.data);
    if (!pushBelongsToAccount(data, FirebaseService.instance.currentUserId)) {
      return;
    }
    final productId = productIdFromPushData(data);
    if (productId != null) {
      _openProduct(productId);
      return;
    }
    final type = message.data['type']?.toString() ?? '';
    if (type == 'message' ||
        type == 'marketplace_message' ||
        type == 'reel_message' ||
        type == 'direct_message') {
      // Backend sends the canonical conversation_id in FCM data.
      // Pass it as route arguments so the inbox can auto-open that thread.
      final conversationId = message.data['conversationId']?.toString() ?? '';
      AppRouter.navigatorKey.currentState?.pushNamed(
        AppRoutes.marketplaceMessages,
        arguments: conversationId.isNotEmpty ? conversationId : null,
      );
    }
  }

  Future<String?> getToken() async {
    try {
      return await _messaging.getToken();
    } catch (_) {
      return null;
    }
  }

  void _openProduct(String productId) {
    final id = productId.trim();
    if (id.isEmpty) return;
    AppRouter.navigatorKey.currentState?.pushNamed(AppRoutes.productById(id));
  }

  Future<void> showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    final allowed = await SettingsService.instance.notificationsEnabled();
    if (!allowed) return;
    const androidDetails = AndroidNotificationDetails(
      'ofertix_channel',
      'Alvenook Notifications',
      channelDescription: 'Smart shopping alerts and AI deal notifications',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );

    const details = NotificationDetails(android: androidDetails);

    await _local.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
      payload: payload,
    );
  }

  Future<void> notifyHotDeal({
    required String productName,
    required String price,
  }) async {
    await showLocalNotification(
      title: '🔥 Hot Deal',
      body: '$productName now for $price',
    );
  }

  Future<void> notifyPriceDrop({
    required String productName,
    required String oldPrice,
    required String newPrice,
  }) async {
    await showLocalNotification(
      title: '📉 Price Drop',
      body: '$productName dropped from $oldPrice to $newPrice',
    );
  }

  Future<void> notifyAiRecommendation({required String productName}) async {
    await showLocalNotification(
      title: '🧠 AI Recommendation',
      body: 'AI found a smart deal: $productName',
    );
  }

  Future<void> notifyCashback({
    required String productName,
    required String cashback,
  }) async {
    await showLocalNotification(
      title: '💸 Cashback',
      body: '$cashback cashback available on $productName',
    );
  }
}
