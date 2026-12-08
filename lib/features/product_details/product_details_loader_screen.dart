import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../models/product.dart';
import '../../services/product_service.dart';
import '../../services/settings_service.dart';
import 'product_details_screen.dart';
import '../../widgets/alvenook_app_bar.dart';

/// Deep-link entry: `/product/:id` loads the live catalog, then opens details.
class ProductDetailsLoaderScreen extends StatefulWidget {
  final String productId;

  const ProductDetailsLoaderScreen({super.key, required this.productId});

  @override
  State<ProductDetailsLoaderScreen> createState() =>
      _ProductDetailsLoaderScreenState();
}

class _ProductDetailsLoaderScreenState
    extends State<ProductDetailsLoaderScreen> {
  Product? _product;
  String? _errorKey;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final country = await SettingsService.instance.getCountry();
      final product = await ProductService.instance.getProductById(
        widget.productId,
        countryCode: country,
      );
      if (!mounted) return;
      if (product != null) {
        setState(() => _product = product);
      } else {
        setState(() => _errorKey = 'product.notFound');
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _errorKey = 'product.loadError');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_product != null) {
      return ProductDetailsScreen(product: _product!);
    }

    return Scaffold(
      appBar: AlvenookAppBar(title: Text('common.loading'.tr())),
      body: Center(
        child: _errorKey == null
            ? const CircularProgressIndicator()
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Text(_errorKey!.tr(), textAlign: TextAlign.center),
              ),
      ),
    );
  }
}
