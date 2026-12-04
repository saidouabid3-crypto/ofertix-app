import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

class BottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const BottomNav({super.key, required this.currentIndex, required this.onTap});

  static const _icons = [
    Icons.home_outlined,
    Icons.qr_code_scanner_rounded,
    Icons.dynamic_feed_outlined,
    Icons.sell_outlined,
    Icons.auto_awesome_outlined,
  ];

  static const _activeIcons = [
    Icons.home_rounded,
    Icons.qr_code_scanner_rounded,
    Icons.dynamic_feed_rounded,
    Icons.sell_rounded,
    Icons.auto_awesome_rounded,
  ];

  static const _labelKeys = [
    'common.home',
    'common.scan',
    'common.feed',
    'common.sell',
    'common.ai',
  ];

  @override
  Widget build(BuildContext context) {
    final surface = AppThemeColors.surface(context);
    final border = AppThemeColors.border(context);
    final inactive = AppThemeColors.muted(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: surface,
        border: Border(top: BorderSide(color: border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: List.generate(5, (i) {
              final selected = currentIndex == i;
              final color = selected ? AppColors.brand : inactive;
              return Expanded(
                child: InkWell(
                  onTap: () => onTap(i),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: selected ? 18 : 0,
                        height: 3,
                        margin: const EdgeInsets.only(bottom: 4),
                        decoration: BoxDecoration(
                          gradient: selected ? AppColors.primaryGradient : null,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                      Icon(
                        selected ? _activeIcons[i] : _icons[i],
                        color: color,
                        size: 22,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _labelKeys[i].tr(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: color,
                          fontSize: 10,
                          fontWeight: selected
                              ? FontWeight.w700
                              : FontWeight.w600,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
