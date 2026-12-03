/// Experimental rewards stay on the phone.
///
/// The Firestore rules do not allow a coin balance on `users/{uid}`.
class RewardsService {
  static Future<void> addCoins(int coins) async {
    if (coins == 0) return;
  }

  static Future<int> getCoins() async => 0;
}
