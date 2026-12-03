import 'dart:async';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/errors/app_exception.dart';
import '../../core/theme/app_theme.dart';
import '../../models/marketplace_item.dart';
import '../../services/country_service.dart';
import '../../services/marketplace_service.dart';
import 'marketplace_item_detail_screen.dart';
import 'marketplace_listing_form_screen.dart';
import 'marketplace_messages_screen.dart';
import 'marketplace_my_listings_screen.dart';

// ─── Batch 16B: Marketplace Home Pro ─────────────────────────────────────────

class MarketplaceHomeScreen extends StatefulWidget {
  const MarketplaceHomeScreen({super.key});

  @visibleForTesting
  static bool homeEligibleItem(MarketplaceItem item) {
    const publicStatuses = {'active', 'approved', 'published'};
    const blockedStatuses = {
      'archived',
      'blocked',
      'deleted',
      'hidden',
      'pending',
      'rejected',
      'review',
      'sold',
      'under_review',
    };
    final status = item.status.trim().toLowerCase();
    return item.isActive &&
        publicStatuses.contains(status) &&
        !blockedStatuses.contains(status);
  }

  @visibleForTesting
  static List<MarketplaceItem> visibleItemsForHome({
    required List<MarketplaceItem> items,
    required String selectedCategory,
    required String searchQuery,
  }) {
    var result = items.where(homeEligibleItem).toList(growable: false);
    if (selectedCategory != 'all') {
      result = result
          .where((item) => item.categoryKey == selectedCategory)
          .toList(growable: false);
    }
    final q = searchQuery.trim().toLowerCase();
    if (q.isNotEmpty) {
      result = result
          .where((item) {
            return item.title.toLowerCase().contains(q) ||
                item.description.toLowerCase().contains(q) ||
                item.city.toLowerCase().contains(q) ||
                item.sellerName.toLowerCase().contains(q);
          })
          .toList(growable: false);
    }
    return result;
  }

  @override
  State<MarketplaceHomeScreen> createState() => _MarketplaceHomeScreenState();
}

