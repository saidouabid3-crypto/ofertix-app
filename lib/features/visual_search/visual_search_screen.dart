import 'dart:typed_data';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/errors/error_handler.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/price_utils.dart';
import '../../models/product.dart';
import '../../services/image_search_api.dart';
import '../../services/settings_service.dart';
import '../../widgets/load_error_view.dart';
import '../product_details/product_details_screen.dart';
import '../../widgets/alvenook_app_bar.dart';

typedef ImageSearchFn = Future<List<Product>> Function(
  Uint8List bytes,
  String filename,
);

/// Pick or take a photo, upload it, and show matching products.
class VisualSearchScreen extends StatefulWidget {
  const VisualSearchScreen({super.key, this.search, this.pickImage});

  /// Test hook. Defaults to [ImageSearchApi].
  final ImageSearchFn? search;

  /// Test hook. Defaults to the camera or gallery picker.
  final Future<XFile?> Function(ImageSource source)? pickImage;

  @override
  State<VisualSearchScreen> createState() => _VisualSearchScreenState();
}

class _VisualSearchScreenState extends State<VisualSearchScreen> {
  final ImagePicker _picker = ImagePicker();

  Uint8List? _preview;
  bool _loading = false;
  String? _error;
  List<Product> _results = [];
  bool _searched = false;

  Future<void> _pick(ImageSource source) async {
    try {
      final file = widget.pickImage != null
          ? await widget.pickImage!(source)
          : await _picker.pickImage(
              source: source,
              maxWidth: 1600,
              imageQuality: 82,
            );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      setState(() {
        _preview = bytes;
        _loading = true;
        _error = null;
        _searched = true;
        _results = [];
      });
      final search = widget.search;
      final results = search != null
          ? await search(bytes, file.name)
          : await ImageSearchApi().search(
              bytes: bytes,
              filename: file.name.isEmpty ? 'photo.jpg' : file.name,
              country: await SettingsService.instance.getCountry(),
            );
      if (!mounted) return;
      setState(() {
        _results = results;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _searched = true;
        _error = ErrorHandler.message(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final background = AppThemeColors.background(context);
    final text = AppThemeColors.text(context);
    final muted = AppThemeColors.muted(context);
    final surface = AppThemeColors.surface(context);

    return Scaffold(
      backgroundColor: background,
      appBar: AlvenookAppBar(
        backgroundColor: background,
        foregroundColor: text,
        title: Text('visualSearch.title'.tr()),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Column(
              children: [
                Container(
                  height: 180,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: AppColors.orange),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _preview == null
                      ? const Icon(
                          Icons.image_search,
                          size: 72,
                          color: AppColors.orange,
                        )
                      : Image.memory(
                          _preview!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.image_search,
                            size: 72,
                            color: AppColors.orange,
                          ),
                        ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.orange,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        onPressed: _loading
                            ? null
                            : () => _pick(ImageSource.camera),
                        icon: const Icon(Icons.photo_camera_rounded),
                        label: Text('visualSearch.takePhoto'.tr()),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _loading
                            ? null
                            : () => _pick(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library_outlined),
                        label: Text('visualSearch.choosePhoto'.tr()),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'visualSearch.permissionNote'.tr(),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: muted, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(child: _resultsBody(text, muted)),
        ],
      ),
    );
  }

  Widget _resultsBody(Color text, Color muted) {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.brand),
      );
    }
    if (_error != null) {
      return Center(
        child: LoadErrorView(
          message: _error!,
          retryLabel: 'common.retry'.tr(),
          onRetry: () => _pick(ImageSource.gallery),
        ),
      );
    }
    if (!_searched) {
      return Center(
        child: Text(
          'visualSearch.emptyHint'.tr(),
          textAlign: TextAlign.center,
          style: TextStyle(color: muted),
        ),
      );
    }
    if (_results.isEmpty) {
      return Center(
        child: Text(
          'visualSearch.noMatches'.tr(),
          textAlign: TextAlign.center,
          style: TextStyle(color: text, fontWeight: FontWeight.w700),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
      itemCount: _results.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final product = _results[index];
        return ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          tileColor: AppThemeColors.surface(context),
          leading: const Icon(
            Icons.local_offer_rounded,
            color: AppColors.orange,
          ),
          title: Text(
            product.catalogTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: text, fontWeight: FontWeight.w800),
          ),
          subtitle: Text(
            product.newPrice > 0
                ? PriceUtils.formatListed(
                    product.newPrice,
                    product.currency,
                    languageCode: Localizations.localeOf(context).languageCode,
                    monthly: product.isMonthlyPrice,
                    monthlySuffix: product.isMonthlyPrice
                        ? 'price.perMonth'.tr()
                        : '',
                  )
                : product.store,
            style: TextStyle(color: muted),
          ),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ProductDetailsScreen(product: product),
              ),
            );
          },
        );
      },
    );
  }
}
