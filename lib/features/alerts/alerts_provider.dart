import 'package:flutter/material.dart';

import '../../core/errors/error_handler.dart';
import '../../models/price_alert.dart';
import '../../services/auth_service.dart';
import '../../services/price_alerts_api.dart';

/// Price-drop alerts loaded from the API. Guests see an empty list.
class AlertsProvider extends ChangeNotifier {
  AlertsProvider({PriceAlertsApi? api, AuthService? auth})
    : _api = api ?? PriceAlertsApi(),
      _auth = auth ?? AuthService.instance;

  final PriceAlertsApi _api;
  final AuthService _auth;

  bool isLoading = false;
  bool isChecking = false;
  bool isDeleting = false;
  String? error;

  List<PriceAlert> alerts = [];

  bool get _isAuthenticated {
    final uid = _auth.currentUserId?.trim();
    return uid != null && uid.isNotEmpty;
  }

  Future<void> initialize() async {
    if (!_isAuthenticated) {
      isLoading = false;
      alerts = [];
      notifyListeners();
      return;
    }
    await refresh();
  }

  Future<bool> deleteAlert(String alertId) async {
    isDeleting = true;
    error = null;
    notifyListeners();
    try {
      await _api.delete(alertId);
      alerts = alerts.where((alert) => alert.id != alertId).toList();
      isDeleting = false;
      notifyListeners();
      return true;
    } catch (e) {
      error = ErrorHandler.message(e);
      isDeleting = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateTargetPrice({
    required String alertId,
    required double targetPrice,
  }) async {
    PriceAlert? current;
    for (final alert in alerts) {
      if (alert.id == alertId) current = alert;
    }
    if (current == null || current.productId.trim().isEmpty) return false;
    try {
      // Creating again for the same product updates the target price.
      final updated = await _api.create(
        PriceAlertDraft(
          productId: current.productId,
          productName: current.productName,
          targetPrice: targetPrice,
          currency: current.currency,
          country: current.countryCode,
        ),
      );
      _replace(updated);
      return true;
    } catch (e) {
      error = ErrorHandler.message(e);
      notifyListeners();
      return false;
    }
  }

  Future<void> checkAlerts() async {}

  Future<void> refresh() async {
    if (!_isAuthenticated) return;
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      alerts = await _api.list();
    } catch (e) {
      error = ErrorHandler.message(e);
    }
    isLoading = false;
    notifyListeners();
  }

  void _replace(PriceAlert updated) {
    alerts = [
      for (final alert in alerts)
        if (alert.id == updated.id) updated else alert,
    ];
    notifyListeners();
  }
}
