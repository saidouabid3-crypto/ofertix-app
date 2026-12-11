import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:geolocator/geolocator.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/image_utils.dart';
import '../core/utils/price_utils.dart';
import '../models/product.dart';
import '../providers/watchlist_provider.dart';
import '../services/auth_service.dart';
import '../services/favorite_service.dart';
import 'alvenook_brand.dart';

class ProductGridCard extends StatefulWidget {
  final Product product;
  final bool isFavorite;
  final VoidCallback? onFavorite;
  final VoidCallback onTap;
  final Position? userPosition;
  final bool dense;

  const ProductGridCard({
    super.key,
    required this.product,
    this.isFavorite = false,
    this.onFavorite,
    required this.onTap,
    this.userPosition,
    this.dense = false,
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

  Product get product => widget.product;

  @override
  void initState() {
    super.initState();
    isFavorite = widget.isFavorite;
    try {
      loadFavorite();
      _syncWatchState();
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'product card',
          context: ErrorDescription('while preparing a product card'),
        ),
      );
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

  bool get hasDiscount => product.showsDiscount;

  String get sourceLabel {
    if (product.isOnline) return product.isGlobal ? 'Global' : 'Online';
    return 'Local';
  }

  String get storeLabel {
    final value = product.store.trim();
    if (value.isEmpty) return '';
    return value.toUpperCase();
  }

  String _money(
    BuildContext context,
    double price,
    String currency, {
    bool monthly = false,
  }) {
    return PriceUtils.formatListed(
      price,
      currency,
      languageCode: context.locale.languageCode,
      monthly: monthly,
      monthlySuffix: 'price.perMonth'.tr(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final card = AppThemeColors.surface(context);
    final text = AppThemeColors.text(context);
    final muted = AppThemeColors.muted(context);
    final border = AppThemeColors.border(context);
    final imageFallback = isDark ? AppColors.card2 : const Color(0xFFF3F5F7);

    return GestureDetector(
                onTap: widget.onTap,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final compact = constraints.maxWidth <= 155;
                    final imageHeight = widget.dense ? 108.0 : (compact ? 120.0 : 136.0);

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
                                    imageUrl: ImageUtils.secureImageUrl(
                                      product.image,
                                    ),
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
                                  Text(
                                    product.name,
                                    maxLines: widget.dense ? 2 : 1,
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
                                        : product.priceLabel.isEmpty
                                        ? ''
                                        : product.priceLabel.tr(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: muted,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),

                                  const SizedBox(height: 8),

                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Expanded(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: AlignmentDirectional.centerStart,
                                          child: product.newPrice > 0
                                              ? Directionality(
                                                  textDirection:
                                                      ui.TextDirection.ltr,
                                                  child: Text(
                                                    _money(
                                                      context,
                                                      product.newPrice,
                                                      product.currency,
                                                      monthly: product
                                                          .isMonthlyPrice,
                                                    ),
                                                    maxLines: 1,
                                                    style: TextStyle(
                                                      color: text,
                                                      fontSize: 16,
                                                      height: 1,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                    ),
                                                  ),
                                                )
                                              : Text(
                                                  'productTrust.priceNeedsReviewShort'
                                                      .tr(),
                                                  maxLines: 1,
                                                  style: TextStyle(
                                                    color: const Color(
                                                      0xFF00675C,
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
                                            _money(
                                              context,
                                              product.oldPrice,
                                              product.compareAtCurrency.isEmpty
                                                  ? product.currency
                                                  : product.compareAtCurrency,
                                            ),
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
              );
  }
}
