import '../core/config/api_endpoints.dart';
import '../core/errors/app_exception.dart';
import '../core/network/ai_language.dart';
import '../core/network/locale_resolver.dart';
import '../models/ai_deal_brain_result.dart';
import '../models/product.dart';
import 'api_service.dart';

class AiService {
  AiService._();

  static final AiService instance = AiService._();

  factory AiService() => instance;

  final ApiService _api = ApiService.instance;

  Future<AiShoppingResult> analyzeShoppingQuery({
    required String query,
    String countryCode = 'global',
    String currency = 'EUR',
    String language = 'auto',
    double? latitude,
    double? longitude,
    List<Map<String, String>> history = const [],
  }) async {
    final cleanQuery = query.trim();

    if (cleanQuery.isEmpty) {
      return AiShoppingResult.empty();
    }

    try {
      final response = await _postAi(ApiEndpoints.aiSearch, {
        'query': cleanQuery,
        'countryCode': countryCode,
        'currency': currency,
        'language': language,
        'latitude': latitude,
        'longitude': longitude,
        'history': history,
      });

      if (response is Map) {
        return AiShoppingResult.fromMap(
          Map<String, dynamic>.from(response),
          fallbackQuery: cleanQuery,
        );
      }

      throw const AppException(
        'ai.error.notConfigured',
        code: 'AI_NOT_CONFIGURED',
      );
    } on PaymentRequiredException {
      rethrow;
    } on NetworkException catch (e) {
      if (e.message == 'AI_NOT_CONFIGURED') {
        throw const AppException(
          'ai.error.notConfigured',
          code: 'AI_NOT_CONFIGURED',
        );
      }
      rethrow;
    } on AppException {
      rethrow;
    } catch (e) {
      throw AppException(
        'ai.error.notConfigured',
        code: 'AI_NOT_CONFIGURED',
        cause: e,
      );
    }
  }

  /// Reactive NDJSON stream: emits partial answer tokens then final payload.
  Stream<AiStreamEvent> analyzeShoppingQueryStream({
    required String query,
    String countryCode = 'global',
    String currency = 'EUR',
    String language = 'auto',
    double? latitude,
    double? longitude,
    List<Map<String, String>> history = const [],
  }) async* {
    final cleanQuery = query.trim();
    if (cleanQuery.isEmpty) {
      yield AiStreamEvent.done(AiShoppingResult.empty());
      return;
    }

    try {
      final tagged = _tagAi(ApiEndpoints.aiSearchStream, {
        'query': cleanQuery,
        'countryCode': countryCode,
        'currency': currency,
        'language': language,
        'latitude': latitude,
        'longitude': longitude,
        'history': history,
      });
      await for (final chunk in _api.postNdjsonStream(
        tagged.endpoint,
        body: tagged.body,
      )) {
        final type = chunk['type']?.toString() ?? '';
        if (type == 'token') {
          yield AiStreamEvent.token(chunk['answer']?.toString() ?? '');
        } else if (type == 'done') {
          final payload = chunk['payload'];
          if (payload is Map) {
            yield AiStreamEvent.done(
              AiShoppingResult.fromMap(
                Map<String, dynamic>.from(payload),
                fallbackQuery: cleanQuery,
              ),
            );
          }
        } else if (type == 'error') {
          yield AiStreamEvent.error(
            chunk['message']?.toString() ?? 'AI failed',
          );
        }
      }
    } on PaymentRequiredException {
      rethrow;
    }
  }

  Future<List<Product>> searchProducts({
    required String query,
    String countryCode = 'global',
    String currency = 'EUR',
    String language = 'auto',
    double? latitude,
    double? longitude,
  }) async {
    final result = await analyzeShoppingQuery(
      query: query,
      countryCode: countryCode,
      currency: currency,
      language: language,
      latitude: latitude,
      longitude: longitude,
    );

    return result.products;
  }

  Future<dynamic> search({required String message, String country = 'ES'}) {
    return analyzeShoppingQuery(query: message, countryCode: country);
  }

  Future<List<Product>> recommendations({
    required String query,
    String countryCode = 'global',
    String currency = 'EUR',
    String language = 'auto',
  }) async {
    try {
      final response = await _postAi(ApiEndpoints.aiRecommendations, {
        'query': query.trim(),
        'countryCode': countryCode,
        'currency': currency,
        'language': language,
      });

      return _parseProducts(response);
    } catch (_) {
      return [];
    }
  }

  Future<Map<String, dynamic>> analyzeProduct({
    required Product product,
    String countryCode = 'global',
    String currency = 'EUR',
    String language = 'auto',
  }) async {
    try {
      final response = await _postAi(ApiEndpoints.aiAnalyzeProduct, {
        'productId': product.id,
        'name': product.name,
        'category': product.category,
        'store': product.store,
        'price': product.newPrice,
        'oldPrice': product.oldPrice,
        'discount': product.discount,
        'countryCode': countryCode,
        'currency': currency,
        'language': language,
      });

      if (response is Map) {
        return Map<String, dynamic>.from(response);
      }

      return {};
    } catch (_) {
      return {};
    }
  }

