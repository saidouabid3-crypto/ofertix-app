import '../core/utils/image_utils.dart';
import '../core/utils/price_utils.dart';

class Product {
  final String id;
  final String name;
  final String fullTitle;
  final String image;
  final String mainImage;
  final List<String> images;
  final double oldPrice;
  final double newPrice;
  final int discount;
  final String store;
  final String category;
  final String categoryGroup;
  final String description;
  final String affiliateUrl;
  final bool isHot;
  final String country;
  final String countryCode;
  final List<String> availableCountries;
  final List<String> shipsTo;
  final String currency;
  final double lat;
  final double lng;
  final bool isOnline;
  final int views;
  final int clicks;
  final int sales;
  final bool featured;
  final bool sponsored;
  final bool isExpired;
  final bool isExplicitlyGlobal;
  final DateTime? createdAt;

  // Ofertix Product Standard v1
  final double rating;
  final int reviewCount;
  final int soldCount;
  final int dealScore;
  final int trustScore;
  final int qualityScore;
  final int riskScore;
  final String aiVerdict;
  final String aiVerdictLabel;
  final String fakeDiscountRisk;
  final Map<String, dynamic> dealDNA;
  final String priceAccuracy;
  final String priceSource;
  final bool finalPriceInStore;
  final String priceNote;
  final double shippingPrice;
  final bool freeShipping;
  final String estimatedDelivery;
  final String couponText;
  final bool hasCoupon;
  final List<dynamic> variants;
  final String fingerprint;

  // Trust fields from Batch 13A/13D catalog governance
  final String? trustStatus;
  final String? priceConfidence;
  final String? admissionStatus;
  final String? riskLevel;
  final List<String> qualityFlags;
  final List<String> qualityReasons;
  final bool? publicVisible;
  final double? catalogRankScore;
  final double? sourceTrustScoreAtImport;
  final Map<String, dynamic>? mediaQuality;
  final Map<String, dynamic>? linkHealth;

  /// `monthly` when the API says this figure is a monthly price.
  final String priceType;

  /// `month` when the API says the price repeats each month.
  final String pricePeriod;

  const Product({
    required this.id,
    required this.name,
    required this.fullTitle,
    required this.image,
    required this.mainImage,
    required this.images,
    required this.oldPrice,
    required this.newPrice,
    required this.discount,
    required this.store,
    required this.category,
    required this.categoryGroup,
    required this.description,
    required this.affiliateUrl,
    required this.isHot,
    required this.country,
    required this.countryCode,
    required this.availableCountries,
    required this.shipsTo,
    required this.currency,
    required this.lat,
    required this.lng,
    required this.isOnline,
    required this.views,
    required this.clicks,
    required this.sales,
    required this.featured,
    required this.sponsored,
    this.isExpired = false,
    this.isExplicitlyGlobal = false,
    required this.createdAt,
    required this.rating,
    required this.reviewCount,
    required this.soldCount,
    required this.dealScore,
    required this.trustScore,
    required this.qualityScore,
    required this.riskScore,
    required this.aiVerdict,
    required this.aiVerdictLabel,
    required this.fakeDiscountRisk,
    required this.dealDNA,
    required this.priceAccuracy,
    required this.priceSource,
    required this.finalPriceInStore,
    required this.priceNote,
    required this.shippingPrice,
    required this.freeShipping,
    required this.estimatedDelivery,
    required this.couponText,
    required this.hasCoupon,
    required this.variants,
    required this.fingerprint,
    this.trustStatus,
    this.priceConfidence,
    this.admissionStatus,
    this.riskLevel,
    this.qualityFlags = const [],
    this.qualityReasons = const [],
    this.publicVisible,
    this.catalogRankScore,
    this.sourceTrustScoreAtImport,
    this.mediaQuality,
    this.linkHealth,
    this.priceType = '',
    this.pricePeriod = '',
  });

  bool get isMonthlyPrice {
    final type = priceType.trim().toLowerCase();
    final period = pricePeriod.trim().toLowerCase();
    return type == 'monthly' ||
        type == 'month' ||
        period == 'month' ||
        period == 'monthly';
  }

