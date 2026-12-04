import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../widgets/alvenook_brand.dart';
import 'onboarding_provider.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => OnboardingProvider(),
      child: Consumer<OnboardingProvider>(
        builder: (context, provider, child) {
          final border = AppThemeColors.border(context);
          final last = provider.currentPage == 2;

          return Scaffold(
            backgroundColor: AppThemeColors.background(context),
            body: SafeArea(
              child: Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 8, 20, 0),
                    child: AlvenookLockup(
                      horizontal: true,
                      markSize: 36,
                      wordSize: 16,
                    ),
                  ),
                  Expanded(
                    child: PageView(
                      controller: provider.controller,
                      onPageChanged: provider.updatePage,
                      children: const [
                        _Page(
                          icon: Icons.auto_awesome_rounded,
                          titleKey: 'onboarding.title1',
                          subtitleKey: 'onboarding.subtitle1',
                        ),
                        _Page(
                          icon: Icons.storefront_rounded,
                          titleKey: 'onboarding.title2',
                          subtitleKey: 'onboarding.subtitle2',
                        ),
                        _Page(
                          icon: Icons.notifications_active_outlined,
                          titleKey: 'onboarding.title3',
                          subtitleKey: 'onboarding.subtitle3',
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: Row(
                      children: [
                        Row(
                          children: List.generate(3, (index) {
                            final active = provider.currentPage == index;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              margin: const EdgeInsetsDirectional.only(end: 6),
                              width: active ? 22 : 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: active ? AppColors.brand : border,
                                borderRadius: BorderRadius.circular(20),
                              ),
                            );
                          }),
                        ),
                        const Spacer(),
                        ElevatedButton(
                          onPressed: () async {
                            if (provider.currentPage < 2) {
                              provider.nextPage();
                              return;
                            }
                            await provider.finish();
                            if (!context.mounted) return;
                            Navigator.pushReplacementNamed(
                              context,
                              '/country-selection',
                            );
                          },
                          child: Text(
                            last
                                ? 'onboarding.start'.tr()
                                : 'onboarding.next'.tr(),
                          ),
                        ),
                      ],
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

class _Page extends StatelessWidget {
  final IconData icon;
  final String titleKey;
  final String subtitleKey;

  const _Page({
    required this.icon,
    required this.titleKey,
    required this.subtitleKey,
  });

  @override
  Widget build(BuildContext context) {
    final text = AppThemeColors.text(context);
    final muted = AppThemeColors.muted(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              gradient: AppColors.primaryGradient,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Icon(icon, size: 40, color: Colors.white),
          ),
          const SizedBox(height: 28),
          Text(
            titleKey.tr(),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 26,
              height: 1.2,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              color: text,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            subtitleKey.tr(),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              height: 1.45,
              fontWeight: FontWeight.w500,
              color: muted,
            ),
          ),
        ],
      ),
    );
  }
}