  Future<AiDealBrainResult> chat({
    required String message,
    String countryCode = 'global',
    String currency = 'EUR',
    String language = 'auto',
    List<Map<String, String>> history = const [],
  }) async {
    return _postDealBrain(ApiEndpoints.aiChat, {
      'message': message.trim(),
      'country': countryCode,
      'currency': currency,
      'language': language,
      'history': history,
    });
  }

  Future<AiDealBrainResult> analyzeProductDealBrain({
    required Product product,
    String countryCode = 'global',
    String currency = 'EUR',
    String language = 'auto',
  }) async {
    return _postDealBrain(ApiEndpoints.aiAnalyzeProduct, {
      'country': countryCode,
      'currency': currency,
      'language': language,
      'product': product.toMap(),
    });
  }

  Future<AiDealBrainResult> askBeforeBuying({
    required String input,
    String countryCode = 'global',
    String currency = 'EUR',
    String language = 'auto',
    String? store,
    double? currentPrice,
    double? oldPrice,
    String? title,
    String? specs,
  }) async {
    return _postDealBrain(ApiEndpoints.aiAskBeforeBuying, {
      'input': input.trim(),
      'country': countryCode,
      'currency': currency,
      'language': language,
      'store': store,
      'currentPrice': currentPrice,
      'oldPrice': oldPrice,
      'title': title,
      'specs': specs,
    });
  }

  Future<AiDealBrainResult> dailyHunt({
    String countryCode = 'global',
    String currency = 'EUR',
    String language = 'auto',
    List<String> interests = const [],
    double? budget,
  }) async {
    return _postDealBrain(ApiEndpoints.aiDailyHunt, {
      'country': countryCode,
      'currency': currency,
      'language': language,
      'interests': interests,
      'budget': budget,
    });
  }

  Future<AiDealBrainResult> cardVerdict({
    required Product product,
    String countryCode = 'global',
    String currency = 'EUR',
    String language = 'auto',
  }) async {
    return _postDealBrain(ApiEndpoints.aiCardVerdict, {
      'country': countryCode,
      'currency': currency,
      'language': language,
      'product': product.toMap(),
    });
  }

  ({String endpoint, Map<String, dynamic> body}) _tagAi(
    String endpoint,
    Map<String, dynamic> body,
  ) {
    final lang = AiLanguage.resolve(body['language']?.toString());
    final country = body['country'] ?? body['countryCode'];
    final currency = body['currency'];
    LocaleResolver.instance.update(
      languageCode: lang,
      countryCode: country?.toString(),
      currencyCode: currency?.toString(),
    );
    return (
      endpoint: AiLanguage.withLang(endpoint, lang),
      body: {...body, 'language': lang},
    );
  }

  Future<dynamic> _postAi(
    String endpoint,
    Map<String, dynamic> body, {
    Duration? timeout,
  }) {
    final tagged = _tagAi(endpoint, body);
    return _api.post(tagged.endpoint, body: tagged.body, timeout: timeout);
  }

  Future<AiDealBrainResult> _postDealBrain(
    String endpoint,
    Map<String, dynamic> body,
  ) async {
    try {
      final response = await _postAi(
        endpoint,
        body,
        timeout: const Duration(seconds: 45),
      );
      if (response is Map<String, dynamic>) {
        return AiDealBrainResult.fromMap(response);
      }
      if (response is Map) {
        return AiDealBrainResult.fromMap(Map<String, dynamic>.from(response));
      }
      throw const AppException(
        'ai.error.notConfigured',
        code: 'AI_NOT_CONFIGURED',
      );
    } on PaymentRequiredException {
      rethrow;
    } on NetworkException catch (e) {
      if (e.message == 'AI_NOT_CONFIGURED') {
        throw const AppException(
          'ai.error.notConfigured',
          code: 'AI_NOT_CONFIGURED',
        );
      }
      rethrow;
    } on AppException {
      rethrow;
    } catch (e) {
      throw AppException(
        'ai.error.notConfigured',
        code: 'AI_NOT_CONFIGURED',
        cause: e,
      );
    }
  }

  List<Product> _parseProducts(dynamic response) {
    final raw = response is List
        ? response
        : (response is Map ? response['products'] : null);
    if (raw is! List) return const [];
    final products = <Product>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final map = <String, dynamic>{};
      item.forEach((key, value) {
        if (key != null) map[key.toString()] = value;
      });
      final product = Product.tryFromMap(map, map['id']?.toString() ?? '');
      if (product != null) products.add(product);
    }
    return products;
  }
}

class AiStreamEvent {
  final String? token;
  final AiShoppingResult? result;
  final String? error;

