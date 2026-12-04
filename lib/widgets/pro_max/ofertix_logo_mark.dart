import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

class OfertixLogoMark extends StatelessWidget {
  final double size;
  final bool showText;
  final String subtitle;

  const OfertixLogoMark({
    super.key,
    this.size = 46,
    this.showText = true,
    this.subtitle = 'Deals, AI & shopping',
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppColors.white : AppColors.lightText;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset(
          'assets/images/logo.png',
          width: size,
          height: size,
          filterQuality: FilterQuality.high,
        ),
        if (showText) ...[
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Alvenook',
                style: TextStyle(
                  color: textColor,
                  fontSize: 23,
                  height: 1,
                  fontFamily: 'Montserrat',
                  fontWeight: FontWeight.w700,
                  letterSpacing: -.4,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: TextStyle(
                  color: isDark ? AppColors.gray : AppColors.lightGray,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
