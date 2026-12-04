import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/errors/user_facing_error.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/load_error_view.dart';
import '../../widgets/skeleton_box.dart';
import '../../providers/local_engine_provider.dart';
import 'local_widgets.dart';
import 'store_details_screen.dart';
import '../../widgets/alvenook_app_bar.dart';

class NearbyOffersScreen extends StatelessWidget {
  const NearbyOffersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => LocalEngineProvider()..loadNearby(radiusKm: 12),
      child: Consumer<LocalEngineProvider>(
        builder: (context, provider, _) {
          return Scaffold(
            backgroundColor: AppThemeColors.background(context),
            appBar: AlvenookAppBar(
              title: Text('local.nearbyTitle'.tr()),
              actions: [
                IconButton(
                  onPressed: provider.isLoading ? null : () => provider.loadNearby(radiusKm: 12),
                  icon: const Icon(Icons.refresh_rounded),
                ),
              ],
            ),
            body: RefreshIndicator(
              color: AppColors.brand,
              onRefresh: () => provider.loadNearby(radiusKm: 12),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 110),
                children: [
                  _Hero(provider: provider),
                  const SizedBox(height: 18),
                  Text(
                    'local.localOffers'.tr(),
                    style: TextStyle(
                      color: AppThemeColors.text(context),
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (provider.isLoading) const _LoadingList(),
                  if (provider.errorMessage != null)
                    _ErrorBox(
                      text: provider.errorMessage!,
                      onRetry: () => provider.loadNearby(radiusKm: 12),
                    ),
                  if (!provider.isLoading && provider.offers.isEmpty && provider.errorMessage == null)
                    _EmptyBox(text: 'local.noNearbyOffers'.tr()),
                  ...provider.offers.map((offer) => LocalOfferCard(offer: offer)),
                  const SizedBox(height: 20),
                  Text(
                    'local.nearbyStores'.tr(),
                    style: TextStyle(
                      color: AppThemeColors.text(context),
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (!provider.isLoading && provider.stores.isEmpty && provider.errorMessage == null)
                    _EmptyBox(text: 'local.noNearbyStores'.tr()),
                  ...provider.stores.map(
                    (store) => LocalStoreCard(
                      store: store,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => StoreDetailsScreen(storeId: store.id, initialStore: store)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  final LocalEngineProvider provider;
  const _Hero({required this.provider});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.orangeGradient,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.radar_rounded, color: Colors.black, size: 34),
          const SizedBox(height: 10),
          Text('local.radarTitle'.tr(), style: const TextStyle(color: Colors.black, fontSize: 26, fontWeight: FontWeight.w900)),
          const SizedBox(height: 6),
          Text('local.radarSubtitle'.tr(), style: const TextStyle(color: Colors.black87, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          Text('${provider.offers.length} ${'local.offers'.tr()} • ${provider.stores.length} ${'local.stores'.tr()}', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }
}

class _LoadingList extends StatelessWidget {
  const _LoadingList();
  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Column(
          children: [
            SkeletonBox(height: 72, radius: 16),
            SizedBox(height: 10),
            SkeletonBox(height: 72, radius: 16),
          ],
        ),
      );
}

class _ErrorBox extends StatelessWidget {
  final String text;
  final VoidCallback onRetry;
  const _ErrorBox({required this.text, required this.onRetry});
  @override
  Widget build(BuildContext context) => LoadErrorView(
        message: userFacingError(text),
        retryLabel: 'home.retry'.tr(),
        onRetry: onRetry,
      );
}

class _EmptyBox extends StatelessWidget {
  final String text;
  const _EmptyBox({required this.text});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppThemeColors.surface(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppThemeColors.border(context)),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: AppThemeColors.muted(context),
            fontWeight: FontWeight.w700,
          ),
        ),
      );
}
