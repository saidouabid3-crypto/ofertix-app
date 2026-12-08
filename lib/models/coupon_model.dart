import '../core/text/html_text.dart';
import '../core/utils/price_utils.dart';

class CouponModel {
  final String id;
  final String title;
  final String? code;
  final String store;
  final String description;
  final String country;
  final String currency;
  final String discountLabel;
  final String? expiresAt;
  final String? sourceUrl;
  final String createdBy;
  final String status;
  final int verifiedWorks;
  final int verifiedFailed;
  final int trustScore;
  final bool trustScoreProvided;
  final int hotVotes;
  final int coldVotes;
  final int hotScore;

  const CouponModel({
    required this.id,
    required this.title,
    required this.code,
    required this.store,
    required this.description,
    required this.country,
    required this.currency,
    required this.discountLabel,
    required this.expiresAt,
    required this.sourceUrl,
    required this.createdBy,
    required this.status,
    required this.verifiedWorks,
    required this.verifiedFailed,
    required this.trustScore,
    this.trustScoreProvided = false,
    required this.hotVotes,
    required this.coldVotes,
    required this.hotScore,
  });

  factory CouponModel.fromJson(Map<String, dynamic> json) {
    return CouponModel(
      id: json['id']?.toString() ?? '',
      title: HtmlText.decode(json['title']?.toString() ?? ''),
      code: _nullableText(json['code']),
      store: HtmlText.decode(json['store']?.toString() ?? ''),
      description: HtmlText.decode(json['description']?.toString() ?? ''),
      country: json['country']?.toString() ?? 'ES',
      currency:
          PriceUtils.canonicalCurrency(json['currency']?.toString() ?? '') ??
          '',
      discountLabel: HtmlText.decode(json['discount_label']?.toString() ?? ''),
      expiresAt: json['expires_at']?.toString(),
      sourceUrl: _nullableText(json['source_url'] ?? json['sourceUrl']),
      createdBy: json['created_by']?.toString() ?? 'mobile_user',
      status: json['status']?.toString() ?? 'active',
      verifiedWorks: _int(json['verified_works']),
      verifiedFailed: _int(json['verified_failed']),
      trustScore: _int(json['trust_score']),
      trustScoreProvided: json['trust_score'] != null,
      hotVotes: _int(json['hot_votes']),
      coldVotes: _int(json['cold_votes']),
      hotScore: _int(json['hot_score'], fallback: 50),
    );
  }

  bool get hasCode => code != null && code!.trim().isNotEmpty;

  /// 50 with no votes is the API default, not a measured trust score.
  bool get hasRealTrustScore {
    if (!trustScoreProvided || trustScore <= 0 || trustScore > 100) {
      return false;
    }
    final votes = verifiedWorks + verifiedFailed + hotVotes + coldVotes;
    if (trustScore == 50 && votes == 0) return false;
    return true;
  }

  static String? _nullableText(dynamic value) {
    final text = value?.toString().trim() ?? '';
    if (text.isEmpty || text.toLowerCase() == 'null') return null;
    return text;
  }

  static int _int(dynamic value, {int fallback = 0}) {
    if (value == null) return fallback;
    if (value is int) return value;
    if (value is double) return value.round();
    return int.tryParse(value.toString()) ?? fallback;
  }
}
