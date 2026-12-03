/// Flags that change what a store build is allowed to show.
///
/// Experimental money features and admin tools stay off unless the owner
/// turns them on at build time. Nothing here invents a working payment.
class StoreFlags {
  StoreFlags._();

  /// `--dart-define=INCLUDE_ADMIN=true` keeps the admin tools in the binary.
  static const bool includeAdmin = bool.fromEnvironment('INCLUDE_ADMIN');

  /// `--dart-define=SHOW_EXPERIMENTAL=true` shows cashback, rewards, and mystery box.
  static const bool showExperimental = bool.fromEnvironment(
    'SHOW_EXPERIMENTAL',
  );

  /// Store product id from App Store Connect / Play Console.
  /// Empty means the Premium button stays hidden.
  static const String premiumProductId = String.fromEnvironment(
    'IAP_PREMIUM_PRODUCT_ID',
  );

  static bool get premiumPurchasesEnabled => premiumProductId.trim().isNotEmpty;
}
