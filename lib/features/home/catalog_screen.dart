import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../models/product.dart';
import '../../models/products_page.dart';
import '../../services/api_service.dart';
import '../../services/country_service.dart';
import '../../widgets/product_grid_card.dart';
import '../product_details/product_details_screen.dart';

typedef CatalogLoader = Future<ProductsPage> Function(int page, String country);

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key, this.loadPage, this.loadCountry});

  final CatalogLoader? loadPage;
  final Future<String> Function()? loadCountry;

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _items = <String, Product>{};
  String? _country;
  int _nextPage = 1;
  bool _hasMore = true;
  bool _loading = false;
  bool _failed = false;
  int _revision = 0;

  @override
  void initState() {
    super.initState();
    _loadMore();
  }

  Future<void> _loadMore() async {
    if (_loading || !_hasMore) return;
    final run = ++_revision;
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final country = _country ??=
          await (widget.loadCountry ??
              CountryService.instance.getCurrentCountry)();
      final load =
          widget.loadPage ??
          (page, market) => ApiService.instance.getProductsPage(
            page: page,
            limit: 40,
            countryCode: market,
          );
      final next = await load(_nextPage, country);
      if (!mounted || run != _revision) return;
      setState(() {
        for (final product in next.products) {
          if (product.id.isNotEmpty &&
              product.hasValidPrice &&
              product.matchesCatalogMarket(country)) {
            _items.putIfAbsent(product.id, () => product);
          }
        }
        _nextPage++;
        _hasMore = next.hasMore && _nextPage <= 200;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || run != _revision) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final shown = _items.values.toList(growable: false);
    return Scaffold(
      appBar: AppBar(title: Text('catalog.browseAll'.tr())),
      body: CustomScrollView(
        slivers: [
          if (shown.isNotEmpty)
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: MediaQuery.sizeOf(context).width > 640
                      ? 3
                      : 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  mainAxisExtent:
                      223 *
                      MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.5),
                ),
                delegate: SliverChildBuilderDelegate((context, i) {
                  final product = shown[i];
                  return ProductGridCard(
                    key: ValueKey(product.id),
                    product: product,
                    dense: true,
                    onTap: () => Navigator.push<void>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ProductDetailsScreen(product: product),
                      ),
                    ),
                  );
                }, childCount: shown.length),
              ),
            ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Center(
                child: _loading
                    ? const CircularProgressIndicator()
                    : _hasMore
                    ? OutlinedButton(
                        key: const ValueKey('catalog-load-more'),
                        onPressed: _loadMore,
                        child: Text(
                          (_failed ? 'common.retry' : 'catalog.loadMore').tr(),
                        ),
                      )
                    : shown.isEmpty
                    ? Text('catalog.empty'.tr())
                    : const SizedBox.shrink(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
