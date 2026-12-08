import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/category_labels.dart';
import '../../core/theme/app_theme.dart';
import '../../models/product.dart';
import '../../core/errors/user_facing_error.dart';
import '../../widgets/ai_search_bar.dart';
import '../../widgets/category_chip.dart';
import '../../widgets/load_error_view.dart';
import '../../widgets/product_grid_card.dart';
import '../../widgets/skeleton_box.dart';
import '../product_details/product_details_screen.dart';
import 'search_provider.dart';

class SearchScreen extends StatefulWidget {
  final String? initialCategory;
  final String? initialCategoryLabel;
  final String? initialQuery;
  final List<Product> initialResults;

  const SearchScreen({
    super.key,
    this.initialCategory,
    this.initialCategoryLabel,
    this.initialQuery,
    this.initialResults = const [],
  });

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _controller = TextEditingController();

  static const List<String> _categoryChips = [
    'fashion',
    'electronics',
    'home',
    'sports',
    'beauty',
    'phones',
    'cars',
    'gifts',
    'computers',
    'jewelry',
    'general',
  ];

  SearchProvider? _provider;

  @override
  void initState() {
    super.initState();
    _controller.text = widget.initialQuery ?? '';
    _controller.addListener(_onControllerChanged);
  }

  void _onControllerChanged() {
    _provider?.onQueryChanged(_controller.text);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _doSearch(BuildContext context, String query) {
    if (query.trim().isEmpty) return;
    context.read<SearchProvider>().search(query);
  }

  void _onChipTap(BuildContext context, String term) {
    _controller.text = term;
    _doSearch(context, term);
  }

  void _onCategoryChip(BuildContext context, String key) {
    _controller.removeListener(_onControllerChanged);
    _controller.clear();
    _controller.addListener(_onControllerChanged);
    final provider = context.read<SearchProvider>();
    provider.selectedCategory = key;
    provider.search(key);
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) {
        final p = SearchProvider();
        p.setInitialResults(widget.initialResults);
        if (widget.initialCategory != null) {
          p.selectedCategory = widget.initialCategory;
          // The home chip used to show only products already on screen.
          // Ask the catalog for that category as well.
          p.search(widget.initialCategory!);
        }
        _provider = p;
        return p;
      },
      child: Consumer<SearchProvider>(
        builder: (context, provider, _) {
          return Scaffold(
            backgroundColor: AppThemeColors.background(context),
            body: SafeArea(
              child: RefreshIndicator(
                color: AppColors.brand,
                onRefresh: () => provider.retry(),
                child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 0),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate([
                        // ── Header ──────────────────────────────────────────
                        Row(
                          children: [
                            IconButton(
                              onPressed: () => Navigator.pop(context),
                              icon: Icon(
                                Icons.arrow_back_rounded,
                                color: AppThemeColors.text(context),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                'search.headlineTitle'.tr(),
                                style: TextStyle(
                                  color: AppThemeColors.text(context),
                                  fontSize: 22,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: -0.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        AISearchBar(
                          controller: _controller,
                          hintText: 'home.searchHint'.tr(),
                          onSubmitted: (v) => _doSearch(context, v),
                          onAiTap: () => _doSearch(context, _controller.text),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          height: 36,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.only(right: 8),
                            itemCount: _categoryChips.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 8),
                            itemBuilder: (_, i) {
                              final key = CategoryLabels.canonicalKey(
                                _categoryChips[i],
                              );
                              final label =
                                  CategoryLabels.translationKey(key) ?? key;
                              return CategoryChip(
                                category: label.tr(),
                                onTap: () => _onCategoryChip(context, key),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 22),

                        // ── Suggestions ──────────────────────────────────────
                        if (provider.suggestions.isNotEmpty) ...[
                          Text(
                            'search.suggestions'.tr(),
                            style: TextStyle(
                              color: AppThemeColors.text(context),
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: provider.suggestions.map((s) {
                              return _SearchChip(
                                label: s,
                                icon: Icons.search_rounded,
                                color: AppColors.orange,
                                onTap: () => _onChipTap(context, s),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 20),
                        ],

                        // ── Recent searches ──────────────────────────────────
                        if (provider.recentSearches.isNotEmpty &&
                            _controller.text.trim().isEmpty) ...[
                          Row(
                            children: [
                              Text(
                                'search.recentSearches'.tr(),
                                style: TextStyle(
                                  color: AppThemeColors.text(context),
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const Spacer(),
                              TextButton(
                                onPressed: provider.clearRecentSearches,
                                child: Text(
                                  'search.clearRecent'.tr(),
                                  style: TextStyle(
                                    color: AppThemeColors.muted(context),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: provider.recentSearches.map((s) {
                              return _SearchChip(
                                label: s,
                                icon: Icons.history_rounded,
                                onTap: () => _onChipTap(context, s),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 20),
                        ],

                        // ── Filter bar ───────────────────────────────────────
                        if (provider.results.isNotEmpty) ...[
                          _FilterBar(provider: provider),
                          const SizedBox(height: 14),
                        ],

                        if (provider.results.isNotEmpty)
                        Row(
                          children: [
                            Text(
                              'search.resultsHeader'.tr(),
                              style: TextStyle(
                                color: AppThemeColors.text(context),
                                fontSize: 26,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const Spacer(),
                            if (provider.results.isNotEmpty)
                              Text(
                                'search.resultsFound'
                                    .tr(namedArgs: {'total': provider.results.length.toString()}),
                                style: TextStyle(
                                  color: AppThemeColors.muted(context),
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 14),
                      ]),
                    ),
                  ),

                  // ── Loading ─────────────────────────────────────────────
                  if (provider.isLoading)
                    const SliverPadding(
                      padding: EdgeInsets.fromLTRB(18, 8, 18, 24),
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          children: [
                            SkeletonBox(height: 72, radius: 16),
                            SizedBox(height: 12),
                            SkeletonBox(height: 72, radius: 16),
                            SizedBox(height: 12),
                            SkeletonBox(height: 72, radius: 16),
                          ],
                        ),
                      ),
                    )

                  // ── Error ───────────────────────────────────────────────
                  else if (provider.isError)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: LoadErrorView(
                        message: userFacingError(
                          provider.errorMessage ?? 'search.searchFailed',
                        ),
                        retryLabel: 'home.retry'.tr(),
                        onRetry: () => provider.retry(),
                      ),
                    )

                  // ── Empty (searched, no results) ────────────────────────
                  else if (provider.results.isEmpty && _controller.text.trim().isNotEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(40),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.search_off_rounded,
                                  color: AppThemeColors.muted(context), size: 44),
                              const SizedBox(height: 14),
                              Text(
                                'search.noResultsTitle'.tr(),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppThemeColors.text(context),
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'search.noResultsSubtitle'.tr(),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppThemeColors.muted(context),
                                  fontSize: 14,
                                  height: 1.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )

                  // ── Empty (no search yet) ───────────────────────────────
                  else if (provider.results.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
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
                                  border: Border.all(
                                    color: AppThemeColors.border(context),
                                  ),
                                ),
                                child: Icon(
                                  Icons.search_rounded,
                                  color: AppColors.brand,
                                  size: 32,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'search.headlineTitle'.tr(),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppThemeColors.text(context),
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'search.placeholderSmart'.tr(),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppThemeColors.muted(context),
                                  fontSize: 14,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )

                  // ── Results grid ────────────────────────────────────────
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 40),
                      sliver: SliverGrid(
                        delegate: SliverChildBuilderDelegate(
                          (context, index) {
                            final product = provider.results[index];
                            return ProductGridCard(
                              product: product,
                              isFavorite: false,
                              onFavorite: () {},
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      ProductDetailsScreen(product: product),
                                ),
                              ),
                            );
                          },
                          childCount: provider.results.length,
                        ),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 16,
                          crossAxisSpacing: 16,
                          childAspectRatio: 0.64,
                        ),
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

// ─── Search chip ─────────────────────────────────────────────────────────────

class _SearchChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _SearchChip({
    required this.label,
    required this.icon,
    this.color = const Color(0xFF7C848E),
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppThemeColors.surface(context),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppThemeColors.border(context)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppThemeColors.text(context),
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─── Filter bar ───────────────────────────────────────────────────────────────

class _FilterBar extends StatelessWidget {
  final SearchProvider provider;

  const _FilterBar({required this.provider});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          // Trusted only toggle
          _FilterChip(
            label: 'search.trustedOnly'.tr(),
            icon: Icons.verified_rounded,
            active: provider.trustedOnly,
            onTap: () => provider.setTrustedOnly(!provider.trustedOnly),
          ),
          const SizedBox(width: 8),
          // Min discount 30%+
          _FilterChip(
            label: 'search.minDiscount30'.tr(),
            icon: Icons.local_offer_rounded,
            active: (provider.minDiscount ?? 0) >= 30,
            onTap: () => provider.setMinDiscount(
              (provider.minDiscount ?? 0) >= 30 ? null : 30,
            ),
          ),
          const SizedBox(width: 8),
          // Sort: discount
          _FilterChip(
            label: 'search.sortDiscount'.tr(),
            icon: Icons.arrow_downward_rounded,
            active: provider.sortMode == 'discount_desc',
            onTap: () => provider.setSortMode(
              provider.sortMode == 'discount_desc' ? 'smart' : 'discount_desc',
            ),
          ),
          const SizedBox(width: 8),
          // Sort: price low to high
          _FilterChip(
            label: 'search.sortPriceAsc'.tr(),
            icon: Icons.euro_rounded,
            active: provider.sortMode == 'price_asc',
            onTap: () => provider.setSortMode(
              provider.sortMode == 'price_asc' ? 'smart' : 'price_asc',
            ),
          ),
          const SizedBox(width: 8),
          // Clear all
          if (provider.trustedOnly ||
              provider.minDiscount != null ||
              provider.sortMode != 'smart')
            _FilterChip(
              label: 'search.clearFilters'.tr(),
              icon: Icons.clear_rounded,
              active: false,
              onTap: provider.clearFilters,
              danger: true,
            ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final bool danger;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
    this.danger = false,
  });

  @override
  Widget build(BuildContext context) {
    final bg = danger
        ? Colors.red.withValues(alpha: 0.12)
        : active
            ? AppColors.orange.withValues(alpha: 0.18)
            : AppThemeColors.surface(context);
    final fg = danger
        ? Colors.red
        : active
            ? AppColors.orange
            : AppColors.gray;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: active ? AppColors.orange.withValues(alpha: 0.40) : AppThemeColors.border(context),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: fg,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
