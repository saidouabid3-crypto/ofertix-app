import 'dart:async';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:geolocator/geolocator.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/price_utils.dart';
import '../models/ai_deal_brain_result.dart';
import '../models/product.dart';
import '../providers/watchlist_provider.dart';
import '../services/auth_service.dart';
import '../services/card_verdict_cache.dart';
import '../services/favorite_service.dart';
import 'alvenook_brand.dart';
import 'product_ai_badge.dart';

class ProductGridCard extends StatefulWidget {
  final Product product;
  final bool isFavorite;
  final VoidCallback? onFavorite;
  final VoidCallback onTap;
  final Position? userPosition;

  const ProductGridCard({
    super.key,
    required this.product,
    this.isFavorite = false,
    this.onFavorite,
    required this.onTap,
    this.userPosition,
  });

  @override
  State<ProductGridCard> createState() => _ProductGridCardState();
}

class _ProductGridCardState extends State<ProductGridCard> {
  final FavoriteService favoriteService = FavoriteService.instance;

  bool isFavorite = false;
  bool favoriteLoading = false;
  bool _isWatching = false;
  bool _watchLoading = false;
  AiDealBrainResult? _aiResult;

  // Visibility-based activation state.
  bool _visibilityTriggered = false;
  Timer? _debounceTimer;

  Product get product => widget.product;

  @override
  void initState() {
    super.initState();
    isFavorite = widget.isFavorite;
    loadFavorite();
    _syncWatchState();
    // Show badge instantly if result is already in cache — no network needed.
    final cached = CardVerdictCache.instance.cached(product.id);
    if (cached != null) {
      _aiResult = cached;
      _visibilityTriggered = true;
    }
  }