class _MarketplaceHomeScreenState extends State<MarketplaceHomeScreen> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  // Data state
  List<MarketplaceItem> _allItems = [];
  bool _loading = false;
  bool _hasError = false;
  bool _isQuotaError = false;

  // Filter state
  String _searchQuery = '';
  String _selectedCategory = 'all';

  // Category keys — backend-supported (matches sell16.category.* keys)
  static const _categoryKeys = [
    'all',
    'electronics',
    'fashion',
    'home',
    'sports',
    'beauty',
    'toys',
    'books',
    'automotive',
    'other',
  ];

  @override
  void initState() {
    super.initState();
    if (kDebugMode) {
      debugPrint('[Marketplace16B-A] MarketplaceHomeScreen mounted');
    }
    _fetch(reason: 'initial');
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  // ─── Data loading ─────────────────────────────────────────────────────────

  Future<void> _fetch({String reason = 'refresh'}) async {
    if (kDebugMode) {
      debugPrint('[Marketplace16B] fetch_start reason=$reason');
    }
    final t0 = DateTime.now();

    final country = await CountryService.instance.getCurrentCountry();
    final normalized = country.trim().isEmpty
        ? 'global'
        : country.trim().toLowerCase();

    if (mounted) {
      setState(() {
        _loading = true;
      });
    }

    try {
      final items = await MarketplaceService.instance.fetchItems(
        limit: 40,
        countryCode: normalized,
      );
      final ms = DateTime.now().difference(t0).inMilliseconds;
      if (kDebugMode) {
        debugPrint(
          '[Marketplace16B] fetch_done count=${items.length} duration_ms=$ms',
        );
        debugPrint('[Marketplace16B] raw_count=${items.length}');
        debugPrint('[Marketplace16B] parsed_count=${items.length}');
        debugPrint(
          '[Marketplace16B] displayed_count=${_displayed(items).length}',
        );
      }
      if (mounted) {
        setState(() {
          _allItems = items;
          _loading = false;
          _hasError = false;
          _isQuotaError = false;
        });
      }
    } catch (e) {
      if (kDebugMode) debugPrint('[Marketplace16B] fetch_error $e');
      final isQuota =
          e is AppException &&
          (e.toString().contains('FIRESTORE_QUOTA') ||
              e.toString().contains('temporarily'));
      if (mounted) {
        setState(() {
          _loading = false;
          _hasError = true;
          _isQuotaError = isQuota;
          // Keep _allItems — stale data stays visible when refresh fails
        });
      }
    }
  }

  // ─── Filtering (local — backend has no search/query param) ───────────────

  List<MarketplaceItem> _displayed([List<MarketplaceItem>? src]) {
    return MarketplaceHomeScreen.visibleItemsForHome(
      items: src ?? _allItems,
      selectedCategory: _selectedCategory,
      searchQuery: _searchQuery,
    );
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (!mounted) return;
      final q = value.trim().toLowerCase();
      setState(() => _searchQuery = q);
      if (kDebugMode) {
        debugPrint(
          '[Marketplace16B] search query=$q mode=local results=${_displayed().length}',
        );
      }
    });
  }

  void _onCategorySelected(String key) {
    setState(() => _selectedCategory = key);
    if (kDebugMode) {
      debugPrint(
        '[Marketplace16B] category=$key mode=local results=${_displayed().length}',
      );
    }
  }

  // ─── Navigation ───────────────────────────────────────────────────────────

  Future<void> _openSell() async {
    if (kDebugMode) {
      debugPrint('[Marketplace16B-A] quick_action_sell_open_form');
    }
    if (FirebaseAuth.instance.currentUser == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('profile.loginRequired'.tr())));
      return;
    }
    final result = await Navigator.push<MarketplaceItem>(
      context,
      MaterialPageRoute(builder: (_) => const MarketplaceListingFormScreen()),
    );
    if (!mounted || result == null) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('sell.sentForReview'.tr()),
        backgroundColor: AppColors.green,
      ),
    );
    _fetch(reason: 'refresh');
  }

  void _openMyListings() {
    if (kDebugMode) debugPrint('[Marketplace16B-A] quick_action_my_listings');
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MarketplaceMyListingsScreen()),
    );
  }

  void _openMessages() {
    if (kDebugMode) debugPrint('[Marketplace16B-A] quick_action_messages');
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const MarketplaceMessagesScreen()),
    );
  }

  void _openDetail(MarketplaceItem item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MarketplaceItemDetailScreen(item: item),
      ),
    );
  }

  // ─── Build ────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = AppThemeColors.background(context);
    final displayed = _displayed();

    return Scaffold(
      backgroundColor: bg,
      body: RefreshIndicator(
        color: AppColors.orange,
        onRefresh: () => _fetch(reason: 'refresh'),
        child: CustomScrollView(
          slivers: [
            // ── Safe-area top spacer ──────────────────────────────────────
            SliverToBoxAdapter(
              child: SizedBox(height: MediaQuery.of(context).padding.top + 8),
            ),

            // ── Header ───────────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: _Header(onSell: _openSell),
              ),
            ),

            // ── Search bar ───────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: _SearchBar(
                  controller: _searchCtrl,
                  onChanged: _onSearchChanged,
                  onClear: () {
                    _searchCtrl.clear();
                    _onSearchChanged('');
                  },
                  isDark: isDark,
                ),
              ),
            ),

            // ── Category chips ────────────────────────────────────────────
            SliverToBoxAdapter(
              child: SizedBox(
                height: 34,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _categoryKeys.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 6),
                  itemBuilder: (_, i) {
                    final key = _categoryKeys[i];
                    final selected = _selectedCategory == key;
                    return _CategoryChip(
                      label: key == 'all'
                          ? 'mkt.category.all'.tr()
                          : 'sell16.category.$key'.tr(),
                      selected: selected,
                      onTap: () => _onCategorySelected(key),
                    );
                  },
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 10)),

            // ── Quick actions ─────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _QuickActionRow(
                  isDark: isDark,
                  onSell: _openSell,
                  onMyListings: _openMyListings,
                  onMessages: _openMessages,
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 10)),

            // ── Ad / sponsored reserved slot ───────────────────────────────
            const SliverToBoxAdapter(child: SizedBox(height: 2)),

            // ── Section title ──────────────────────────────────────────────
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Row(
                  children: [
                    Container(
                      width: 3,
                      height: 16,
                      decoration: BoxDecoration(
                        color: AppColors.orange,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'marketplace.availableListings'.tr(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isDark ? AppColors.text : AppColors.lightText,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          height: 1.05,
                        ),
                      ),
                    ),
                    if (displayed.isNotEmpty)
                      _CountPill(count: displayed.length, isDark: isDark),
                  ],
                ),
              ),
            ),

            // ── Quota / error banner (non-blocking — shown above grid) ────
            if (_hasError && _allItems.isNotEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: _ErrorBanner(
                    isQuota: _isQuotaError,
                    onRetry: () => _fetch(reason: 'refresh'),
                  ),
                ),
              ),

            // ── Loading skeleton (first load only) ────────────────────────
            if (_loading && _allItems.isEmpty)
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  0,
                  16,
                  24,
                ),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.82,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (_, __) => const _SkeletonCard(),
                    childCount: 6,
                  ),
                ),
              )
            // ── Hard error (no cached data) ────────────────────────────────
            else if (_hasError && _allItems.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _EmptyState(
                  icon: Icons.cloud_off_rounded,
                  title: _isQuotaError
                      ? 'mkt.serviceUnavailable'.tr()
                      : 'marketplace.listingUnavailable'.tr(),
                  actionLabel: 'common.retry'.tr(),
                  onAction: () => _fetch(reason: 'refresh'),
                ),
              )
            // ── Empty list (search/category filtered) ─────────────────────
            else if (!_loading && displayed.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _EmptyState(
                  icon: Icons.storefront_outlined,
                  title: 'mkt.noResults'.tr(),
                  subtitle: 'marketplace.sellFirst'.tr(),
                  actionLabel: 'marketplace.sell'.tr(),
                  onAction: _openSell,
                ),
              )
            // ── Listing grid ───────────────────────────────────────────────
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  0,
                  16,
                  24,
                ),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.82,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => MarketplaceListingCard(
                      item: displayed[i],
                      onTap: _openDetail,
                    ),
                    childCount: displayed.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ─── Header ──────────────────────────────────────────────────────────────────

