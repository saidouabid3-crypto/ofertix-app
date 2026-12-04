import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/errors/user_facing_error.dart';
import '../../core/theme/app_theme.dart';
import '../../widgets/load_error_view.dart';
import '../../widgets/skeleton_box.dart';
import 'rewards_provider.dart';
import '../../widgets/alvenook_app_bar.dart';

class RewardsScreen extends StatelessWidget {
  const RewardsScreen({super.key, this.provider});

  final RewardsProvider? provider;

  @override
  Widget build(BuildContext context) {
    if (provider != null) {
      return ChangeNotifierProvider.value(
        value: provider!,
        child: const RewardsView(),
      );
    }
    return ChangeNotifierProvider(
      create: (_) => RewardsProvider(),
      child: const RewardsView(),
    );
  }
}

class RewardsView extends StatelessWidget {
  const RewardsView({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<RewardsProvider>();
    final text = AppThemeColors.text(context);
    final muted = AppThemeColors.muted(context);

    return Scaffold(
      backgroundColor: AppThemeColors.background(context),
      appBar: AlvenookAppBar(title: Text('rewards.title'.tr())),
      body: RefreshIndicator(
        color: AppColors.brand,
        onRefresh: provider.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            _BalanceCard(provider: provider),
            const SizedBox(height: 20),
            Text(
              'rewards.missionsTitle'.tr(),
              style: TextStyle(
                color: text,
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'rewards.missionsHint'.tr(),
              style: TextStyle(color: muted, height: 1.4),
            ),
            const SizedBox(height: 12),
            _MissionRow(title: 'rewards.missionSearch'.tr()),
            _MissionRow(title: 'rewards.missionOpenDeal'.tr()),
            _MissionRow(title: 'rewards.missionInvite'.tr()),
            _MissionRow(title: 'rewards.missionDailyLogin'.tr()),
          ],
        ),
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.provider});

  final RewardsProvider provider;

  @override
  Widget build(BuildContext context) {
    final text = AppThemeColors.text(context);
    final muted = AppThemeColors.muted(context);
    final level = (provider.coins ~/ 100) + 1;
    final progress = (provider.coins % 100) / 100;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppThemeColors.surface(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppThemeColors.border(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'rewards.coins'.tr(),
            style: TextStyle(color: muted, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          if (provider.isLoading)
            const SkeletonBox(width: 96, height: 36, radius: 8)
          else if (provider.errorMessage != null)
            LoadErrorView(
              message: userFacingError(provider.errorMessage!),
              retryLabel: 'home.retry'.tr(),
              onRetry: provider.refresh,
            )
          else
            Text(
              '${provider.coins}',
              style: TextStyle(
                color: text,
                fontSize: 40,
                fontWeight: FontWeight.w800,
                letterSpacing: -1,
              ),
            ),
          if (provider.errorMessage == null) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: provider.isLoading ? null : progress,
                minHeight: 6,
                backgroundColor: AppThemeColors.border(context),
                color: AppColors.brand,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'rewards.level'.tr(namedArgs: {'level': '$level'}),
              style: TextStyle(color: muted, fontWeight: FontWeight.w600),
            ),
          ],
        ],
      ),
    );
  }
}

class _MissionRow extends StatelessWidget {
  const _MissionRow({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppThemeColors.surface(context),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppThemeColors.border(context)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: AppThemeColors.text(context),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'rewards.comingSoon'.tr(),
            style: const TextStyle(
              color: AppColors.brand,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
