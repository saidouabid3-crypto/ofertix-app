import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../widgets/load_error_view.dart';
import '../../widgets/product_grid_card.dart';
import '../product_details/product_details_screen.dart';
import 'trending_provider.dart';
import '../../widgets/alvenook_app_bar.dart';

class TrendingScreen extends StatelessWidget {
  const TrendingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => TrendingProvider()..initialize(),
      child: Consumer<TrendingProvider>(
        builder: (context, provider, child) {
          final background = AppThemeColors.background(context);
          final text = AppThemeColors.text(context);
          final muted = AppThemeColors.muted(context);

          if (provider.isLoading) {
            return Scaffold(
              backgroundColor: background,
              body: const Center(
                child: CircularProgressIndicator(color: AppColors.brand),
              ),
            );
          }

          return Scaffold(
            backgroundColor: background,
            appBar: AlvenookAppBar(
              backgroundColor: background,
              foregroundColor: text,
              title: Text('trending.title'.tr()),
            ),
            body: provider.errorMessage != null
                ? Center(
                    child: LoadErrorView(
                      message: provider.errorMessage!,
                      onRetry: provider.initialize,
                    ),
                  )
                : provider.products.isEmpty
                ? Center(
                    child: Text(
                      'No trending products yet',
                      style: TextStyle(color: muted),
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: provider.products.length,
                    gridDelegate:
                        SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: MediaQuery.sizeOf(context).width >= 1000
                              ? 4
                              : MediaQuery.sizeOf(context).width >= 700
                              ? 3
                              : 2,
                          mainAxisSpacing: 16,
                          crossAxisSpacing: 16,
                          childAspectRatio: 0.58,
                        ),
                    itemBuilder: (context, index) {
                      final product = provider.products[index];

                      return ProductGridCard(
                        product: product,
                        isFavorite: false,
                        onFavorite: () {},
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  ProductDetailsScreen(product: product),
                            ),
                          );
                        },
                      );
                    },
                  ),
          );
        },
      ),
    );
  }
}