  @override
  void didUpdateWidget(covariant ProductGridCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.product.id != widget.product.id) {
      isFavorite = widget.isFavorite;
      loadFavorite();
      _isWatching = false;
      _watchLoading = false;
      _syncWatchState();
      _aiResult = null;
      _visibilityTriggered = false;
      _debounceTimer?.cancel();
      // Restore from cache immediately if the new product is already cached.
      final cached = CardVerdictCache.instance.cached(product.id);
      if (cached != null) {
        _aiResult = cached;
        _visibilityTriggered = true;
      }
    }
  }

  void _syncWatchState() {
    final provider = Provider.of<WatchlistProvider>(context, listen: false);
    // Reflect current in-memory state immediately (no rebuild needed yet).
    _isWatching = provider.isWatching(product.id);
    // Ensure the provider has loaded from Firestore, then re-sync.
    provider.ensureLoaded().then((_) {
      if (!mounted) return;
      final watching = provider.isWatching(product.id);
      if (watching != _isWatching) setState(() => _isWatching = watching);
    });
  }

  Future<void> _toggleWatch() async {
    if (_watchLoading) return;
    final wasWatching = _isWatching;
    setState(() => _watchLoading = true);
    final provider = Provider.of<WatchlistProvider>(context, listen: false);
    final isGuest = !AuthService.instance.isLoggedIn;
    final nowWatching = await provider.toggleWatch(product);
    if (!mounted) return;
    setState(() {
      _isWatching = nowWatching;
      _watchLoading = false;
    });
    if (!mounted) return;

    String msg;
    if (isGuest) {
      // Guest: item saved to local device storage.
      msg = nowWatching
          ? 'watchlist.guestSaved'.tr()
          : 'product.watchlist.removed'.tr();
    } else if (!wasWatching && !nowWatching) {
      // Auth user tried to save but write failed.
      msg = 'common.saveFailed'.tr();
    } else {
      msg = nowWatching
          ? 'product.watchlist.added'.tr()
          : 'product.watchlist.removed'.tr();
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  /// Called when the card enters the viewport at ≥35 % visibility.
  /// Debounced so fast scrolling does not fire a network request.
  void _onVisible() {
    if (_visibilityTriggered) return;
    if (CardVerdictCache.instance.isDisabled) return;

    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      _visibilityTriggered = true;
      _loadAiBadge();
    });
  }

  Future<void> _loadAiBadge() async {
    final cached = CardVerdictCache.instance.cached(product.id);
    if (cached != null) {
      if (mounted) setState(() => _aiResult = cached);
      return;
    }
    final result = await CardVerdictCache.instance.getOrFetch(product);
    if (!mounted) return;
    if (result != null) setState(() => _aiResult = result);
  }

  Future<void> loadFavorite() async {
    final saved = await favoriteService.isFavorite(product.id);
    if (!mounted) return;
    setState(() => isFavorite = saved);
  }

  Future<void> toggleFavorite() async {
    if (favoriteLoading) return;

    setState(() => favoriteLoading = true);

    final saved = await favoriteService.toggleFavorite(product);

    if (!mounted) return;

    setState(() {
      isFavorite = saved;
      favoriteLoading = false;
    });

    widget.onFavorite?.call();
  }

  bool get hasDiscount =>
      product.discount > 0 && product.oldPrice > product.newPrice;

  String get sourceLabel {
    if (product.isOnline) return product.isGlobal ? 'Global' : 'Online';
    return 'Local';
  }

  String get storeLabel {
    final value = product.store.trim();
    if (value.isEmpty) return '';
    return value.toUpperCase();
  }

  String get verdictLabel {
    if (!product.hasApiVerdict) return '';
    switch (product.aiVerdict.trim().toLowerCase()) {
      case 'buy_now':
        return 'dealVerdict.buyNow'.tr();
      case 'safe_deal':
        return 'dealVerdict.goodSignals'.tr();
      case 'risky':
        return 'dealVerdict.needsChecking'.tr();
      case 'avoid':
        return 'dealVerdict.avoid'.tr();
      default:
        return '';
    }
  }

  String _money(BuildContext context, double price, {bool monthly = false}) {
    return PriceUtils.formatPrice(
      price,
      product.currency,
      languageCode: context.locale.languageCode,
      monthly: monthly,
      monthlySuffix: 'price.perMonth'.tr(),
    );
  }

  Color get verdictColor {
    switch (product.aiVerdict) {
      case 'buy_now':
        return AppColors.green;
      case 'safe_deal':
        return AppColors.primary;
      case 'risky':
      case 'avoid':
        return AppColors.redOrange;
      default:
        return AppColors.orange;
    }
  }

  String? get distanceLabel {
    if (product.isOnline) return null;
    if (widget.userPosition == null) return null;
    if (product.lat == 0.0 || product.lng == 0.0) return null;

    final meters = Geolocator.distanceBetween(
      widget.userPosition!.latitude,
      widget.userPosition!.longitude,
      product.lat,
      product.lng,
    );

    if (meters < 1000) return '${meters.round()} m';
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final card = AppThemeColors.surface(context);
    final text = AppThemeColors.text(context);
    final muted = AppThemeColors.muted(context);
    final border = AppThemeColors.border(context);
    final imageFallback = isDark ? AppColors.card2 : const Color(0xFFF3F5F7);

    return VisibilityDetector(
      key: ValueKey('ai-badge-${product.id}'),
      onVisibilityChanged: (info) {
        if (info.visibleFraction >= 0.35) _onVisible();
      },
      child:
          GestureDetector(
                onTap: widget.onTap,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final compact = constraints.maxWidth <= 155;
                    final imageHeight = compact ? 120.0 : 136.0;

                    return Container(
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: card,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: border),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(
                              alpha: isDark ? 0.24 : 0.045,
                            ),
                            blurRadius: 14,
                            offset: const Offset(0, 7),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            height: imageHeight,
                            width: double.infinity,
                            child: Stack(
                              children: [
                                Positioned.fill(
                                  child: product.image.trim().isEmpty
                                      ? ColoredBox(
                                          color: imageFallback,
                                          child: Icon(
                                            Icons.image_outlined,
                                            color: muted,
                                            size: 30,
                                          ),
                                        )
                                      : CachedNetworkImage(
                                    imageUrl: product.image,
                                    fit: BoxFit.cover,
                                    placeholder: (_, __) => Container(
                                      color: imageFallback,
                                      child: const Center(
                                        child: SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            color: AppColors.brand,
                                            strokeWidth: 2,
                                          ),
                                        ),
                                      ),
                                    ),
                                    errorWidget: (_, __, ___) => Container(
                                      color: imageFallback,
                                      child: Icon(
                                        Icons.image_not_supported_rounded,
                                        color: muted,
                                        size: 30,
                                      ),
                                    ),
                                  ),
                                ),

                                Positioned.fill(
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.black.withValues(alpha: 0.02),
                                          Colors.black.withValues(alpha: 0.14),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),

                                if (hasDiscount)
                                  Positioned(
                                    top: 8,
                                    left: 8,
                                    child: Directionality(
                                      textDirection: ui.TextDirection.ltr,
                                      child: AlvenookDiscountBadge(
                                        '-${product.discount}%',
                                      ),
                                    ),
                                  ),

                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: Column(
                                    children: [
                                      // Favorite heart
                                      GestureDetector(
                                        onTap: toggleFavorite,
                                        child: Container(
                                          width: 31,
                                          height: 31,
                                          decoration: BoxDecoration(
                                            color: Colors.black.withValues(
                                              alpha: 0.35,
                                            ),
                                            shape: BoxShape.circle,
                                          ),
                                          child: favoriteLoading
                                              ? const Padding(
                                                  padding: EdgeInsets.all(9),
                                                  child:
                                                      CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                        color: Colors.white,
                                                      ),
                                                )
                                              : Icon(
                                                  isFavorite
                                                      ? Icons.favorite_rounded
                                                      : Icons
                                                            .favorite_border_rounded,
                                                  color: isFavorite
                                                      ? AppColors.red
                                                      : Colors.white,
                                                  size: 18,
                                                ),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      // Watchlist bookmark
                                      GestureDetector(
                                        onTap: _toggleWatch,
                                        child: Container(
                                          width: 31,
                                          height: 31,
                                          decoration: BoxDecoration(
                                            color: Colors.black.withValues(
                                              alpha: 0.35,
                                            ),
                                            shape: BoxShape.circle,
                                          ),
                                          child: _watchLoading
                                              ? const Padding(
                                                  padding: EdgeInsets.all(9),
                                                  child:
                                                      CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                        color: Colors.white,
                                                      ),
                                                )
                                              : Icon(
                                                  _isWatching
                                                      ? Icons.bookmark_rounded
                                                      : Icons
                                                            .bookmark_border_rounded,
                                                  color: _isWatching
                                                      ? AppColors.orange
                                                      : Colors.white,
                                                  size: 18,
                                                ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // source pill removed — added clutter without value
                                if (_aiResult != null)
                                  Positioned(
                                    right: 7,
                                    bottom: 7,
                                    child: ProductAIBadge(result: _aiResult),
                                  ),
                              ],
                            ),
                          ),

                          Expanded(
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(
                                compact ? 9 : 10,
                                8,
                                compact ? 9 : 10,
                                9,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (verdictLabel.isNotEmpty) ...[
                                    _SoftPill(
                                      text: verdictLabel,
                                      icon: Icons.auto_awesome_rounded,
                                      color: verdictColor,
                                    ),
                                    const SizedBox(height: 6),
                                  ],

                                  Text(
                                    product.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: text,
                                      fontSize: 13,
                                      height: 1.25,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: -0.2,
                                    ),
                                  ),

                                  const SizedBox(height: 5),

                                  Text(
                                    storeLabel,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: muted,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      letterSpacing: 0,
                                    ),
                                  ),

                                  const SizedBox(height: 3),

                                  Text(
                                    product.reviewCount > 0 ||
                                            product.soldCount > 0
                                        ? 'product.cardMeta'.tr(
                                            namedArgs: {
                                              'reviews': product.reviewLabel,
                                              'sold': product.soldLabel,
                                            },
                                          )
                                        : product.priceLabel.tr(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: muted,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),

                                  const Spacer(),

                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Expanded(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: product.newPrice > 0
                                              ? Text(
                                                  _money(
                                                    context,
                                                    product.newPrice,
                                                    monthly:
                                                        product.isMonthlyPrice,
                                                  ),
                                                  maxLines: 1,
                                                  style: TextStyle(
                                                    color: text,
                                                    fontSize: 16,
                                                    height: 1,
                                                    fontWeight: FontWeight.w800,
                                                    letterSpacing: -0.7,
                                                  ),
                                                )
                                              : Text(
                                                  'productTrust.priceNeedsReviewShort'
                                                      .tr(),
                                                  maxLines: 1,
                                                  style: TextStyle(
                                                    color: const Color(
                                                      0xFFFF9800,
                                                    ),
                                                    fontSize: compact
                                                        ? 11
                                                        : 11.5,
                                                    height: 1,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                        ),
                                      ),
                                      if (hasDiscount) ...[
                                        const SizedBox(width: 5),
                                        Flexible(
                                          child: Text(
                                            _money(context, product.oldPrice),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: muted,
                                              fontSize: 9.5,
                                              height: 1.1,
                                              fontWeight: FontWeight.w800,
                                              decoration:
                                                  TextDecoration.lineThrough,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              )
              .animate()
              .fade(duration: 160.ms)
              .slideY(
                begin: 0.02,
                end: 0,
                duration: 160.ms,
                curve: Curves.easeOut,
              ),
    );
  }
}

class _SoftPill extends StatelessWidget {
  final String text;
  final IconData icon;
  final Color color;

  const _SoftPill({
    required this.text,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.11),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 12),
            const SizedBox(width: 4),
            Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11,
                height: 1.1,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
    );
  }
}
