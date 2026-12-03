/// A saved "tell me when this gets cheaper" alert.
class PriceAlert {
  final String id;
  final String productId;
  final String productName;
  final String image;
  final String store;
  final String currency;
  final String countryCode;
  final double? targetPrice;
  final double currentPrice;
  final bool active;
  final bool triggered;
  final DateTime? lastCheckedAt;

  const PriceAlert({
    required this.id,
    required this.productId,
    required this.productName,
    this.image = '',
    this.store = '',
    this.currency = 'EUR',
    this.countryCode = 'es',
    this.targetPrice,
    this.currentPrice = 0,
    this.active = true,
    this.triggered = false,
    this.lastCheckedAt,
  });

  factory PriceAlert.fromJson(Map<String, dynamic> json) {
    double? price(dynamic value) {
      if (value == null) return null;
      if (value is num) return value.toDouble();
      return double.tryParse(value.toString().replaceAll(',', '.'));
    }

    final target = price(json['targetPrice'] ?? json['target_price']);
    return PriceAlert(
      id: (json['id'] ?? json['alert_id'] ?? json['alertId'] ?? '').toString(),
      productId: (json['productId'] ?? json['product_id'] ?? '').toString(),
      productName:
          (json['productName'] ??
                  json['product_name'] ??
                  json['name'] ??
                  json['title'] ??
                  '')
              .toString(),
      image:
          (json['image'] ?? json['productImage'] ?? json['product_image'] ?? '')
              .toString(),
      store: (json['store'] ?? '').toString(),
      currency: (json['currency'] ?? 'EUR').toString(),
      countryCode: (json['countryCode'] ?? json['country'] ?? 'es').toString(),
      targetPrice: target != null && target > 0 ? target : null,
      currentPrice:
          price(
            json['currentPrice'] ?? json['current_price'] ?? json['newPrice'],
          ) ??
          0,
      active: json['active'] == null ? true : json['active'] == true,
      triggered: json['triggered'] == true,
      lastCheckedAt: DateTime.tryParse(
        (json['lastCheckedAt'] ?? json['last_checked_at'] ?? '').toString(),
      ),
    );
  }
}

/// Body for creating an alert. [targetPrice] is omitted when the shopper
/// wants a ping on any drop.
class PriceAlertDraft {
  final String productId;
  final String productName;
  final String image;
  final String store;
  final double currentPrice;
  final double? targetPrice;
  final String currency;
  final String country;

  const PriceAlertDraft({
    required this.productId,
    required this.productName,
    this.image = '',
    this.store = '',
    this.currentPrice = 0,
    this.targetPrice,
    this.currency = 'EUR',
    this.country = 'es',
  });

  Map<String, dynamic> toJson() {
    final code = currency.trim().toUpperCase();
    final market = country.trim().toLowerCase();
    return {
      'productId': productId.trim(),
      'currency': code.length == 3 ? code : 'EUR',
      'countryCode': market.isEmpty ? 'es' : market,
      if (targetPrice != null && targetPrice! > 0) 'targetPrice': targetPrice,
    };
  }
}
