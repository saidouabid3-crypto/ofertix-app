import 'package:flutter/material.dart';

import '../core/utils/image_utils.dart';
import '../core/utils/price_utils.dart';
import '../models/product.dart';
import '../core/theme/app_theme.dart';
import 'alvenook_brand.dart';

class ProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback onTap;

  const ProductCard({super.key, required this.product, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final text = AppThemeColors.text(context);
    final muted = AppThemeColors.muted(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 170,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppThemeColors.surface(context),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppThemeColors.border(context)),
          boxShadow: [
            if (!isDark)
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.045),
                blurRadius: 14,
                offset: const Offset(0, 7),
              ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: ImageUtils.displayUrl(product.image).isEmpty
                    ? ColoredBox(
                        color: AppThemeColors.surfaceSoft(context),
                        child: Icon(
                          Icons.image_outlined,
                          color: AppThemeColors.muted(context),
                        ),
                      )
                    : Image.network(
                        ImageUtils.displayUrl(product.image),
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => ColoredBox(
                          color: AppThemeColors.surfaceSoft(context),
                          child: Icon(
                            Icons.image_outlined,
                            color: AppThemeColors.muted(context),
                          ),
                        ),
                      ),
              ),
            ),

            const SizedBox(height: 14),

            Text(
              product.name,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: text,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),

            const SizedBox(height: 6),

            Text(product.store, style: TextStyle(color: muted, fontSize: 11)),

            const SizedBox(height: 12),

            Row(
              children: [
                Flexible(
                  child: Text(
                    PriceUtils.formatListed(
                      product.newPrice,
                      product.currency,
                      languageCode: Localizations.localeOf(
                        context,
                      ).languageCode,
                    ),
                    style: TextStyle(
                      color: text,
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                if (product.showsDiscount) ...[
                  const SizedBox(width: 6),
                  AlvenookDiscountBadge('-${product.discount}%'),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
