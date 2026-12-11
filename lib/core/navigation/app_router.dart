import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../core/config/api_config.dart';
import '../../core/config/store_flags.dart';
import '../../core/config/environment.dart';
import '../../features/legal/about_screen.dart';
import '../../features/legal/community_rules_screen.dart';
import '../../features/legal/legal_copy.dart';
import '../../features/legal/legal_screen.dart';
import '../../features/auth/password_reset_screen.dart';
import '../../features/profile/delete_account_screen.dart';

import '../../features/splash/splash_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/country_selection/country_selection_screen.dart';

import '../../features/auth/auth_screen.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/register_screen.dart';

import '../../features/search/search_screen.dart';
import '../../features/deals/deals_screen.dart';
import '../../features/smart_reels/smart_reels_screen.dart';
import '../../features/ai_assistant/ai_assistant_screen.dart';
import '../../features/favorites/favorites_screen.dart';
import '../../features/watchlist/watchlist_screen.dart';
import '../../features/alerts/alerts_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/rewards/rewards_screen.dart';
import '../../features/cashback/cashback_screen.dart';
import '../../features/trending/trending_screen.dart';
import '../../features/scan/scan_screen.dart';
import '../../features/marketplace/marketplace_home_screen.dart';
import '../../features/visual_search/visual_search_screen.dart';
import '../../features/voice_search/voice_search_screen.dart';

import '../../features/coupons/coupons_screen.dart';
import '../../features/community/user_generated_deals_screen.dart';
import '../../features/ai_brain/ai_deal_brain_screen.dart';
import '../../features/mystery_box/mystery_box_screen.dart';
import '../../features/local/nearby_offers_screen.dart';
import '../../features/local/store_details_screen.dart';
import '../../features/local/merchant_dashboard_screen.dart';
import '../../features/local/create_store_screen.dart';
import '../../features/local/create_offer_screen.dart';
import '../../features/local/admin_offer_review_screen.dart';
import '../../features/admin/admin_command_center_screen.dart';
import '../../features/admin/admin_only.dart';
import '../../features/marketplace/marketplace_messages_screen.dart';
import '../../features/notifications/notification_center_screen.dart';
import '../../features/product_details/product_details_loader_screen.dart';

import 'app_routes.dart';
import 'app_shell.dart';
import 'route_fallback_screen.dart';

class AppRouter {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.splash:
        return _page(SplashScreen());
      case AppRoutes.onboarding:
        return _page(OnboardingScreen());
      case AppRoutes.countrySelection:
        return _page(CountrySelectionScreen());
      case AppRoutes.home:
        return _page(AppShell());

      case AppRoutes.auth:
        return _page(AuthScreen());
      case AppRoutes.login:
        return _page(LoginScreen());
      case AppRoutes.register:
        return _page(RegisterScreen());

      case AppRoutes.search:
        return _page(SearchScreen());
      case AppRoutes.deals:
        return _page(DealsScreen());
      case AppRoutes.dealFeed:
        return _page(SmartReelsScreen(baseUrl: ApiConfig.baseUrl));
      case AppRoutes.sell:
        return _page(const MarketplaceHomeScreen());

      case AppRoutes.aiAssistant:
        return _page(AIAssistantScreen());
      case AppRoutes.favorites:
        return _page(FavoritesScreen());
      case AppRoutes.watchlist:
        return _page(
          WatchlistScreen(productIds: const {}, onToggleWatch: (_) {}),
        );
      case AppRoutes.alerts:
        return _page(AlertsScreen());
      case AppRoutes.profile:
        return _page(ProfileScreen());
      case AppRoutes.settings:
        return _page(SettingsScreen());
      case AppRoutes.privacy:
        return _page(const _HostedLegalPage(kind: _LegalKind.privacy));
      case AppRoutes.terms:
        return _page(const _HostedLegalPage(kind: _LegalKind.terms));
      case AppRoutes.about:
        return _page(const AboutScreen());
      case AppRoutes.communityRules:
        return _page(const CommunityRulesScreen());
      case AppRoutes.passwordReset:
        return _page(const PasswordResetScreen());
      case AppRoutes.deleteAccount:
        return _page(const DeleteAccountScreen());
      case AppRoutes.rewards:
        if (!StoreFlags.showExperimental) {
          return _page(
            const RouteFallbackScreen(
              title: 'Not available',
              message: 'Rewards are not part of this version.',
            ),
          );
        }
        return _page(RewardsScreen());
      case AppRoutes.cashback:
        if (!StoreFlags.showExperimental) {
          return _page(
            const RouteFallbackScreen(
              title: 'Not available',
              message: 'Cashback is not part of this version.',
            ),
          );
        }
        return _page(CashbackScreen());
      case AppRoutes.trending:
        return _page(TrendingScreen());
      case AppRoutes.scan:
        return _page(ScanScreen());
      case AppRoutes.visualSearch:
        return _page(VisualSearchScreen());
      case AppRoutes.voiceSearch:
        return _page(VoiceSearchScreen());

