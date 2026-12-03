/// Price checks belong to the API job. The phone does not write alert
/// documents in Firestore.
class PriceAlertCheckerService {
  PriceAlertCheckerService._();

  static final PriceAlertCheckerService instance = PriceAlertCheckerService._();

  Future<({int checked, int triggered})> checkActiveAlerts({
    required String userId,
  }) async {
    return (checked: 0, triggered: 0);
  }
}
