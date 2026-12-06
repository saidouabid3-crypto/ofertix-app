import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// Logo mark plus the Plus Jakarta Sans wordmark and the OFFERS line.
class AlvenookLockup extends StatelessWidget {
  final double markSize;
  final double wordSize;
  final bool horizontal;
  final String? caption;

  const AlvenookLockup({
    super.key,
    this.markSize = 72,
    this.wordSize = 28,
    this.horizontal = false,
    this.caption,
  });

  @override
  Widget build(BuildContext context) {
    final wordColor = AppThemeColors.text(context);
    final muted = AppThemeColors.muted(context);
    final offersSize = horizontal ? wordSize * 0.42 : wordSize * 0.38;

    final wordmark = Column(
      crossAxisAlignment: horizontal
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Alvenook',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: wordColor,
            fontFamily: AppTheme.fontFamily,
            fontWeight: FontWeight.w700,
            fontSize: wordSize,
            height: 1,
            letterSpacing: -0.4,
          ),
        ),
        SizedBox(height: horizontal ? 3 : 6),
        ShaderMask(
          blendMode: BlendMode.srcIn,
          shaderCallback: (bounds) {
            final rect = bounds.width <= 0 || bounds.height <= 0
                ? const Rect.fromLTWH(0, 0, 1, 1)
                : bounds;
            return AppColors.orangeGradient.createShader(rect);
          },
          child: Text(
            'OFFERS',
            style: TextStyle(
              fontFamily: AppTheme.fontFamily,
              fontWeight: FontWeight.w700,
              fontSize: offersSize.clamp(9, 16),
              height: 1,
              letterSpacing: horizontal ? 2.4 : 3.6,
              color: Colors.white,
            ),
          ),
        ),
        if (caption != null && caption!.isNotEmpty) ...[
          SizedBox(height: horizontal ? 4 : 8),
          Text(
            caption!,
            textAlign: horizontal ? TextAlign.start : TextAlign.center,
            style: TextStyle(
              color: muted,
              fontSize: horizontal ? 12 : 15,
              fontWeight: FontWeight.w500,
              height: 1.3,
            ),
          ),
        ],
      ],
    );

    final mark = Image.asset(
      'assets/images/logo.png',
      width: markSize,
      height: markSize,
      filterQuality: FilterQuality.high,
      errorBuilder: (_, __, ___) =>
          SizedBox(width: markSize, height: markSize),
    );

    if (horizontal) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          mark,
          SizedBox(width: markSize > 40 ? 12 : 8),
          Flexible(child: wordmark),
        ],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        SizedBox(height: markSize > 64 ? 16 : 10),
        wordmark,
      ],
    );
  }
}

/// Orange coupon gradient used for discount percentages.
class AlvenookDiscountBadge extends StatelessWidget {
  final String label;

  const AlvenookDiscountBadge(this.label, {super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        gradient: AppColors.orangeGradient,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          height: 1,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// Filled call-to-action. The fill is the coupon gradient, not the brand mark.
class AlvenookCta extends StatelessWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final double height;
  final double radius;

  const AlvenookCta({
    super.key,
    required this.child,
    required this.onPressed,
    this.height = 48,
    this.radius = 12,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: enabled ? AppColors.orangeGradient : null,
        color: enabled ? null : AppColors.highlight.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: Colors.white,
          disabledForegroundColor: Colors.white,
          minimumSize: Size(64, height),
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radius),
          ),
        ),
        child: child,
      ),
    );
  }
}
