import 'package:flutter/material.dart';

import '../alvenook_brand.dart';

/// Kept so older call sites still compile. Renders the Alvenook lockup.
class OfertixLogoMark extends StatelessWidget {
  final double size;
  final bool showText;
  final String subtitle;

  const OfertixLogoMark({
    super.key,
    this.size = 46,
    this.showText = true,
    this.subtitle = 'OFFERS',
  });

  @override
  Widget build(BuildContext context) {
    if (!showText) {
      return Image.asset(
        'assets/images/logo.png',
        width: size,
        height: size,
        filterQuality: FilterQuality.high,
      );
    }
    return AlvenookLockup(
      markSize: size,
      wordSize: size * 0.5,
      horizontal: true,
      caption: subtitle == 'OFFERS' ? null : subtitle,
    );
  }
}
