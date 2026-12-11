import 'catalog_screen.dart';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../core/config/store_flags.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/image_utils.dart';
import '../../core/utils/price_utils.dart';
import '../../models/home_feed.dart';
import '../../models/product.dart';
import '../../models/ofertix_ad_model.dart';
import '../../services/home_feed_service.dart';
import '../../widgets/daily_ai_hunt_section.dart';
import '../../core/errors/user_facing_error.dart';
import '../../widgets/load_error_view.dart';
import '../../widgets/skeleton_box.dart';
import '../../widgets/product_grid_card.dart';
import '../../widgets/alvenook_brand.dart';
import '../../widgets/home_section.dart';
import '../../widgets/ofertix_ad_slot.dart';
import '../product_details/product_details_screen.dart';
import '../search/search_screen.dart';
import 'home_provider.dart';

class HomeSurfaceVisibility {
  HomeSurfaceVisibility._();

  static const bool showTopCategoryRail = true;
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.initialFeed});

  /// Skips the network load. Widget tests use this with a captured feed.
  final HomeFeed? initialFeed;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController searchController = TextEditingController();

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  String _homeMessage(String raw) => userFacingError(raw);

  Future<void> openProduct(Product product) async {
    // Track seen before opening so the next feed refresh demotes it
    HomeFeedService.instance.markSeen(product.id);
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ProductDetailsScreen(product: product)),
    );
  }

  void openSearch() {
    Navigator.push(context, MaterialPageRoute(builder: (_) => SearchScreen()));
  }

  void openCatalog() {
    Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => const CatalogScreen()),
    );
  }

  void openCategory(HomeCategory category, List<Product> products) {
    final categoryProducts = products.where(category.matches).toList();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SearchScreen(
          initialCategory: category.key,
          initialCategoryLabel: category.labelKey.tr(),
          initialResults: categoryProducts,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<HomeProvider>(
      create: (_) {
        final provider = HomeProvider();
        final seed = widget.initialFeed;
        if (seed != null) {
          provider.showFeed(seed);
        } else {
          provider.initialize();
        }
        return provider;
      },
      child: Consumer<HomeProvider>(
        builder: (context, provider, child) {
          final products = provider.products;
          final background = AppThemeColors.background(context);

          final hotProducts = provider.hotProducts.take(8).toList();

          final onlineProducts = provider.onlineProducts.take(8).toList();

          final trendingProducts = provider.featuredProducts.take(8).toList();

          return Scaffold(
            backgroundColor: background,
            body: SafeArea(
              child: RefreshIndicator(
                color: AppColors.brand,
                onRefresh: () => provider.initialize(isRefresh: true),
                child: CustomScrollView(
                  physics: AlwaysScrollableScrollPhysics(),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          HomeSection(
                            builder: (context) => _Header(
                              onAlerts: () => Navigator.pushNamed(
                                context,
                                '/notifications',
                              ),
                              onProfile: () =>
                                  Navigator.pushNamed(context, '/profile'),
                            ),
                          ),
                          const SizedBox(height: 14),
                          HomeSection(
                            builder: (context) => _CleanSearchBar(
                              controller: searchController,
                              onTap: openSearch,
                              onSubmitted: (_) => openSearch(),
                              onPhotoSearch: () => Navigator.pushNamed(
                                context,
                                AppRoutes.visualSearch,
                              ),
                            ),
                          ),
                          HomeSection(
                            builder: (context) => Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: TextButton.icon(
                                onPressed: () => Navigator.pushNamed(
                                  context,
                                  AppRoutes.coupons,
                                ),
                                icon: const Icon(
                                  Icons.local_offer_outlined,
                                  size: 18,
                                ),
                                label: Text('coupons.title'.tr()),
                              ),
                            ),
                          ),
                          HomeSection(
                            builder: (context) {
                              if (provider.isLoading ||
                                  provider.errorMessage == null) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 14),
                                child: LoadErrorView(
                                  message: _homeMessage(
                                    products.isEmpty ||
                                            provider.errorMessage ==
                                                'home.feedSaved'
                                        ? provider.errorMessage!
                                        : 'home.feedStale',
                                  ),
                                  retryLabel: 'home.retry'.tr(),
                                  onRetry: () =>
                                      provider.initialize(isRefresh: true),
                                ),
                              );
                            },
                          ),
                          if (HomeSurfaceVisibility.showTopCategoryRail)
                            HomeSection(
                              builder: (context) => Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: _CategoryCirclesRow(
                                  onCategoryTap: (category) =>
                                      openCategory(category, products),
                                ),
                              ),
                            ),
                          HomeSection(
                            builder: (context) => _HomeCatalog(
                              provider: provider,
                              hotProducts: hotProducts,
                              onlineProducts: onlineProducts,
                              trendingProducts: trendingProducts,
                              onProduct: openProduct,
                              onSearch: openSearch,
                              onCatalog: openCatalog,
                              onRentals: () => Navigator.push<void>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => SearchScreen(
                                    initialCategory: 'cars',
                                    initialCategoryLabel: 'categories.cars'
                                        .tr(),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _HomeCatalog extends StatelessWidget {
  const _HomeCatalog({
    required this.provider,
    required this.hotProducts,
    required this.onlineProducts,
    required this.trendingProducts,
    required this.onProduct,
    required this.onSearch,
    required this.onCatalog,
    required this.onRentals,
  });

  final HomeProvider provider;
  final List<Product> hotProducts;
  final List<Product> onlineProducts;
  final List<Product> trendingProducts;
  final ValueChanged<Product> onProduct;
  final VoidCallback onSearch;
  final VoidCallback onCatalog;
  final VoidCallback onRentals;

  @override
  Widget build(BuildContext context) {
    final products = provider.products;
    if (provider.isLoading && products.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(top: 20),
        child: _LoadingGrid(),
      );
    }
    final featured = hotProducts.where((p) => !p.isMonthlyPrice).toList();
    final rentals = products.any((p) => p.isMonthlyPrice);
    final used = <String>{};

    List<Product> takeRetail(Iterable<Product> items, int limit) => items
        .where((p) => !p.isMonthlyPrice && p.hasValidPrice && used.add(p.id))
        .take(limit)
        .toList();

    final spotlight = featured.length > 1 && featured.first.image.isNotEmpty
        ? featured.first
        : null;
    if (spotlight != null) used.add(spotlight.id);
    final topCards = takeRetail(featured, 4);
    final suggested = takeRetail(provider.forYouToday, 4);
    final online = takeRetail([
      ...onlineProducts,
      ...products.where((p) => p.isOnline),
    ], 6);
    final trending = takeRetail(trendingProducts, 4);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            key: const ValueKey('home-browse-catalog'),
            onPressed: onCatalog,
            icon: const Icon(Icons.grid_view_rounded),
            label: Text('catalog.browseAll'.tr()),
          ),
        ),
        if (products.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 24),
            child: _CatalogEmpty(onSearch: onSearch),
          ),
        if (spotlight != null || topCards.isNotEmpty)
          HomeSection(
            builder: (context) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 16),
                if (spotlight != null) ...[
                  _OfferHighlight(
                    product: spotlight,
                    onTap: () => onProduct(spotlight),
                  ),
                  const SizedBox(height: 16),
                ],
                _SectionHeader(
                  icon: Icons.local_fire_department_rounded,
                  iconColor: AppColors.brand,
                  title: 'home.hotDeals'.tr(),
                  action: 'common.viewAll'.tr(),
                  onTap: () => Navigator.pushNamed(context, '/deals'),
                ),
                const SizedBox(height: 10),
                _ProductGrid(
                  products: topCards,
                  userPosition: provider.userPosition,
                  onProductTap: onProduct,
                ),
              ],
            ),
          ),
        if (suggested.isNotEmpty)
          HomeSection(
            builder: (context) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 20),
                _SectionHeader(
                  icon: Icons.auto_awesome_rounded,
                  iconColor: AppColors.brand,
                  title: 'home.discovery.forYouToday'.tr(),
                  action: 'common.viewAll'.tr(),
                  onTap: () => Navigator.pushNamed(context, '/deals'),
                ),
                const SizedBox(height: 8),
                _ProductGrid(
                  products: suggested,
                  userPosition: provider.userPosition,
                  onProductTap: onProduct,
                ),
              ],
            ),
          ),
        if (online.isNotEmpty)
          HomeSection(
            builder: (context) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 20),
                _SectionHeader(
                  icon: Icons.public_rounded,
                  iconColor: AppColors.brand,
                  title: 'home.globalOnline'.tr(),
                  action: 'common.viewAll'.tr(),
                  onTap: onSearch,
                ),
                const SizedBox(height: 10),
                _ProductGrid(
                  products: online,
                  userPosition: provider.userPosition,
                  onProductTap: onProduct,
                ),
              ],
            ),
          ),
        if (trending.isNotEmpty)
          HomeSection(
            builder: (context) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 20),
                _SectionHeader(
                  icon: Icons.trending_up_rounded,
                  iconColor: AppColors.brand,
                  title: 'home.trending'.tr(),
                  action: 'common.explore'.tr(),
                  onTap: () => Navigator.pushNamed(context, '/trending'),
                ),
                const SizedBox(height: 10),
                _ProductGrid(
                  products: trending,
                  userPosition: provider.userPosition,
                  onProductTap: onProduct,
                ),
              ],
            ),
          ),
        if (rentals)
          TextButton.icon(
            onPressed: onRentals,
            icon: const Icon(Icons.directions_car_outlined),
            label: Text('categories.cars'.tr()),
          ),
        if (products.isNotEmpty) ...[
          const SizedBox(height: 16),
          const HomeSection(builder: _homeAd),
          if (StoreFlags.showExperimental)
            HomeSection(
              builder: (context) => Padding(
                padding: const EdgeInsets.only(top: 16),
                child: _CashbackBanner(
                  onTap: () => Navigator.pushNamed(context, '/cashback'),
                ),
              ),
            ),
          const Padding(
            padding: EdgeInsets.only(top: 16),
            child: HomeSection(builder: _homeHunt),
          ),
        ],
      ],
    );
  }
}

