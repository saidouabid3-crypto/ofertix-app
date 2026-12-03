import 'package:flutter/material.dart';

import '../../core/errors/error_handler.dart';
import 'rewards_repository.dart';

class RewardsProvider extends ChangeNotifier {
  RewardsProvider({
    RewardsFeatureRepository? repository,
    bool autoload = true,
  }) : _repository = repository ?? RewardsFeatureRepository() {
    if (autoload) _loadCoins();
  }

  final RewardsFeatureRepository _repository;

  int coins = 0;
  bool isLoading = false;
  String? errorMessage;
  bool _loaded = false;

  Future<void> _loadCoins() async {
    if (_loaded) return;
    isLoading = true;
    errorMessage = null;
    notifyListeners();
    try {
      coins = await _repository.getCoins().timeout(const Duration(seconds: 8));
      _loaded = true;
    } catch (error) {
      errorMessage = ErrorHandler.message(error);
    }
    isLoading = false;
    notifyListeners();
  }

  Future<void> refresh() async {
    _loaded = false;
    await _loadCoins();
  }
}
