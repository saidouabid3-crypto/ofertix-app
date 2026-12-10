import '../core/config/api_endpoints.dart';
import '../models/product.dart';
import 'api_service.dart';
import 'country_service.dart';
import 'product_service.dart';

class ScanLookup {
  const ScanLookup(this.products, {this.referenceName, this.referenceUrl});
  final List<Product> products;
  final String? referenceName;
  final Uri? referenceUrl;
}

class ScanService {
  ScanService({ApiService? api, Future<String> Function()? country})
    : _api = api ?? ApiService.instance,
      _country = country ?? CountryService.instance.getCurrentCountry;

  final ApiService _api;
  final Future<String> Function() _country;

  static const referenceSources = {
    'world.openfoodfacts.org': 'Open Food Facts',
    'world.openbeautyfacts.org': 'Open Beauty Facts',
    'world.openpetfoodfacts.org': 'Open Pet Food Facts',
    'world.openproductsfacts.org': 'Open Products Facts',
  };

  static Uri? _parseReferenceUrl(Object? raw) {
    final url = raw is String ? Uri.tryParse(raw) : null;
    if (url == null ||
        url.scheme != 'https' ||
        !referenceSources.containsKey(url.host) ||
        url.hasPort ||
        url.userInfo.isNotEmpty ||
        url.hasQuery ||
        url.hasFragment ||
        !RegExp(r'^/product/[0-9]{8,14}$').hasMatch(url.path)) {
      return null;
    }
    return url;
  }

  static String normalizeCode(String input) {
    return String.fromCharCodes(
      input.trim().runes.map((rune) {
        if (rune >= 0x660 && rune <= 0x669) return 0x30 + rune - 0x660;
        if (rune >= 0x6f0 && rune <= 0x6f9) return 0x30 + rune - 0x6f0;
        return rune;
      }),
    );
  }

  static bool isBarcode(String value) =>
      RegExp(r'^\d{8,14}$').hasMatch(normalizeCode(value));

  Future<ScanLookup> findByCode(String input) async {
    final code = normalizeCode(input);
    if (code.isEmpty) return const ScanLookup([]);
    final country = (await _country()).trim().toLowerCase();
    if (!isBarcode(code)) {
      return ScanLookup(
        await ProductService().searchProducts(code, countryCode: country),
      );
    }
    final result = await _api.post(
      ApiEndpoints.scanProduct,
      body: {'code': code, 'countryCode': country},
    );
    final raw = result is Map ? result : const {};
    final data = raw['data'] is Map ? raw['data'] as Map : raw;
    if (data['products'] is! List) {
      throw const FormatException('Missing barcode lookup results');
    }
    final products = <Product>[];
    final seen = <String>{};
    String? referenceName;
    Uri? referenceUrl;
    final reference = data['reference'];
    if (reference is Map && reference['name'] is String) {
      final name = (reference['name'] as String).trim();
      if (name.isNotEmpty) {
        referenceName = name;
        referenceUrl = _parseReferenceUrl(reference['sourceUrl']);
      }
    }
    for (final item in (data['products'] as List).whereType<Map>()) {
      // Compatible with old servers, where the food database returned a row
      // in products. This is a label, never a price or a purchasable offer.
      if (item['source'] == 'open_food_facts') {
        final name = item['name']?.toString().trim() ?? '';
        if (referenceName == null && name.isNotEmpty) {
          referenceName = name;
          referenceUrl = Uri.https('world.openfoodfacts.org', '/product/$code');
        }
        continue;
      }
      final currencies =
          [item['currency'], item['currencyCode'], item['currency_code']]
              .whereType<String>()
              .map((value) => value.trim().toUpperCase())
              .where((value) => value.isNotEmpty)
              .toSet();
      if (country == 'es' &&
          (currencies.length != 1 || !currencies.contains('EUR'))) {
        continue;
      }
      final product = Product.tryFromMap(
        Map<String, dynamic>.from(item),
        item['id']?.toString() ?? '',
      );
      if (product != null &&
          product.id.isNotEmpty &&
          product.hasValidPrice &&
          seen.add(product.id)) {
        products.add(product);
      }
    }
    return ScanLookup(
      products,
      referenceName: referenceName,
      referenceUrl: referenceUrl,
    );
  }
}
