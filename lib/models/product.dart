import '../core/text/html_text.dart';
import '../core/utils/catalog_price.dart';
import '../core/utils/image_utils.dart';
import '../core/utils/price_utils.dart';
import 'reviewed_oppo_images.dart';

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

  /// Currency of [oldPrice] when the API sent one. Empty when there is no
  /// compare-at price. A discount is shown only when this matches [currency].
  final String compareAtCurrency;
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
  final String selectedSize;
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
    this.compareAtCurrency = '',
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
    this.selectedSize = '',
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

  bool get needsCheckoutShipping =>
      priceAccuracy == 'estimated' &&
      !isMonthlyPrice &&
      !freeShipping &&
      shippingPrice <= 0;

  /// True only when the API sent a real verdict. Empty, "wait", and
  /// "unknown" are not verdicts.
  bool get hasApiVerdict {
    const known = {'buy_now', 'safe_deal', 'risky', 'avoid'};
    return known.contains(aiVerdict.trim().toLowerCase());
  }

  static double toDouble(dynamic value) => CatalogPrice.parseNumber(value) ?? 0;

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
    final source = value is List
        ? value
              .map((item) => item?.toString().trim() ?? '')
              .where((item) => item.isNotEmpty)
              .join(', ')
        : value?.toString().trim() ?? '';
    final raw = HtmlText.unwrapQuotedList(HtmlText.decode(source));
    final resolved = raw.isEmpty ? fallback : raw;
    if (resolved.length <= max) return resolved;
    return resolved.substring(0, max).trimRight();
  }

  static String _currency(dynamic value) {
    return PriceUtils.canonicalCurrency(value?.toString() ?? '') ?? '';
  }

  static const _catalogCurrencyFields = [
    'currency',
    'currencyCode',
    'currency_code',
    'catalogCurrency',
    'catalog_currency',
    'normalizedCurrency',
    'priceCurrency',
  ];

  static String? _requiredCatalogCurrency(String country) =>
      switch (country.trim().toLowerCase()) {
        'es' => 'EUR',
        'us' => 'USD',
        _ => null,
      };

  /// Never substitute the feed currency for that of an individual offer.
  static bool acceptsCatalogCurrency(
    Map<String, dynamic> map, {
    required String country,
  }) {
    final expected = _requiredCatalogCurrency(country);
    if (expected == null) return true;
    final values = [
      for (final key in _catalogCurrencyFields)
        if ((map[key]?.toString().trim() ?? '').isNotEmpty) _currency(map[key]),
    ];
    final sourceCurrency =
        map['merchantDefaultCurrency']?.toString().trim() ?? '';
    return values.isNotEmpty &&
        values.every((value) => value == expected) &&
        (sourceCurrency.isEmpty || _currency(sourceCurrency) == expected);
  }

  bool matchesCatalogMarket(String country) {
    final expected = _requiredCatalogCurrency(country);
    return expected == null || currency == expected;
  }

  /// Currency stored on the product. An empty result stays empty.
  /// The catalog must not invent EUR for a price the API did not label.
  static String _resolveCurrency(Map<String, dynamic> map) =>
      _explicitCurrency(map, _catalogCurrencyFields);

  static String _explicitCurrency(Map<String, dynamic> map, List<String> keys) {
    for (final key in keys) {
      final code = _currency(map[key]);
      if (code.isNotEmpty) return code;
    }
    return '';
  }

  static bool _hasPrice(dynamic value) {
    if (value == null) return false;
    if (value is String && value.trim().isEmpty) return false;
    return true;
  }

  static ({dynamic value, Object? unit}) _pickPrice(
    Map<String, dynamic> map,
    List<String> majorKeys,
    List<String> minorKeys,
    Object? productUnit,
  ) {
    for (final key in majorKeys) {
      if (!_hasPrice(map[key])) continue;
      return (value: map[key], unit: _unitOn(map[key], productUnit));
    }
    for (final key in minorKeys) {
      if (!_hasPrice(map[key])) continue;
      return (value: map[key], unit: 'cents');
    }
    return (value: null, unit: productUnit);
  }

  static Object? _unitOn(dynamic value, Object? productUnit) {
    if (value is Map) {
      final nested = value['unit'] ?? value['priceUnit'] ?? value['price_unit'];
      if (nested != null && nested.toString().trim().isNotEmpty) return nested;
    }
    return productUnit;
  }

  static Map<String, dynamic> _asStringMap(dynamic value) {
    if (value is! Map) return const {};
    final out = <String, dynamic>{};
    value.forEach((key, item) {
      if (key == null) return;
      out[key.toString()] = item;
    });
    return out;
  }

  static String _cleanToken(dynamic value) {
    final raw = value?.toString().trim() ?? '';
    if (raw.isEmpty) return '';
    const placeholders = {'wait', 'unknown', 'none', 'null', 'n/a', 'na'};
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

  /// Affiliate links stay on [_url]. Photos have to be bitmaps.
  static String _imageUrl(dynamic value) {
    final url = _url(value);
    if (url.isEmpty || !ImageUtils.isValidImageUrl(url)) return '';
    return url;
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
    final officialImage = reviewedOppoImage(
      map,
      map['id']?.toString() ?? documentId,
    );
    // Split before the per-URL length check. A glued gallery longer than
    // 2048 characters used to be thrown away as one cut-off link.
    final rawImages = <String>[];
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
      rawImages.addAll(ImageUtils.separateGluedUrls(toList(map[key])));
    }
    final primaryRaw = officialImage != null
        ? <String>[officialImage]
        : ImageUtils.separateGluedUrls([
            (map['mainImage'] ??
                        map['image'] ??
                        map['imageUrl'] ??
                        map['image_url'])
                    ?.toString() ??
                '',
          ]);
    final images = <String>[
      ...primaryRaw,
      ...rawImages,
    ].map(_imageUrl).where((e) => e.isNotEmpty).toSet().take(8).toList();
    final mainImage = images.isNotEmpty ? images.first : '';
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
    final ships = toList(map['shipsTo'] ?? map['ships_to'])
        .map((e) => e.toLowerCase())
        .toList();
    final productCurrency = _resolveCurrency(map);
    final productUnit = CatalogPrice.unitHint(map);
    final currentPick = _pickPrice(
      map,
      ['newPrice', 'price', 'sale_price', 'currentPrice'],
      ['newPriceCents', 'priceCents', 'currentPriceCents'],
      productUnit,
    );
    final current = CatalogPrice.read(
      currentPick.value,
      fallbackCurrency: productCurrency,
      unit: currentPick.unit,
    );
    final oldCurrencyHint = _explicitCurrency(map, [
      'oldPriceCurrency',
      'old_price_currency',
      'oldCurrency',
      'compareAtCurrency',
      'compare_at_currency',
      'originalCurrency',
    ]);
    final oldPick = _pickPrice(
      map,
      ['oldPrice', 'old_price', 'original_price', 'compareAtPrice'],
      ['oldPriceCents', 'originalPriceCents'],
      productUnit,
    );
    final previous = CatalogPrice.read(
      oldPick.value,
      fallbackCurrency: oldCurrencyHint.isNotEmpty
          ? oldCurrencyHint
          : (current.currency.isNotEmpty ? current.currency : productCurrency),
      unit: oldPick.unit,
    );
    final newPrice = current.amount;
    final oldPrice = previous.amount;
    final currency = current.currency.isNotEmpty
        ? current.currency
        : productCurrency;
    final compareAtCurrency = oldPrice > 0
        ? (previous.currency.isNotEmpty ? previous.currency : currency)
        : '';
    final finalDiscount = CatalogPrice.discountPercent(
      oldAmount: oldPrice,
      newAmount: newPrice,
      oldCurrency: compareAtCurrency,
      newCurrency: currency,
    );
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
      store: _text(map['store'] ?? map['source'], fallback: 'Store', max: 80),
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
      currency: currency,
      compareAtCurrency: compareAtCurrency,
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
      fakeDiscountRisk: map['fakeDiscountRisk']?.toString().trim() ?? '',
      dealDNA: _asStringMap(dnaRaw),
      selectedSize: _cleanToken(map['size']),
      priceAccuracy: _cleanToken(map['priceAccuracy']).toLowerCase(),
      priceSource: map['priceSource']?.toString().trim() ?? '',
      finalPriceInStore: map.containsKey('finalPriceInStore')
          ? toBool(map['finalPriceInStore'])
          : false,
      priceNote: _text(map['priceNote'], max: 240),
      priceType: _firstText(map, ['priceType', 'price_type']),
      pricePeriod: _firstText(map, [
        'pricePeriod',
        'price_period',
        'billingPeriod',
        'billing_period',
      ]),
      shippingPrice: toDouble(map['shippingPrice'] ?? map['shipping_price']),
      freeShipping: toBool(map['freeShipping'] ?? map['free_shipping']),
      estimatedDelivery: _text(
        map['estimatedDelivery'] ?? map['deliveryTime'],
        max: 120,
      ),
      couponText: _text(
        map['couponText'] ?? map['coupon'] ?? map['promoCode'],
        max: 160,
      ),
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
          ? _asStringMap(map['mediaQuality'])
          : null,
      linkHealth: map['linkHealth'] is Map
          ? _asStringMap(map['linkHealth'])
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

  double get savings => showsDiscount ? oldPrice - newPrice : 0;
  bool get hasRealDiscount => showsDiscount;

  /// Badge percent computed from the two prices. It is zero when the
  /// currencies differ, the current price is missing, or the old price is
  /// not higher.
  bool get showsDiscount => discount > 0 && newPrice > 0 && oldPrice > newPrice;
  bool get isTrending =>
      views > 1000 || clicks > 150 || soldCount > 500 || reviewCount > 300;
  bool get isNearbyStore => !isOnline && lat != 0.0 && lng != 0.0;
  bool get isGlobal => countryCode == 'global';
  bool get hasImage => image.isNotEmpty;
  bool get hasValidPrice => newPrice > 0;
  bool get hasAffiliateLink => affiliateUrl.isNotEmpty;
  bool get hasMultipleImages => images.length > 1;

  /// Title for the product page. The catalog sends a short [name] and, when
  /// it has one, a longer [fullTitle]. The page shows that longer title.
  String get catalogTitle {
    final full = fullTitle.trim();
    final short = name.trim();
    if (full.length > short.length) return full;
    return short.isEmpty ? full : short;
  }

  String get priceLabel {
    switch (priceAccuracy) {
      case 'live':
        return 'product.priceCurrent';
      case 'estimated':
        return 'product.approxPrice';
      default:
        return '';
    }
  }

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
    if (compareAtCurrency.isNotEmpty) 'compareAtCurrency': compareAtCurrency,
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
    if (selectedSize.isNotEmpty) 'size': selectedSize,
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
