import 'dart:async';
import 'package:flutter/material.dart';

import '../../core/errors/error_handler.dart';
import '../../models/product.dart';
import 'deals_repository.dart';

class DealsProvider extends ChangeNotifier {
  DealsProvider({DealsRepository? repository})
    : _repository = repository ?? DealsRepository();

  final DealsRepository _repository;

  List<Product> deals = [];
  bool isLoading = true;
  String? errorMessage;

  StreamSubscription? _sub;

  Future<void> initialize({String countryCode = 'es'}) async {
    await _sub?.cancel();
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    _sub = _repository
        .getDeals(countryCode: countryCode)
        .listen(
          (data) {
            deals = data;
            isLoading = false;
            errorMessage = null;
            notifyListeners();
          },
          onError: (Object error) {
            isLoading = false;
            errorMessage = ErrorHandler.message(error);
            notifyListeners();
          },
        );
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
