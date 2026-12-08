import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../../models/product.dart';
import '../../services/firebase_service.dart';
import '../../services/product_service.dart';
import '../../services/settings_service.dart';
import 'product_details_screen.dart';
import '../../widgets/alvenook_app_bar.dart';

/// Deep-link entry: `/product/:id` loads the API, then Firestore, then opens details.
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
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final country = await SettingsService.instance.getCountry();
      final fromApi = await ProductService.instance.getProductById(
        widget.productId,
        countryCode: country,
      );
      if (!mounted) return;
      if (fromApi != null) {
        setState(() => _product = fromApi);
        return;
      }

      final fromFirestore = await _productFromFirestore();
      if (!mounted) return;
      if (fromFirestore != null) {
        setState(() => _product = fromFirestore);
        return;
      }

      final list = await ProductService.instance.getProductsOnce(limit: 40);
      final match = list.where((p) => p.id == widget.productId).toList();
      if (!mounted) return;
      if (match.isNotEmpty) {
        setState(() => _product = match.first);
      } else {
        setState(() => _error = 'route.notFoundMessage'.tr());
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'errors.catalogBusy'.tr());
    }
  }

  /// Firestore is optional. A phone that skipped Firebase startup must still
  /// open the catalog product instead of showing a `[core/no-app]` error.
  Future<Product?> _productFromFirestore() async {
    if (Firebase.apps.isEmpty) return null;
    try {
      final doc = await FirebaseService.instance.firestore
          .collection('products')
          .doc(widget.productId)
          .get();
      if (!doc.exists || doc.data() == null) return null;
      return Product.fromMap(doc.data()!, doc.id);
    } on FirebaseException {
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_product != null) {
      return ProductDetailsScreen(product: _product!);
    }

    return Scaffold(
      appBar: AlvenookAppBar(title: const Text('Product')),
      body: Center(
        child: _error == null
            ? const CircularProgressIndicator()
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Text(_error!, textAlign: TextAlign.center),
              ),
      ),
    );
  }
}