Widget _homeAd(BuildContext context) {
  return const OfertixAdSlot(placement: OfertixAdPlacement.homeTop);
}

Widget _homeHunt(BuildContext context) {
  return const DailyAiHuntSection();
}

// ============================================================
// ✅ HEADER - Logo + Ofertix + Bell + Profile
// ============================================================
class _Header extends StatelessWidget {
  final VoidCallback onAlerts;
  final VoidCallback onProfile;

  const _Header({required this.onAlerts, required this.onProfile});

  @override
  Widget build(BuildContext context) {
    final text = AppThemeColors.text(context);
    return Column(
      children: [
        Row(
          children: [
            const Expanded(
              child: AlvenookLockup(
                horizontal: true,
                markSize: 40,
                wordSize: 18,
              ),
            ),
            _HeaderIconButton(
              icon: Icons.notifications_none_rounded,
              onTap: onAlerts,
            ),
            const SizedBox(width: 9),
            IconButton(
              onPressed: onProfile,
              tooltip: 'common.profile'.tr(),
              icon: Icon(Icons.person_outline_rounded, color: text),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          height: 3,
          decoration: BoxDecoration(
            gradient: AppColors.primaryGradient,
            borderRadius: BorderRadius.circular(99),
          ),
        ),
      ],
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _HeaderIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surface = AppThemeColors.surface(context);
    final border = AppThemeColors.border(context);
    final iconColor = AppThemeColors.text(context);
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: surface,
              shape: BoxShape.circle,
              border: Border.all(color: border),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.05),
                  blurRadius: 10,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, color: iconColor, size: 22),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// ✅ SEARCH BAR
// ============================================================
class _CleanSearchBar extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onTap;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onPhotoSearch;

  const _CleanSearchBar({
    required this.controller,
    required this.onTap,
    required this.onSubmitted,
    required this.onPhotoSearch,
  });

  @override
  Widget build(BuildContext context) {
    final surface = AppThemeColors.surface(context);
    final muted = AppThemeColors.muted(context);
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppThemeColors.border(context)),
      ),
      child: Row(
        children: [
          SizedBox(width: 14),
          Icon(Icons.search_rounded, color: AppColors.brand, size: 22),
          SizedBox(width: 10),
          Expanded(
            child: GestureDetector(
              onTap: onTap,
              child: Text(
                'home.searchHint'.tr(),
                style: TextStyle(
                  color: muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'home.photoSearch'.tr(),
            onPressed: onPhotoSearch,
            icon: Icon(
              Icons.photo_camera_outlined,
              color: AppThemeColors.text(context),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
    );
  }
}

// ============================================================
// ✅ PRODUCT CATEGORIES ROW - linked to product.category/categoryGroup
// ============================================================

class HomeCategory {
  final String key;
  final String labelKey;
  final String query;
  final IconData icon;
  final Color color;
  final List<String> aliases;

  const HomeCategory({
    required this.key,
    required this.labelKey,
    required this.query,
    required this.icon,
    required this.color,
    required this.aliases,
  });

  bool matches(Product product) {
    final haystack = [
      product.category,
      product.categoryGroup,
      product.store,
      product.name,
      product.fullTitle,
      product.description,
    ].join(' ').toLowerCase();

    return aliases.any((alias) => haystack.contains(alias.toLowerCase()));
  }
}

class _CategoryCirclesRow extends StatelessWidget {
  final ValueChanged<HomeCategory> onCategoryTap;

  const _CategoryCirclesRow({required this.onCategoryTap});

  static const List<HomeCategory> _categories = [
    HomeCategory(
      key: 'fashion',
      labelKey: 'categories.fashion',
      query: 'fashion moda ropa clothes shoes',
      icon: Icons.checkroom_rounded,
      color: Color(0xFFE11D48),
      aliases: ['fashion', 'moda', 'ropa', 'clothes', 'shoes', 'zapatos'],
    ),
    HomeCategory(
      key: 'electronics',
      labelKey: 'categories.electronics',
      query: 'electronics tecnologia gadgets',
      icon: Icons.devices_rounded,
      color: Color(0xFF2563EB),
      aliases: ['electronics', 'electronica', 'electrónica', 'tech', 'gadgets'],
    ),
    HomeCategory(
      key: 'coches',
      labelKey: 'categories.cars',
      query: 'cars coche auto car accessories',
      icon: Icons.directions_car_filled_rounded,
      color: Color(0xFF111827),
      aliases: [
        'cars',
        'car',
        'coche',
        'coches',
        'auto',
        'automovil',
        'automóvil',
        'vehicle',
        'automotive',
      ],
    ),
    HomeCategory(
      key: 'casa y jardín',
      labelKey: 'categories.home',
      query: 'home casa hogar furniture',
      icon: Icons.home_rounded,
      color: Color(0xFF0F766E),
      aliases: [
        'home',
        'casa',
        'casa y jardín',
        'casa y jardin',
        'jardín',
        'jardin',
        'hogar',
        'furniture',
        'muebles',
      ],
    ),
    HomeCategory(
      key: 'beauty',
      labelKey: 'categories.beauty',
      query: 'beauty belleza skincare perfume',
      icon: Icons.spa_rounded,
      color: Color(0xFF9F1239),
      aliases: [
        'beauty',
        'belleza',
        'skincare',
        'makeup',
        'perfume',
        'cosmetic',
      ],
    ),
    HomeCategory(
      key: 'sports',
      labelKey: 'categories.sports',
      query: 'sports deporte fitness',
      icon: Icons.sports_soccer_rounded,
      color: Color(0xFF16A34A),
      aliases: ['sports', 'sport', 'deporte', 'fitness', 'gym'],
    ),
    HomeCategory(
      key: 'kids',
      labelKey: 'categories.kids',
      query: 'kids niños juguetes baby',
      icon: Icons.child_care_rounded,
      color: Color(0xFF00675C),
      aliases: [
        'kids',
        'niños',
        'ninos',
        'baby',
        'bebé',
        'bebe',
        'toys',
        'juguetes',
      ],
    ),
    HomeCategory(
      key: 'gaming',
      labelKey: 'categories.gaming',
      query: 'gaming playstation xbox pc gamer',
      icon: Icons.sports_esports_rounded,
      color: Color(0xFF004E46),
      aliases: ['gaming', 'gamer', 'playstation', 'xbox', 'nintendo', 'game'],
    ),
    HomeCategory(
      key: 'food',
      labelKey: 'categories.food',
      query: 'food comida supermercado',
      icon: Icons.restaurant_rounded,
      color: Color(0xFF047857),
      aliases: ['food', 'comida', 'restaurant', 'restaurante', 'supermarket'],
    ),
    HomeCategory(
      key: 'supermarket',
      labelKey: 'categories.supermarket',
      query: 'supermarket supermercado grocery',
      icon: Icons.shopping_cart_rounded,
      color: Color(0xFF059669),
      aliases: ['supermarket', 'supermercado', 'grocery', 'mercado'],
    ),
    HomeCategory(
      key: 'pharmacy',
      labelKey: 'categories.pharmacy',
      query: 'pharmacy farmacia health',
      icon: Icons.local_pharmacy_rounded,
      color: Color(0xFF0891B2),
      aliases: ['pharmacy', 'farmacia', 'health', 'salud'],
    ),
    HomeCategory(
      key: 'travel',
      labelKey: 'categories.travel',
      query: 'travel viajes hotel flight',
      icon: Icons.flight_takeoff_rounded,
      color: Color(0xFF0F766E),
      aliases: ['travel', 'viajes', 'hotel', 'flight', 'vuelo'],
    ),
    HomeCategory(
      key: 'tools',
      labelKey: 'categories.tools',
      query: 'tools herramientas bricolaje',
      icon: Icons.construction_rounded,
      color: Color(0xFF115E59),
      aliases: ['tools', 'herramientas', 'bricolaje', 'construction'],
    ),
    HomeCategory(
      key: 'phones',
      labelKey: 'categories.phones',
      query: 'phones mobile smartphone iphone samsung',
      icon: Icons.phone_iphone_rounded,
      color: Color(0xFF0284C7),
      aliases: ['phone', 'phones', 'mobile', 'smartphone', 'iphone', 'samsung'],
    ),
    HomeCategory(
      key: 'computers',
      labelKey: 'categories.computers',
      query: 'computers laptop pc portátil',
      icon: Icons.laptop_mac_rounded,
      color: Color(0xFF155E75),
      aliases: [
        'computer',
        'computers',
        'laptop',
        'pc',
        'portatil',
        'portátil',
      ],
    ),
    HomeCategory(
      key: 'pets',
      labelKey: 'categories.pets',
      query: 'pets mascotas animals',
      icon: Icons.pets_rounded,
      color: Color(0xFF0E7490),
      aliases: ['pets', 'mascotas', 'pet', 'dog', 'cat', 'perro', 'gato'],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final text = AppThemeColors.text(context);
    final surface = AppThemeColors.surface(context);
    final border = AppThemeColors.border(context);
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.only(right: 16),
        itemCount: _categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = _categories[index];
          return GestureDetector(
            onTap: () => onCategoryTap(category),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: border),
              ),
              child: Text(
                category.labelKey.tr(),
                style: TextStyle(
                  color: text,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CashbackBanner extends StatelessWidget {
  final VoidCallback onTap;

  const _CashbackBanner({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = AppThemeColors.isDark(context);
    final text = AppThemeColors.text(context);
    final muted = AppThemeColors.muted(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark
              ? AppColors.brand.withValues(alpha: 0.14)
              : AppColors.brandSoft,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppColors.brand.withValues(alpha: isDark ? 0.35 : 0.16),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                gradient: AppColors.orangeGradient,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(
                Icons.confirmation_num_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
            SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'home.extraSavingsTitle'.tr(),
                    style: TextStyle(
                      color: text,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      height: 1.3,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    'home.extraSavingsSubtitle'.tr(),
                    style: TextStyle(
                      color: muted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                gradient: AppColors.orangeGradient,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'home.extraSavingsAction'.tr(),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  height: 1.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String action;
  final VoidCallback onTap;

  const _SectionHeader({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.action,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final text = AppThemeColors.text(context);
    return Row(
      children: [
        Icon(icon, color: iconColor, size: 20),
        SizedBox(width: 7),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: text,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            padding: EdgeInsets.symmetric(horizontal: 8),
            minimumSize: Size(0, 34),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                action,
                style: TextStyle(
                  color: AppColors.brand,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(width: 2),
              Icon(Icons.chevron_right_rounded, color: iconColor, size: 16),
            ],
          ),
        ),
      ],
    );
  }
}

int _columnsFor(double width) {
  if (width >= 1000) return 4;
  if (width >= 700) return 3;
  return 2;
}

class _ProductGrid extends StatelessWidget {
  final List<Product> products;
  final dynamic userPosition;
  final ValueChanged<Product> onProductTap;

  const _ProductGrid({
    required this.products,
    required this.userPosition,
    required this.onProductTap,
  });

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      itemCount: products.length,
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: _columnsFor(MediaQuery.sizeOf(context).width),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        mainAxisExtent:
            223 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.5),
      ),
      itemBuilder: (context, index) {
        final product = products[index];
        return ProductGridCard(
          product: product,
          userPosition: userPosition,
          dense: true,
          onTap: () => onProductTap(product),
        );
      },
    );
  }
}

class _LoadingGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 0.56,
      children: [
        _LoadingCard(),
        _LoadingCard(),
        _LoadingCard(),
        _LoadingCard(),
      ],
    );
  }
}

class _LoadingCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppThemeColors.surface(context),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppThemeColors.border(context)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: SkeletonBox(radius: 16)),
          SizedBox(height: 10),
          SkeletonBox(width: 110, height: 12),
          SizedBox(height: 8),
          SkeletonBox(width: 64, height: 12),
        ],
      ),
    );
  }
}

class _CatalogEmpty extends StatelessWidget {
  final VoidCallback onSearch;

  const _CatalogEmpty({required this.onSearch});

  @override
  Widget build(BuildContext context) {
    final text = AppThemeColors.text(context);
    final muted = AppThemeColors.muted(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.brandSoft,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.local_offer_outlined,
              color: AppColors.brand,
              size: 32,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'home.emptyTitle'.tr(),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: text,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'home.emptyBody'.tr(),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: muted,
              fontSize: 14,
              height: 1.4,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 16),
          AlvenookCta(
            onPressed: onSearch,
            child: Text('home.searchAction'.tr()),
          ),
        ],
      ),
    );
  }
}