class _Header extends StatelessWidget {
  final VoidCallback onSell;
  const _Header({required this.onSell});

  @override
  Widget build(BuildContext context) {
    final text = AppThemeColors.text(context);
    final muted = AppThemeColors.muted(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'common.sell'.tr(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: text,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'marketplace.subtitle'.tr(),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        ElevatedButton.icon(
          onPressed: onSell,
          icon: const Icon(Icons.add_rounded, size: 18),
          label: Text('marketplace.sell'.tr()),
        ),
      ],
    );
  }
}

// ─── Search bar ───────────────────────────────────────────────────────────────

class _SearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;
  final bool isDark;

  const _SearchBar({
    required this.controller,
    required this.onChanged,
    required this.onClear,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final fill = AppThemeColors.surface(context);
    final border = AppThemeColors.border(context);
    final hint = AppThemeColors.muted(context);

    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: TextStyle(
          color: isDark ? AppColors.text : AppColors.lightText,
          fontSize: 13,
        ),
        decoration: InputDecoration(
          hintText: 'mkt.searchHint'.tr(),
          hintStyle: TextStyle(
            color: hint,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          prefixIcon: Icon(Icons.search_rounded, color: hint, size: 20),
          suffixIcon: ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (_, v, __) => v.text.isEmpty
                ? const SizedBox.shrink()
                : IconButton(
                    icon: Icon(Icons.close_rounded, color: hint, size: 18),
                    onPressed: onClear,
                  ),
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
        ),
      ),
    );
  }
}

// ─── Category chip ────────────────────────────────────────────────────────────

class _CategoryChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final inactiveFill = isDark
        ? const Color(0xFF101D24)
        : AppColors.lightCard2;
    final inactiveBorder = isDark
        ? Colors.white.withValues(alpha: 0.07)
        : AppColors.lightBorder;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppThemeColors.text(context) : inactiveFill,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: selected ? AppThemeColors.text(context) : inactiveBorder,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected
                ? AppThemeColors.background(context)
                : (isDark ? AppColors.gray : AppColors.lightGray),
            fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

// ─── Quick action row ─────────────────────────────────────────────────────────

class _QuickActionRow extends StatelessWidget {
  final bool isDark;
  final VoidCallback onSell;
  final VoidCallback onMyListings;
  final VoidCallback onMessages;