  /// True only when the API sent a real verdict. Empty, "wait", and
  /// "unknown" are not verdicts.
  bool get hasApiVerdict {
    const known = {'buy_now', 'safe_deal', 'risky', 'avoid'};
    return known.contains(aiVerdict.trim().toLowerCase());
  }

  static double toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return _finite(value.toDouble());
    if (value is String) {
      var raw = value
          .replaceAll('€', '')
          .replaceAll(r'$', '')
          .replaceAll('EUR', '')
          .replaceAll('USD', '')
          .replaceAll('%', '')
          .trim();
      if (raw.contains(',') && raw.contains('.')) {
        raw = raw.replaceAll('.', '').replaceAll(',', '.');
      } else {
        raw = raw.replaceAll(',', '.');
      }
      return _finite(double.tryParse(raw) ?? 0.0);
    }
    return 0.0;
  }

  static double _finite(double value) => value.isFinite ? value : 0.0;

  static int toInt(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.toInt();
    if (value is String) {
      return int.tryParse(value.replaceAll('%', '').trim()) ??
          toDouble(value).round();
    }
    return 0;
  }

  static bool toBool(dynamic value) {
    if (value is bool) return value;
    if (value is String) {
      final v = value.toLowerCase().trim();
      return v == 'true' || v == '1' || v == 'yes' || v == 'active';
    }
    if (value is num) return value == 1;
    return false;
  }

  static List<String> toList(dynamic value) {
    if (value is List) {
      return value
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .take(12)
          .toSet()
          .toList();
    }
    if (value is String && value.trim().isNotEmpty) {
      return value
          .split(RegExp(r'[,|;]'))
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .take(12)
          .toSet()
          .toList();
    }
    return const [];
  }

  static String _text(dynamic value, {String fallback = '', int max = 500}) {
    final raw = _decodeEntities(value?.toString().trim() ?? '');
    final resolved = raw.isEmpty ? fallback : raw;
    if (resolved.length <= max) return resolved;
    return resolved.substring(0, max).trimRight();
  }

  /// Impact.com titles arrive with HTML entities such as `&#039;`.
  static String _decodeEntities(String value) {
    if (!value.contains('&')) return value;
    final decoded = value.replaceAllMapped(RegExp(r'&#(\d{1,7});'), (match) {
      final code = int.tryParse(match.group(1)!);
      if (code == null || code <= 0 || code > 0x10FFFF) return match.group(0)!;
      return String.fromCharCode(code);
    });
    return decoded
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&apos;', "'")
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>');
  }

  static String _currency(dynamic value) {
    return PriceUtils.canonicalCurrency(value?.toString() ?? '') ?? '';
  }

  /// `currency` and `currencyCode` win. Then `catalogCurrency`.
  /// EUR is used only when every currency field is null.
  static String _resolveCurrency(Map<String, dynamic> map) {
    for (final key in [
      'currency',
      'currencyCode',
      'catalogCurrency',
      'catalog_currency',
      'normalizedCurrency',
      'priceCurrency',
    ]) {
      final code = _currency(map[key]);
      if (code.isNotEmpty) return code;
    }
    return 'EUR';
  }

  static String _cleanToken(dynamic value) {
    final raw = value?.toString().trim() ?? '';
    if (raw.isEmpty) return '';
    const placeholders = {
      'wait',
      'unknown',
      'none',
      'null',
      'n/a',
      'na',
    };
    if (placeholders.contains(raw.toLowerCase())) return '';
    return raw;
  }

  static String _firstText(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      final text = map[key]?.toString().trim() ?? '';
      if (text.isNotEmpty) return text;
    }
    return '';
  }

  static String _url(dynamic value) {
    final raw = value?.toString().trim() ?? '';
    if (raw.isEmpty || raw.length > 2048) return '';
    final uri = Uri.tryParse(raw);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) return '';
    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'http' && scheme != 'https') return '';
    return ImageUtils.secureImageUrl(raw);
  }

  static DateTime? toDate(dynamic value) {
    try {
      if (value == null) return null;
      if (value is DateTime) return value;
      if (value.toString().contains('Timestamp')) return value.toDate();
      return DateTime.tryParse(value.toString());
    } catch (_) {
      return null;
    }
  }

  /// One bad catalog row must not take down the list that contains it.
  static Product? tryFromMap(Map<String, dynamic> map, String documentId) {
    try {
      return Product.fromMap(map, documentId);
    } catch (_) {
      return null;
    }
  }

  factory Product.fromMap(Map<String, dynamic> map, String documentId) {
    final rawName = _text(
      map['name'] ?? map['title'],
      fallback: 'Product',
      max: 140,
    );
    final fullTitle = _text(
      map['fullTitle'] ?? map['title'],
      fallback: rawName,
      max: 220,
    );
    // Aggregate all possible image field variants — deduplication happens below.
    final rawImages = <String>{};
    for (final key in [
      'images',
      'imageUrls',
      'image_urls',
      'gallery',
      'galleryImages',
      'gallery_images',
      'productImages',
      'product_images',
      'media',
      'photos',
      'pictures',
    ]) {
      rawImages.addAll(toList(map[key]));
    }
    final image = _url(
      map['mainImage'] ?? map['image'] ?? map['imageUrl'] ?? map['image_url'],
    );
    final images = <String>[
      if (image.trim().isNotEmpty) image.trim(),
      ...rawImages,
    ].map(_url).where((e) => e.isNotEmpty).toSet().take(8).toList();
    final mainImage = images.isNotEmpty ? images.first : image;
    final country =
        (map['countryCode'] ??
                map['country_code'] ??
                map['country'] ??
                'global')
            .toString()
            .toLowerCase();
    final available = toList(
      map['availableCountries'] ?? map['available_countries'],
    ).map((e) => e.toLowerCase()).toList();
    final ships = toList(
      map['shipsTo'] ?? map['ships_to'],
    ).map((e) => e.toLowerCase()).toList();
    final newPrice = toDouble(
      map['newPrice'] ??
          map['price'] ??
          map['sale_price'] ??
          map['currentPrice'],
    );
    final oldPrice = toDouble(
      map['oldPrice'] ?? map['old_price'] ?? map['original_price'],
    );
    int finalDiscount = toInt(map['discount']);
    if (finalDiscount == 0 && oldPrice > 0 && oldPrice > newPrice) {
      final ratio = ((oldPrice - newPrice) / oldPrice) * 100;
      finalDiscount = ratio.isFinite ? ratio.round() : 0;
    }
    if (finalDiscount < 0) finalDiscount = 0;
    if (finalDiscount > 99) finalDiscount = 99;
    final lat = toDouble(map['lat']);
    final lng = toDouble(map['lng']);
    var online = lat == 0 && lng == 0;
    if (map.containsKey('isOnline')) online = toBool(map['isOnline']);
    final dnaRaw = map['dealDNA'];

    return Product(
      id: documentId.isNotEmpty ? documentId : (map['id']?.toString() ?? ''),
      name: rawName,
      fullTitle: fullTitle,
      image: mainImage,
      mainImage: mainImage,
      images: images,
      oldPrice: oldPrice,
      newPrice: newPrice,
      discount: finalDiscount,
      store: _text(
        map['store'] ?? map['source'],
        fallback: 'Store',
        max: 80,
      ),
      category: _text(map['category'], fallback: 'General', max: 80),
      categoryGroup: _text(
        map['categoryGroup'] ?? map['category'],
        fallback: 'General',
        max: 80,
      ),
      description: _text(map['description'], fallback: fullTitle, max: 1200),
      affiliateUrl: _url(
        map['affiliateUrl'] ??
            map['affiliate_url'] ??
            map['affiliateURL'] ??
            map['productUrl'] ??
            map['product_url'] ??
            map['productURL'] ??
            map['sourceUrl'] ??
            map['source_url'] ??
            map['originalUrl'] ??
            map['original_url'] ??
            map['storeUrl'] ??
            map['store_url'] ??
            map['link'] ??
            map['url'],
      ),
      isHot: map.containsKey('isHot') && toBool(map['isHot']),
      country: country,
      countryCode: country,
      availableCountries: available,
      shipsTo: ships,
      currency: _resolveCurrency(map),
      lat: lat,
      lng: lng,
      isOnline: online,
      views: toInt(map['views']),
      clicks: toInt(map['clicks']),
      sales: toInt(map['sales'] ?? map['soldCount'] ?? map['sold']),
      featured: map.containsKey('featured') && toBool(map['featured']),
      sponsored: toBool(map['sponsored']),
      isExpired: toBool(map['isExpired'] ?? map['is_expired']),
      isExplicitlyGlobal: toBool(
        map['isExplicitlyGlobal'] ?? map['is_explicitly_global'],
      ),
      createdAt: toDate(map['createdAt']),
      rating: toDouble(map['rating'] ?? map['averageRating']),
      reviewCount: toInt(
        map['reviewCount'] ?? map['reviews'] ?? map['reviewsCount'],
      ),
      soldCount: toInt(map['soldCount'] ?? map['sold'] ?? map['sales']),
      dealScore: toInt(map['dealScore']),
      trustScore: toInt(map['trustScore']),
      qualityScore: toInt(map['qualityScore']),
      riskScore: toInt(map['riskScore']),
      aiVerdict: _cleanToken(map['aiVerdict'] ?? map['verdict']),
      aiVerdictLabel: _cleanToken(map['aiVerdictLabel']),
      fakeDiscountRisk: map['fakeDiscountRisk']?.toString() ?? 'unknown',
      dealDNA: dnaRaw is Map ? Map<String, dynamic>.from(dnaRaw) : const {},
      priceAccuracy: map['priceAccuracy']?.toString() ?? 'estimated',
      priceSource: map['priceSource']?.toString() ?? 'feed',
      finalPriceInStore: map.containsKey('finalPriceInStore')
          ? toBool(map['finalPriceInStore'])
          : true,
      priceNote: map['priceNote']?.toString().trim() ?? '',
      priceType: _firstText(map, ['priceType', 'price_type']),
      pricePeriod: _firstText(map, [
        'pricePeriod',
        'price_period',
        'billingPeriod',
        'billing_period',
      ]),
      shippingPrice: toDouble(map['shippingPrice'] ?? map['shipping_price']),
      freeShipping: toBool(map['freeShipping'] ?? map['free_shipping']),
      estimatedDelivery:
          map['estimatedDelivery']?.toString() ??
          map['deliveryTime']?.toString() ??
          '',
      couponText:
          map['couponText']?.toString() ??
          map['coupon']?.toString() ??
          map['promoCode']?.toString() ??
          '',
      hasCoupon:
          toBool(map['hasCoupon']) ||
          ((map['couponText'] ?? map['coupon'] ?? map['promoCode'])
                  ?.toString()
                  .trim()
                  .isNotEmpty ??
              false),
      variants: map['variants'] is List
          ? List<dynamic>.from(map['variants'])
          : const [],
      fingerprint: map['fingerprint']?.toString() ?? '',
      trustStatus: map['trustStatus']?.toString(),
      priceConfidence: map['priceConfidence']?.toString(),
      admissionStatus: map['admissionStatus']?.toString(),
      riskLevel: map['riskLevel']?.toString(),
      qualityFlags: toList(map['qualityFlags']),
      qualityReasons: toList(map['qualityReasons']),
      publicVisible: map.containsKey('publicVisible')
          ? toBool(map['publicVisible'])
          : null,
      catalogRankScore: map['catalogRankScore'] != null
          ? toDouble(map['catalogRankScore'])
          : null,
      sourceTrustScoreAtImport: map['sourceTrustScoreAtImport'] != null
          ? toDouble(map['sourceTrustScoreAtImport'])
          : null,
      mediaQuality: map['mediaQuality'] is Map
          ? Map<String, dynamic>.from(map['mediaQuality'] as Map)
          : null,
      linkHealth: map['linkHealth'] is Map
          ? Map<String, dynamic>.from(map['linkHealth'] as Map)
          : null,
    );
  }

  bool isAvailableForCountry(String code) {
    if (isExpired) return false;

    final c = code.toLowerCase();
    if (c == 'global') return true;

    if (isExplicitlyGlobal) {
      return shipsTo.contains(c) || availableCountries.contains(c);
    }

    if (countryCode == 'global') return false;

    return countryCode == c;
  }

  double get savings => oldPrice <= 0 ? 0.0 : oldPrice - newPrice;
  bool get hasRealDiscount => oldPrice > newPrice;
  bool get isTrending =>
      views > 1000 || clicks > 150 || soldCount > 500 || reviewCount > 300;
  bool get isNearbyStore => !isOnline && lat != 0.0 && lng != 0.0;
  bool get isGlobal => countryCode == 'global';
  bool get hasImage => image.isNotEmpty;
  bool get hasValidPrice => newPrice > 0;
  bool get hasAffiliateLink => affiliateUrl.isNotEmpty;
  bool get hasMultipleImages => images.length > 1;
  String get priceLabel =>
      priceAccuracy == 'live' ? 'product.priceCurrent' : 'product.approxPrice';
  String get ratingLabel => rating > 0 ? rating.toStringAsFixed(1) : '—';
  String get reviewLabel => reviewCount >= 1000
      ? '${(reviewCount / 1000).toStringAsFixed(1)}k'
      : reviewCount.toString();
  String get soldLabel => soldCount >= 1000
      ? '${(soldCount / 1000).toStringAsFixed(1)}k'
      : soldCount.toString();

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'fullTitle': fullTitle,
    'image': image,
    'mainImage': mainImage,
    'images': images,
    'oldPrice': oldPrice,
    'newPrice': newPrice,
    'discount': discount,
    'store': store,
    'category': category,
    'categoryGroup': categoryGroup,
    'description': description,
    'affiliateUrl': affiliateUrl,
    'isHot': isHot,
    'country': countryCode,
    'countryCode': countryCode,
    'availableCountries': availableCountries,
    'shipsTo': shipsTo,
    'currency': currency,
    'lat': lat,
    'lng': lng,
    'isOnline': isOnline,
    'views': views,
    'clicks': clicks,
    'sales': sales,
    'featured': featured,
    'sponsored': sponsored,
    'createdAt': createdAt?.toIso8601String(),
    'rating': rating,
    'reviewCount': reviewCount,
    'soldCount': soldCount,
    'dealScore': dealScore,
    'trustScore': trustScore,
    'qualityScore': qualityScore,
    'riskScore': riskScore,
    'aiVerdict': aiVerdict,
    'aiVerdictLabel': aiVerdictLabel,
    'fakeDiscountRisk': fakeDiscountRisk,
    'dealDNA': dealDNA,
    'priceAccuracy': priceAccuracy,
    'priceSource': priceSource,
    'finalPriceInStore': finalPriceInStore,
    'priceNote': priceNote,
    'shippingPrice': shippingPrice,
    'freeShipping': freeShipping,
    'estimatedDelivery': estimatedDelivery,
    'couponText': couponText,
    'hasCoupon': hasCoupon,
    'variants': variants,
    'fingerprint': fingerprint,
    if (trustStatus != null) 'trustStatus': trustStatus,
    if (priceConfidence != null) 'priceConfidence': priceConfidence,
    if (admissionStatus != null) 'admissionStatus': admissionStatus,
    if (riskLevel != null) 'riskLevel': riskLevel,
    'qualityFlags': qualityFlags,
    'qualityReasons': qualityReasons,
    if (publicVisible != null) 'publicVisible': publicVisible,
    if (catalogRankScore != null) 'catalogRankScore': catalogRankScore,
    if (sourceTrustScoreAtImport != null)
      'sourceTrustScoreAtImport': sourceTrustScoreAtImport,
    if (mediaQuality != null) 'mediaQuality': mediaQuality,
    if (linkHealth != null) 'linkHealth': linkHealth,
  };
}

typedef ProductModel = Product;
