import '../../models/deal_verdict.dart';
import '../../models/price_truth_result.dart';

/// Decides whether a product page may show a shopping verdict.
///
/// A verdict needs evidence from the API. "Buy now" plus "Low discount risk"
/// contradicts Price Truth when that card says the price is not verified.
class VerdictDisplay {
  VerdictDisplay._();

  static bool priceTruthUnverified(PriceTruthStatus? status) {
    return status == PriceTruthStatus.noHistory ||
        status == PriceTruthStatus.unknown;
  }

  static bool contradictsUnverifiedPrice(DealVerdict verdict) {
    final code = verdict.verdict.trim().toLowerCase();
    final risk = verdict.riskLevel.trim().toLowerCase();
    return code == 'buy_now' || risk == 'low';
  }

  static bool showDealVerdict(
    DealVerdict? verdict,
    PriceTruthStatus? priceTruth,
  ) {
    if (verdict == null || !verdict.isSourced) return false;
    if (priceTruthUnverified(priceTruth) &&
        contradictsUnverifiedPrice(verdict)) {
      return false;
    }
    return true;
  }
}
