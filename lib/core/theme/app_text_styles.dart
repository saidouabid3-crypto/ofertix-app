import 'package:flutter/material.dart';

import 'app_theme.dart';

class AppTextStyles {
  static const String _font = AppTheme.fontFamily;

  static const TextStyle display = TextStyle(
    fontFamily: _font,
    fontSize: 28,
    height: 1.15,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.6,
  );

  static const TextStyle title = TextStyle(
    fontFamily: _font,
    fontSize: 22,
    height: 1.2,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.4,
  );

  static const TextStyle headline = TextStyle(
    fontFamily: _font,
    fontSize: 17,
    height: 1.25,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.3,
  );

  static const TextStyle subtitle = TextStyle(
    fontFamily: _font,
    fontSize: 15,
    height: 1.3,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle body = TextStyle(
    fontFamily: _font,
    fontSize: 15,
    height: 1.45,
    fontWeight: FontWeight.w500,
  );

  static const TextStyle label = TextStyle(
    fontFamily: _font,
    fontSize: 13,
    height: 1.2,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle small = TextStyle(
    fontFamily: _font,
    fontSize: 12,
    height: 1.35,
    fontWeight: FontWeight.w500,
  );

  static const TextStyle micro = TextStyle(
    fontFamily: _font,
    fontSize: 11,
    height: 1.2,
    fontWeight: FontWeight.w600,
  );
}
