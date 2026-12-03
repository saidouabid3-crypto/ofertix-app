import 'package:flutter/material.dart';

import 'country_selection_repository.dart';

class CountrySelectionProvider extends ChangeNotifier {
  final CountrySelectionRepository _repository = CountrySelectionRepository();

  String selectedCountry = 'ES';

  String selectedCurrency = 'EUR';

  final List<Map<String, String>> countries = [
    {'country': 'ES', 'currency': 'EUR', 'name': 'España', 'flag': '🇪🇸'},

    {'country': 'FR', 'currency': 'EUR', 'name': 'Francia', 'flag': '🇫🇷'},

    {'country': 'DE', 'currency': 'EUR', 'name': 'Alemania', 'flag': '🇩🇪'},

    {'country': 'IT', 'currency': 'EUR', 'name': 'Italia', 'flag': '🇮🇹'},

    {
      'country': 'US',
      'currency': 'USD',
      'name': 'Estados Unidos',
      'flag': '🇺🇸',
    },

    {'country': 'MA', 'currency': 'MAD', 'name': 'Marruecos', 'flag': '🇲🇦'},
  ];

  void select({required String country, required String currency}) {
    selectedCountry = country;

    selectedCurrency = currency;

    notifyListeners();
  }

  Future<void> save() async {
    await _repository.saveCountry(
      country: selectedCountry,
      currency: selectedCurrency,
    );
  }
}