  const _QuickActionRow({
    required this.isDark,
    required this.onSell,
    required this.onMyListings,
    required this.onMessages,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = constraints.maxWidth < 360 ? 6.0 : 8.0;
        return Row(
          children: [
            Expanded(
              child: _ActionTile(
                icon: Icons.add_business_rounded,
                label: 'marketplace.sell'.tr(),
                onTap: onSell,
                isDark: isDark,
                accent: true,
              ),
            ),
            SizedBox(width: gap),
            Expanded(
              child: _ActionTile(
                icon: Icons.list_alt_rounded,
                label: 'marketplace.myListings'.tr(),
                onTap: onMyListings,
                isDark: isDark,
              ),
            ),
            SizedBox(width: gap),
            Expanded(
              child: _ActionTile(
                icon: Icons.chat_bubble_outline_rounded,
                label: 'marketplace.messages'.tr(),
                onTap: onMessages,
                isDark: isDark,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool isDark;
  final bool accent;

  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.isDark,
    this.accent = false,
  });

  @override
  Widget build(BuildContext context) {
    final card = isDark ? const Color(0xFF101D24) : AppColors.lightCard;
    final border = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : AppColors.lightBorder;
    final text = isDark ? AppColors.text : AppColors.lightText;
    final iconFill = accent
        ? Colors.white.withValues(alpha: 0.22)
        : (isDark
              ? Colors.white.withValues(alpha: 0.06)
              : AppColors.lightCard2);
    final tileColor = accent ? AppColors.orange : card;
    final tileBorder = accent ? AppColors.orange : border;
    final iconColor = accent ? Colors.white : AppColors.orange;
    final labelColor = accent ? Colors.white : text;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          height: 72,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: tileColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: tileBorder),
            boxShadow: accent
                ? [
                    BoxShadow(
                      color: AppColors.orange.withValues(alpha: 0.28),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                      spreadRadius: -3,
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: iconFill,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: iconColor, size: 17),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: labelColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  height: 1.05,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Ad / sponsored reserved slot ────────────────────────────────────────────

// ignore: unused_element
class _AdSlot extends StatelessWidget {
  const _AdSlot();

  @override
  Widget build(BuildContext context) {
    // Reserved monetization slot — hidden until a real ad provider is wired.
    // Structure is AdMob-native-ready: replace this Container with a
    // NativeAdWidget or BannerAd when the provider is configured.
    return const SizedBox.shrink();
  }
}

// ─── Error banner (non-blocking, shown above stale grid) ─────────────────────

class _ErrorBanner extends StatelessWidget {
  final bool isQuota;
  final VoidCallback onRetry;

  const _ErrorBanner({required this.isQuota, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.orange.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.orange.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.warning_amber_rounded,
            color: AppColors.orange,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isQuota
                  ? 'mkt.serviceUnavailable'.tr()
                  : 'marketplace.listingUnavailable'.tr(),
              style: const TextStyle(
                color: AppColors.orange,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: Text(
              'common.retry'.tr(),
              style: const TextStyle(
                color: AppColors.orange,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Empty / error state ──────────────────────────────────────────────────────

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _EmptyState({
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = isDark ? AppColors.text : AppColors.lightText;
    final muted = isDark ? AppColors.gray : AppColors.lightGray;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppThemeColors.surface(context),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppThemeColors.border(context)),
              ),
              child: Icon(icon, size: 32, color: AppColors.brand),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: text,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 8),
              Text(
                subtitle!,
                textAlign: TextAlign.center,
                style: TextStyle(color: muted, fontSize: 14, height: 1.4),
              ),
            ],
            if (actionLabel != null) ...[
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.refresh_rounded, size: 16),
                label: Text(actionLabel!),
              ),
            ] else ...[
              const SizedBox(height: 8),
              Text(
                'marketplace.sellFirst'.tr(),
                textAlign: TextAlign.center,
                style: TextStyle(color: muted, fontSize: 12),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─── Listing card ─────────────────────────────────────────────────────────────

class MarketplaceListingCard extends StatelessWidget {
  final MarketplaceItem item;
  final ValueChanged<MarketplaceItem> onTap;

  const MarketplaceListingCard({
    super.key,
    required this.item,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final card = isDark ? const Color(0xFF0D1A20) : AppColors.lightCard;
    final text = isDark ? AppColors.text : AppColors.lightText;
    final muted = isDark ? AppColors.gray : AppColors.lightGray;
    final border = isDark
        ? Colors.white.withValues(alpha: 0.12)
        : AppColors.lightBorder;
    final location = item.city.trim().isNotEmpty
        ? item.city.trim()
        : item.countryCode.trim();

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => onTap(item),
        borderRadius: BorderRadius.circular(14),
        child: Ink(
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.40 : 0.08),
                blurRadius: isDark ? 16 : 20,
                offset: const Offset(0, 4),
                spreadRadius: -2,
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AspectRatio(
                  aspectRatio: 1.42,
                  child: _ListingImage(url: item.mainImage),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 6, 8, 7),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.title.trim().isEmpty
                              ? 'marketplace.listingUnavailable'.tr()
                              : item.title.trim(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: text,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          item.formattedPrice,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: text,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                            height: 1.05,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: muted,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w500,
                            height: 1.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ListingImage extends StatelessWidget {
  final String url;

  const _ListingImage({required this.url});

  @override
  Widget build(BuildContext context) {
    final imageUrl = url.trim();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fallbackFill = isDark
        ? const Color(0xFF13262E)
        : AppColors.lightCard2;

    if (imageUrl.isEmpty) {
      return _ImageFallback(fill: fallbackFill, broken: false);
    }
    return CachedNetworkImage(
      imageUrl: imageUrl,
      fit: BoxFit.cover,
      fadeInDuration: const Duration(milliseconds: 180),
      placeholder: (_, __) => Container(
        color: fallbackFill,
        child: Center(
          child: SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 1.5,
              color: AppColors.orange.withValues(alpha: 0.75),
            ),
          ),
        ),
      ),
      errorWidget: (_, __, ___) =>
          _ImageFallback(fill: fallbackFill, broken: true),
    );
  }
}

class _ImageFallback extends StatelessWidget {
  final Color fill;
  final bool broken;

  const _ImageFallback({required this.fill, required this.broken});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: fill,
      child: Center(
        child: Icon(
          broken ? Icons.broken_image_rounded : Icons.shopping_bag_rounded,
          color: AppColors.orange.withValues(alpha: 0.82),
          size: 34,
        ),
      ),
    );
  }
}

class _CountPill extends StatelessWidget {
  final int count;
  final bool isDark;

  const _CountPill({required this.count, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 34),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.06)
            : AppColors.lightCard2,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isDark
              ? Colors.white.withValues(alpha: 0.08)
              : AppColors.lightBorder,
        ),
      ),
      child: Text(
        NumberFormat.compact().format(count),
        textAlign: TextAlign.center,
        style: TextStyle(
          color: isDark ? AppColors.gray : AppColors.lightGray,
          fontSize: 12,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

// ─── Skeleton card (loading placeholder) ─────────────────────────────────────

class _SkeletonCard extends StatefulWidget {
  const _SkeletonCard();

  @override
  State<_SkeletonCard> createState() => _SkeletonCardState();
}

class _SkeletonCardState extends State<_SkeletonCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? const Color(0xFF0D1A20) : AppColors.lightCard;
    final lo = isDark ? const Color(0xFF0F1E28) : const Color(0xFFECF2F6);
    final hi = isDark ? const Color(0xFF162737) : const Color(0xFFD8E4EC);
    final border = isDark
        ? Colors.white.withValues(alpha: 0.09)
        : AppColors.lightBorder;

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final pulse = Color.lerp(lo, hi, _ctrl.value)!;
        return Container(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.38 : 0.07),
                blurRadius: 16,
                offset: const Offset(0, 4),
                spreadRadius: -2,
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image area — matches real card AspectRatio(1.42)
              AspectRatio(
                aspectRatio: 1.42,
                child: Container(
                  decoration: BoxDecoration(
                    color: pulse,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(14),
                    ),
                  ),
                ),
              ),
              // Content area
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(9, 7, 9, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 9,
                        decoration: BoxDecoration(
                          color: pulse,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(height: 4),
                      FractionallySizedBox(
                        widthFactor: 0.62,
                        child: Container(
                          height: 9,
                          decoration: BoxDecoration(
                            color: pulse,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      FractionallySizedBox(
                        widthFactor: 0.48,
                        child: Container(
                          height: 12,
                          decoration: BoxDecoration(
                            color: pulse,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      FractionallySizedBox(
                        widthFactor: 0.36,
                        child: Container(
                          height: 8,
                          decoration: BoxDecoration(
                            color: pulse,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
