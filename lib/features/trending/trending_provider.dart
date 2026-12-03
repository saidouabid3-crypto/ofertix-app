import 'dart:async';
import 'package:flutter/material.dart';

import '../../core/errors/error_handler.dart';
import '../../models/product.dart';
import 'trending_repository.dart';

class TrendingProvider extends ChangeNotifier {
  TrendingProvider({
    TrendingRepository? repository,
    Stream<List<Product>> Function(String countryCode)? load,
  }) : _repository = repository,
       _load = load;

  final TrendingRepository? _repository;
  final Stream<List<Product>> Function(String countryCode)? _load;

  List<Product> products = [];
  bool isLoading = true;
  String? errorMessage;

  StreamSubscription? _sub;

  Future<void> initialize({String countryCode = 'es'}) async {
    await _sub?.cancel();
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    final stream =
        _load?.call(countryCode) ??
        (_repository ?? TrendingRepository()).getTrending(
          countryCode: countryCode,
        );
    _sub = stream.listen(
      (data) {
        products = data;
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
