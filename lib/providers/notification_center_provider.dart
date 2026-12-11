import 'dart:async';

import 'package:flutter/material.dart';

import '../models/app_notification_model.dart';
import '../services/app_notification_service.dart';
import '../services/auth_service.dart';

enum NotificationCenterState { loading, loaded, empty, error, loginRequired }

class NotificationCenterProvider extends ChangeNotifier {
  final AppNotificationService _service = AppNotificationService.instance;

  NotificationCenterState state = NotificationCenterState.loading;
  List<AppNotificationModel> notifications = [];
  String? errorMessage;
  StreamSubscription<List<AppNotificationModel>>? _sub;
  bool _disposed = false;

  int get unreadCount => notifications.where((n) => !n.read).length;
  bool get isLoggedIn => AuthService.instance.isLoggedIn;

  void initialize() {
    if (!isLoggedIn) {
      state = NotificationCenterState.loginRequired;
      notifyListeners();
      return;
    }
    _subscribe();
  }

  void _subscribe() {
    state = NotificationCenterState.loading;
    errorMessage = null;
    notifyListeners();

    _sub?.cancel();
    _sub = _service.watchNotifications().listen(
      (list) {
        if (_disposed) return;
        notifications = list;
        state = list.isEmpty
            ? NotificationCenterState.empty
            : NotificationCenterState.loaded;
        errorMessage = null;
        notifyListeners();
      },
      onError: (e) {
        if (_disposed) return;
        final msg = e.toString().toLowerCase();
        final isPermissionDenied =
            msg.contains('permission-denied') ||
            msg.contains('permission_denied') ||
            msg.contains('insufficient permissions');
        if (isPermissionDenied) {
          state = NotificationCenterState.loginRequired;
          errorMessage = null;
        } else {
          state = NotificationCenterState.error;
          errorMessage = null; // never expose raw Firebase exceptions to UI
        }
        notifyListeners();
      },
    );
  }

  Future<void> markAsRead(String id) async {
    if (!await _service.markAsRead(id) || _disposed) return;
    final idx = notifications.indexWhere((n) => n.id == id);
    if (idx != -1) {
      notifications[idx] = notifications[idx].copyWith(read: true);
      notifyListeners();
    }
  }

  Future<bool> markAllAsRead() async {
    if (!await _service.markAllAsRead() || _disposed) return false;
    notifications = notifications.map((n) => n.copyWith(read: true)).toList();
    notifyListeners();
    return true;
  }

  Future<bool> deleteNotification(String id) async {
    if (!await _service.deleteNotification(id) || _disposed) return false;
    notifications = notifications.where((n) => n.id != id).toList();
    if (notifications.isEmpty && state == NotificationCenterState.loaded) {
      state = NotificationCenterState.empty;
    }
    notifyListeners();
    return true;
  }

  void retry() => initialize();

  @override
  void dispose() {
    _disposed = true;
    _sub?.cancel();
    super.dispose();
  }
}
