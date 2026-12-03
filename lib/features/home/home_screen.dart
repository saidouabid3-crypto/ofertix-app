import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../core/config/store_flags.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/price_utils.dart';
import '../../models/product.dart';
import '../../models/ofertix_ad_model.dart';
import '../../services/home_feed_service.dart';
import '../../widgets/daily_ai_hunt_section.dart';
import '../../core/errors/user_facing_error.dart';
import '../../widgets/load_error_view.dart';
import '../../widgets/skeleton_box.dart';
import '../../widgets/product_grid_card.dart';
import '../../widgets/ofertix_ad_slot.dart';
import '../product_details/product_details_screen.dart';
import '../search/search_screen.dart';
import 'home_provider.dart';

class HomeSurfaceVisibility {
  HomeSurfaceVisibility._();

  static const bool showTopCategoryRail = true;
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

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

  void openCategory(HomeCategory category, List<Product> products) {
    final categoryProducts = products.where(category.matches).toList();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SearchScreen(
          initialCategory: category.key,
          initialCategoryLabel: category.labelKey.tr(),
          initialQuery: category.query,
          initialResults: categoryProducts,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<HomeProvider>(
      create: (_) => HomeProvider()..initialize(),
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
                color: AppColors.orange,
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
                          _Header(
                            onAlerts: () =>
                                Navigator.pushNamed(context, '/notifications'),
                            onProfile: () =>
                                Navigator.pushNamed(context, '/profile'),
                          ),
                          SizedBox(height: 14),

                          _CleanSearchBar(
                            controller: searchController,
                            onTap: openSearch,
                            onSubmitted: (_) => openSearch(),
                            onPhotoSearch: () => Navigator.pushNamed(
                              context,
                              AppRoutes.visualSearch,
                            ),
                          ),

                          if (!provider.isLoading &&
                              provider.errorMessage != null) ...[
                            const SizedBox(height: 14),
                            LoadErrorView(
                              message: _homeMessage(
                                products.isEmpty
                                    ? provider.errorMessage!
                                    : 'home.feedStale',
                              ),
                              retryLabel: 'home.retry'.tr(),
                              onRetry: () =>
                                  provider.initialize(isRefresh: true),
                            ),
                          ],

                          if (HomeSurfaceVisibility.showTopCategoryRail) ...[
                            const SizedBox(height: 12),
                            _CategoryCirclesRow(
                              onCategoryTap: (category) =>
                                  openCategory(category, products),
                            ),
                          ],

                          if (provider.isLoading && products.isEmpty) ...[
                            const SizedBox(height: 20),
                            _LoadingGrid(),
                          ] else if (products.isEmpty) ...[
                            const SizedBox(height: 36),
                            _CatalogEmpty(onSearch: openSearch),
                          ] else ...[
                            if (hotProducts.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              _OfferHighlight(
                                product: hotProducts.first,
                                onTap: () => openProduct(hotProducts.first),
                              ),
                            ],
                            const SizedBox(height: 20),
                            _SectionHeader(
                              icon: Icons.local_fire_department_rounded,
                              iconColor: AppColors.brand,
                              title: 'home.hotDeals'.tr(),
                              action: 'common.viewAll'.tr(),
                              onTap: () =>
                                  Navigator.pushNamed(context, '/deals'),
                            ),
                            const SizedBox(height: 10),
                            hotProducts.isEmpty
                                ? _EmptyBox(text: 'home.noHotDeals'.tr())
                                : _ProductGrid(
                                    products: hotProducts.take(4).toList(),
                                    userPosition: provider.userPosition,
                                    onProductTap: openProduct,
                                  ),
                            const SizedBox(height: 16),
                            OfertixAdSlot(
                              placement: OfertixAdPlacement.homeTop,
                              fallback: _AdSlot(),
                            ),
                            if (StoreFlags.showExperimental) ...[
                              const SizedBox(height: 16),
                              _CashbackBanner(
                                onTap: () => Navigator.pushNamed(
                                  context,
                                  '/cashback',
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            const DailyAiHuntSection(),
                            if (provider.forYouToday.isNotEmpty) ...[
                              const SizedBox(height: 20),
                              _SectionHeader(
                                icon: Icons.auto_awesome_rounded,
                                iconColor: AppColors.brand,
                                title: 'home.discovery.forYouToday'.tr(),
                                action: 'common.viewAll'.tr(),
                                onTap: () =>
                                    Navigator.pushNamed(context, '/deals'),
                              ),
                              const SizedBox(height: 8),
                              _ProductGrid(
                                products: provider.forYouToday.take(4).toList(),
                                userPosition: provider.userPosition,
                                onProductTap: openProduct,
                              ),
                            ],
                            if (onlineProducts.isNotEmpty) ...[
                              const SizedBox(height: 20),
                              _SectionHeader(
                                icon: Icons.public_rounded,
                                iconColor: AppColors.brand,
                                title: 'home.globalOnline'.tr(),
                                action: 'common.viewAll'.tr(),
                                onTap: openSearch,
                              ),
                              const SizedBox(height: 10),
                              _ProductGrid(
                                products: onlineProducts.take(4).toList(),
                                userPosition: provider.userPosition,
                                onProductTap: openProduct,
                              ),
                            ],
                            if (trendingProducts.isNotEmpty) ...[
                              const SizedBox(height: 20),
                              _SectionHeader(
                                icon: Icons.trending_up_rounded,
                                iconColor: AppColors.brand,
                                title: 'home.trending'.tr(),
                                action: 'common.explore'.tr(),
                                onTap: () =>
                                    Navigator.pushNamed(context, '/trending'),
                              ),
                              const SizedBox(height: 10),
                              _ProductGrid(
                                products: trendingProducts,
                                userPosition: provider.userPosition,
                                onProductTap: openProduct,
                              ),
                            ],
                          ],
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
    final muted = AppThemeColors.muted(context);
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.brand,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Text(
            'O',
            style: TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ofertix',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: text,
                  fontSize: 18,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              SizedBox(height: 3),
              Text(
                'home.tagline'.tr(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        _HeaderIconButton(
          icon: Icons.notifications_none_rounded,
          onTap: onAlerts,
          showDot: true,
        ),
        SizedBox(width: 9),
        IconButton(
          onPressed: onProfile,
          tooltip: 'common.profile'.tr(),
          icon: Icon(Icons.person_outline_rounded, color: text),
        ),
      ],
    );
  }
}

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final bool showDot;

  const _HeaderIconButton({
    required this.icon,
    required this.onTap,
    this.showDot = false,
  });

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
          if (showDot)
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: AppColors.orange,
                  shape: BoxShape.circle,
                  border: Border.all(color: surface, width: 1.5),
                ),
              ),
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
          Icon(Icons.search_rounded, color: muted, size: 22),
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
            tooltip: 'Search by photo',
            onPressed: onPhotoSearch,
            icon: Icon(Icons.photo_camera_outlined, color: AppThemeColors.text(context)),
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
      key: 'cars',
      labelKey: 'categories.cars',
      query: 'cars coche auto car accessories',
      icon: Icons.directions_car_filled_rounded,
      color: Color(0xFF111827),
      aliases: [
        'cars',
        'car',
        'coche',
        'auto',
        'automovil',
        'automóvil',
        'vehicle',
      ],
    ),
    HomeCategory(
      key: 'home',
      labelKey: 'categories.home',
      query: 'home casa hogar furniture',
      icon: Icons.home_rounded,
      color: Color(0xFFF97316),
      aliases: ['home', 'casa', 'hogar', 'furniture', 'muebles'],
    ),
    HomeCategory(
      key: 'beauty',
      labelKey: 'categories.beauty',
      query: 'beauty belleza skincare perfume',
      icon: Icons.spa_rounded,
      color: Color(0xFFDB2777),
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
      color: Color(0xFF7C3AED),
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
      color: Color(0xFF9333EA),
      aliases: ['gaming', 'gamer', 'playstation', 'xbox', 'nintendo', 'game'],
    ),
    HomeCategory(
      key: 'food',
      labelKey: 'categories.food',
      query: 'food comida supermercado',
      icon: Icons.restaurant_rounded,
      color: Color(0xFFEA580C),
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
      color: Color(0xFFB45309),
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
      color: Color(0xFF4F46E5),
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
      color: Color(0xFFCA8A04),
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
              ? AppColors.orange.withValues(alpha: 0.10)
              : const Color(0xFFFFF8F0),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: AppColors.orange.withValues(alpha: isDark ? 0.28 : 0.22),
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
              padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Color(0xFF1E2022),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                'home.extraSavingsAction'.tr(),
                textAlign: TextAlign.center,
                style: TextStyle(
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

// ============================================================
// ✅ WIDGETS الأخرى
// ============================================================

class _AdSlot extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final muted = AppThemeColors.muted(context);
    return Container(
      height: 44,
      padding: EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: AppThemeColors.surfaceSoft(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppThemeColors.border(context)),
      ),
      child: Row(
        children: [
          Text(
            'common.sponsored'.tr().toUpperCase(),
            style: TextStyle(
              color: muted,
              fontSize: 9,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.7,
            ),
          ),
          Spacer(),
          Text(
            'home.yourAdHere'.tr(),
            style: TextStyle(
              color: muted,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          SizedBox(width: 6),
          Icon(Icons.open_in_new_rounded, color: muted, size: 14),
        ],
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
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.64,
      ),
      itemBuilder: (context, index) {
        final product = products[index];
        return ProductGridCard(
          product: product,
          userPosition: userPosition,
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

class _EmptyBox extends StatelessWidget {
  final String text;

  const _EmptyBox({required this.text});

  @override
  Widget build(BuildContext context) {
    final muted = AppThemeColors.muted(context);
    return Container(
      height: 70,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppThemeColors.surface(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppThemeColors.border(context)),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: muted,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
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
    final surface = AppThemeColors.surface(context);
    final border = AppThemeColors.border(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: border),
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
          OutlinedButton(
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
    final hasDiscount =
        product.discount > 0 && product.oldPrice > product.newPrice;
    final price = product.newPrice > 0
        ? PriceUtils.formatPrice(product.newPrice, product.currency)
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
                          imageUrl: product.image,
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
                          child: Text(
                            price,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: text,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                            ),
                          ),
                        ),
                        if (hasDiscount) ...[
                          const SizedBox(width: 6),
                          Text(
                            '-${product.discount}%',
                            style: const TextStyle(
                              color: AppColors.brand,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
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