  const AiStreamEvent._({this.token, this.result, this.error});

  factory AiStreamEvent.token(String value) => AiStreamEvent._(token: value);

  factory AiStreamEvent.done(AiShoppingResult value) =>
      AiStreamEvent._(result: value);

  factory AiStreamEvent.error(String value) => AiStreamEvent._(error: value);

  bool get isToken => token != null;
  bool get isDone => result != null;
  bool get isError => error != null;
}

class AiShoppingResult {
  final String answer;
  final String searchQuery;
  final List<String> productQueries;
  final String intent;
  final bool onlineOnly;
  final bool localOnly;
  final bool nearby;
  final double? maxPrice;
  final String? category;
  final String sortBy;
  final List<String> suggestions;
  final List<String> buyingTips;
  final bool needsProducts;
  final List<Product> products;

  const AiShoppingResult({
    required this.answer,
    required this.searchQuery,
    required this.productQueries,
    required this.intent,
    required this.onlineOnly,
    required this.localOnly,
    required this.nearby,
    required this.maxPrice,
    required this.category,
    required this.sortBy,
    required this.suggestions,
    required this.buyingTips,
    required this.needsProducts,
    required this.products,
  });

  factory AiShoppingResult.empty() {
    return const AiShoppingResult(
      answer: '',
      searchQuery: '',
      productQueries: [],
      intent: 'empty',
      onlineOnly: false,
      localOnly: false,
      nearby: false,
      maxPrice: null,
      category: null,
      sortBy: 'best',
      suggestions: [],
      buyingTips: [],
      needsProducts: false,
      products: [],
    );
  }

  factory AiShoppingResult.basic(String query) {
    return AiShoppingResult(
      answer: '',
      searchQuery: query,
      productQueries: [query],
      intent: 'search',
      onlineOnly: false,
      localOnly: false,
      nearby: false,
      maxPrice: null,
      category: null,
      sortBy: 'best',
      suggestions: const [],
      buyingTips: const [],
      needsProducts: true,
      products: const [],
    );
  }

  factory AiShoppingResult.fromMap(
    Map<String, dynamic> map, {
    required String fallbackQuery,
  }) {
    final rawSearchQuery = _string(map['searchQuery']);
    final searchQuery = rawSearchQuery.isNotEmpty
        ? rawSearchQuery
        : fallbackQuery;

    final rawProductQueries = _stringList(map['productQueries']);
    final productQueries = rawProductQueries.isNotEmpty
        ? _unique(rawProductQueries)
        : _unique([searchQuery]);

    final intent = _string(map['intent']).isNotEmpty
        ? _string(map['intent'])
        : 'search';

    final needsProducts =
        map['needsProducts'] == true || productQueries.isNotEmpty;

    return AiShoppingResult(
      answer: _string(map['answer']),
      searchQuery: searchQuery,
      productQueries: productQueries,
      intent: intent,
      onlineOnly: map['onlineOnly'] == true,
      localOnly: map['localOnly'] == true,
      nearby: map['nearby'] == true,
      maxPrice: _toDoubleOrNull(map['maxPrice']),
      category: _nullableString(map['category']),
      sortBy: _string(map['sortBy']).isNotEmpty
          ? _string(map['sortBy'])
          : 'best',
      suggestions: _stringList(map['suggestions']),
      buyingTips: _stringList(map['buyingTips']),
      needsProducts: needsProducts,
      products: _productsFromMap(map),
    );
  }

  static String _string(dynamic value) {
    return value?.toString().trim() ?? '';
  }

  static String? _nullableString(dynamic value) {
    final text = value?.toString().trim() ?? '';

    if (text.isEmpty || text == 'null') {
      return null;
    }

    return text;
  }

  static List<String> _stringList(dynamic value) {
    if (value is! List) return [];

    return value
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty && item != 'null')
        .toList();
  }

  static List<String> _unique(List<String> values) {
    final result = <String>[];

    for (final value in values) {
      final clean = value.trim();

      if (clean.isEmpty) continue;

      if (!result.any((item) => item.toLowerCase() == clean.toLowerCase())) {
        result.add(clean);
      }
    }

    return result;
  }

  static double? _toDoubleOrNull(dynamic value) {
    if (value == null) return null;

    if (value is num) {
      return value.toDouble();
    }

    if (value is String) {
      return double.tryParse(value.replaceAll(',', '.'));
    }

    return null;
  }

  static List<Product> _productsFromMap(Map<String, dynamic> map) {
    final value = map['products'];

    if (value is! List) return [];

    final products = <Product>[];

    for (final item in value) {
      if (item is! Map) continue;

      final productMap = <String, dynamic>{};
      item.forEach((key, value) {
        if (key != null) productMap[key.toString()] = value;
      });
      final product = Product.tryFromMap(
        productMap,
        productMap['id']?.toString() ?? '',
      );
      if (product != null) products.add(product);
    }

    return products;
  }
}
