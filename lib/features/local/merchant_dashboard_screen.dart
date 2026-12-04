import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../widgets/skeleton_box.dart';
import '../../providers/local_engine_provider.dart';
import 'create_offer_screen.dart';
import 'create_store_screen.dart';
import 'local_widgets.dart';
import '../../widgets/alvenook_app_bar.dart';

class MerchantDashboardScreen extends StatelessWidget {
  const MerchantDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => LocalEngineProvider()..loadMerchantDashboard(),
      child: Consumer<LocalEngineProvider>(
        builder: (context, provider, _) => Scaffold(
          backgroundColor: AppThemeColors.background(context),
          appBar: AlvenookAppBar(
            title: Text('local.merchantDashboard'.tr()),
            actions: [IconButton(onPressed: provider.loadMerchantDashboard, icon: const Icon(Icons.refresh_rounded))],
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: AppColors.brand,
            foregroundColor: Colors.white,
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateOfferScreen())),
            icon: const Icon(Icons.add_rounded),
            label: Text('local.addOffer'.tr()),
          ),
          body: RefreshIndicator(
            color: AppColors.brand,
            onRefresh: provider.loadMerchantDashboard,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 120),
              children: [
                _Stats(stores: provider.stores.length, offers: provider.offers.length),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateStoreScreen())),
                    icon: const Icon(Icons.storefront_rounded),
                    label: Text('local.addStore'.tr()),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'local.myStores'.tr(),
                  style: TextStyle(
                    color: AppThemeColors.text(context),
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 10),
                if (provider.isLoading)
                  const SkeletonBox(height: 72, radius: 16),
                if (!provider.isLoading && provider.stores.isEmpty) _Empty(text: 'local.noMerchantStores'.tr()),
                ...provider.stores.map((store) => LocalStoreCard(store: store)),
                const SizedBox(height: 20),
                Text(
                  'local.myOffers'.tr(),
                  style: TextStyle(
                    color: AppThemeColors.text(context),
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 10),
                if (!provider.isLoading && provider.offers.isEmpty) _Empty(text: 'local.noMerchantOffers'.tr()),
                ...provider.offers.map((offer) => LocalOfferCard(offer: offer)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Stats extends StatelessWidget {
  final int stores;
  final int offers;
  const _Stats({required this.stores, required this.offers});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppThemeColors.surface(context),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppThemeColors.border(context)),
        ),
        child: Row(
          children: [
            Expanded(child: _Stat(value: stores.toString(), label: 'local.stores'.tr())),
            Expanded(child: _Stat(value: offers.toString(), label: 'local.offers'.tr())),
          ],
        ),
      );
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;
  const _Stat({required this.value, required this.label});
  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(
            value,
            style: TextStyle(
              color: AppThemeColors.text(context),
              fontWeight: FontWeight.w800,
              fontSize: 24,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: AppThemeColors.muted(context),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      );
}

class _Empty extends StatelessWidget {
  final String text;
  const _Empty({required this.text});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(16),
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