class _OfferHighlight extends StatelessWidget {
  final Product product;
  final VoidCallback onTap;

  const _OfferHighlight({required this.product, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final text = AppThemeColors.text(context);
    final muted = AppThemeColors.muted(context);
    final surface = AppThemeColors.surface(context);
    final border = AppThemeColors.border(context);
    final hasDiscount = product.showsDiscount;
    final price = product.newPrice > 0
        ? PriceUtils.formatListed(
            product.newPrice,
            product.currency,
            languageCode: context.locale.languageCode,
            monthly: product.isMonthlyPrice,
            monthlySuffix: 'price.perMonth'.tr(),
          )
        : 'productTrust.priceNeedsReviewShort'.tr();

    return Material(
      color: surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 88,
                  height: 88,
                  child: product.image.isEmpty
                      ? ColoredBox(
                          color: AppThemeColors.surfaceSoft(context),
                          child: Icon(Icons.image_outlined, color: muted),
                        )
                      : CachedNetworkImage(
                          imageUrl: ImageUtils.secureImageUrl(product.image),
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) => ColoredBox(
                            color: AppThemeColors.surfaceSoft(context),
                            child: Icon(Icons.image_outlined, color: muted),
                          ),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'home.dealOfDay'.tr(),
                      style: const TextStyle(
                        color: AppColors.brand,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: text,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                        letterSpacing: -0.3,
                      ),
                    ),
                    if (product.store.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        product.store,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Flexible(
                          child: Directionality(
                            textDirection: ui.TextDirection.ltr,
                            child: Text(
                              price,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: text,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        if (hasDiscount) ...[
                          const SizedBox(width: 6),
                          AlvenookDiscountBadge('-${product.discount}%'),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