      case AppRoutes.coupons:
        return _page(CouponsScreen());
      case AppRoutes.communityDeals:
        return _page(UserGeneratedDealsScreen());
      case AppRoutes.geoAlerts:
        return _page(
          const RouteFallbackScreen(
            title: 'features.hiddenTitle',
            message: 'features.geoHidden',
            localize: true,
          ),
        );
      case AppRoutes.aiDealBrain:
        return _page(AIDealBrainScreen());
      case AppRoutes.mysteryBox:
        if (!StoreFlags.showExperimental) {
          return _page(
            const RouteFallbackScreen(
              title: 'Not available',
              message: 'Mystery box is not part of this version.',
            ),
          );
        }
        return _page(MysteryBoxScreen());

      case AppRoutes.localNearby:
        return _page(const NearbyOffersScreen());
      case AppRoutes.localStore:
        final storeId = settings.arguments is String
            ? (settings.arguments as String).trim()
            : '';
        if (storeId.isEmpty) {
          return _page(
            const RouteFallbackScreen(
              title: 'Store',
              message: 'This store link is missing an id.',
            ),
          );
        }
        return _page(StoreDetailsScreen(storeId: storeId));
      case AppRoutes.merchantDashboard:
        return _page(const MerchantDashboardScreen());
      case AppRoutes.merchantAddStore:
        return _page(const CreateStoreScreen());
      case AppRoutes.merchantAddOffer:
        return _page(const CreateOfferScreen());
      case AppRoutes.adminCommandCenter:
        if (!StoreFlags.includeAdmin) {
          return _page(const RouteFallbackScreen());
        }
        return _page(const AdminCommandCenterScreen());
      case AppRoutes.adminLocalReview:
        if (!StoreFlags.includeAdmin) {
          return _page(const RouteFallbackScreen());
        }
        return _page(
          AdminOnly(
            builder: (_) => const AdminOfferReviewScreen(),
            denied: const RouteFallbackScreen(
              title: 'admin.accessDenied',
              message: 'admin.noPermission',
              localize: true,
            ),
            pending: const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
          ),
        );

      case AppRoutes.notifications:
        return _page(const NotificationCenterScreen());
      case AppRoutes.marketplaceMessages:
        final initialConvId = settings.arguments is String
            ? settings.arguments as String
            : null;
        return _page(
          MarketplaceMessagesScreen(initialConversationId: initialConvId),
        );

      default:
        if (settings.name != null &&
            settings.name!.startsWith('${AppRoutes.product}/')) {
          final productId = settings.name!.replaceFirst(
            '${AppRoutes.product}/',
            '',
          );
          if (productId.isNotEmpty) {
            return _page(ProductDetailsLoaderScreen(productId: productId));
          }
        }
        return _page(const RouteFallbackScreen());
    }
  }

  static PageRoute _page(Widget child) =>
      MaterialPageRoute(builder: (_) => child);
}

enum _LegalKind { privacy, terms }

class _HostedLegalPage extends StatelessWidget {
  const _HostedLegalPage({required this.kind});

  final _LegalKind kind;

  @override
  Widget build(BuildContext context) {
    final languageCode = context.locale.languageCode;
    final privacy = kind == _LegalKind.privacy;
    return LegalScreen(
      title: privacy ? 'Privacy Policy' : 'Terms of Use',
      url: privacy
          ? Environment.privacyFor(languageCode: languageCode)
          : Environment.termsFor(languageCode: languageCode),
      draft: privacy ? LegalCopy.privacy : LegalCopy.terms,
    );
  }
}
