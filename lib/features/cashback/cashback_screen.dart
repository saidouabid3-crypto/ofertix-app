import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../core/config/api_endpoints.dart';
import '../../core/errors/app_exception.dart';
import '../../core/errors/user_facing_error.dart';
import '../../core/theme/app_theme.dart';
import '../../services/api_service.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/load_error_view.dart';
import '../../widgets/skeleton_box.dart';
import '../../widgets/alvenook_app_bar.dart';

/// Cashback balance comes from GET /api/cashback. A 503 means the feature
/// is off. The phone never invents a balance.
class CashbackScreen extends StatefulWidget {
  const CashbackScreen({super.key});

  @override
  State<CashbackScreen> createState() => _CashbackScreenState();
}

class _CashbackScreenState extends State<CashbackScreen> {
  late Future<_CashbackSnapshot> _future = _load();

  Future<_CashbackSnapshot> _load() async {
    try {
      final response = await ApiService.instance
          .get(ApiEndpoints.cashback)
          .timeout(const Duration(seconds: 8));
      if (response is Map) {
        final amount = response['balance'] ?? response['amount'];
        final text = amount?.toString().trim() ?? '';
        if (text.isNotEmpty) {
          return _CashbackSnapshot.balance(text);
        }
      }
      return const _CashbackSnapshot.unavailable();
    } on NetworkException catch (error) {
      if (error.statusCode == 503) {
        return const _CashbackSnapshot.unavailable();
      }
      return _CashbackSnapshot.failed(error.message);
    } catch (error) {
      return _CashbackSnapshot.failed(error.toString());
    }
  }

  Future<void> _reload() async {
    setState(() {
      _future = _load();
    });
    await _future;
  }

  @override
  Widget build(BuildContext context) {
    final text = AppThemeColors.text(context);
    final muted = AppThemeColors.muted(context);

    return Scaffold(
      backgroundColor: AppThemeColors.background(context),
      appBar: AlvenookAppBar(title: Text('cashback.title'.tr())),
      body: RefreshIndicator(
        color: AppColors.brand,
        onRefresh: _reload,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            FutureBuilder<_CashbackSnapshot>(
              future: _future,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const SkeletonBox(height: 120, radius: 16);
                }
                final data = snapshot.data;
                if (data == null || data.failed) {
                  return LoadErrorView(
                    message: userFacingError(
                      data?.error ?? 'errors.catalogBusy',
                    ),
                    retryLabel: 'home.retry'.tr(),
                    onRetry: _reload,
                  );
                }
                if (!data.available) {
                  return EmptyStateWidget(
                    icon: Icons.savings_outlined,
                    title: 'cashback.unavailableTitle'.tr(),
                    subtitle: 'cashback.unavailableBody'.tr(),
                    actionLabel: 'home.retry'.tr(),
                    onAction: _reload,
                  );
                }
                return _Balance(amount: data.amount!);
              },
            ),
            const SizedBox(height: 20),
            Text(
              'cashback.howItWorks'.tr(),
              style: TextStyle(
                color: text,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            _Step('1', 'cashback.step1'.tr(), muted),
            _Step('2', 'cashback.step2'.tr(), muted),
            _Step('3', 'cashback.step3'.tr(), muted),
            const SizedBox(height: 8),
            EmptyStateWidget(
              icon: Icons.receipt_long_outlined,
              title: 'cashback.noHistory'.tr(),
              subtitle: 'cashback.noHistoryHint'.tr(),
            ),
          ],
        ),
      ),
    );
  }
}

class _Balance extends StatelessWidget {
  const _Balance({required this.amount});

  final String amount;

  @override
  Widget build(BuildContext context) {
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
            'cashback.available'.tr(),
            style: TextStyle(
              color: AppThemeColors.muted(context),
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            amount,
            style: TextStyle(
              color: AppThemeColors.text(context),
              fontSize: 36,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step(this.number, this.text, this.color);

  final String number;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            number,
            style: const TextStyle(
              color: AppColors.brand,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: TextStyle(color: color, height: 1.4)),
          ),
        ],
      ),
    );
  }
}

class _CashbackSnapshot {
  const _CashbackSnapshot._({
    this.amount,
    this.error,
    required this.available,
    required this.failed,
  });

  const _CashbackSnapshot.unavailable()
      : this._(available: false, failed: false);

  _CashbackSnapshot.balance(String value)
      : this._(amount: value, available: true, failed: false);

  _CashbackSnapshot.failed(String value)
      : this._(error: value, available: false, failed: true);

  final String? amount;
  final String? error;
  final bool available;
  final bool failed;
}
