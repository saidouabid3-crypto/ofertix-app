import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Alvenook palette, taken from the teal logo.
///
/// Primary is #00675C, pressed is #004E46, and the soft canvas is #E6F4F2.
/// Text on primary is white. The older orange and purple names point at
/// these teals so existing screens follow the same identity.
class AppColors {
  static const Color brand = Color(0xFF00675C);
  static const Color brandPressed = Color(0xFF004E46);
  static const Color brandSoft = Color(0xFFE6F4F2);

  /// Status accent for “wait” and caution. Blue, so it stays distinct from
  /// the teal brand, the green success, and the red error.
  static const Color caution = Color(0xFF1D4E89);
  static const Color accentBlue = caution;
  static const Color highlight = brand;
  static const Color highlightSoft = Color(0xFF1A9A8C);

  static const Color ink = Color(0xFF10211E);
  static const Color secondaryText = Color(0xFF3E5551);
  static const Color mutedText = Color(0xFF6A7F7B);
  static const Color line = Color(0xFFD5E6E3);
  static const Color canvas = Color(0xFFE6F4F2);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color good = Color(0xFF0E9F6E);
  static const Color danger = Color(0xFFE11D48);

  static const Color canvasDark = Color(0xFF071412);
  static const Color surfaceDark = Color(0xFF10211E);
  static const Color surfaceDark2 = Color(0xFF17302B);
  static const Color lineDark = Color(0xFF2C4540);
  static const Color textDark = Color(0xFFF3F7F6);
  static const Color mutedDark = Color(0xFFA8B8B4);

  // Names kept so existing screens pick up the new palette.
  static const Color primary = brand;
  static const Color secondary = brandPressed;
  static const Color teal = brand;
  static const Color emerald = good;
  static const Color orange = highlight;
  static const Color orange2 = highlightSoft;
  static const Color redOrange = highlight;
  static const Color yellow = highlightSoft;
  static const Color red = danger;
  static const Color green = good;

  static const Color background = canvasDark;
  static const Color background2 = surfaceDark;
  static const Color dark = canvasDark;
  static const Color card = surfaceDark;
  static const Color card2 = surfaceDark2;
  static const Color glass = Color(0xCC171B22);
  static const Color border = Color(0x332A303A);
  static const Color white = Color(0xFFFFFFFF);
  static const Color text = textDark;
  static const Color gray = mutedDark;
  static const Color muted = mutedText;
  static const Color input = surfaceDark2;
  static const Color inputBorder = lineDark;

  static const Color lightBackground = canvas;
  static const Color lightBackground2 = surface;
  static const Color lightSurface = surface;
  static const Color lightCard = surface;
  static const Color lightCard2 = canvas;
  static const Color lightGlass = Color(0xF2FFFFFF);
  static const Color lightBorder = line;
  static const Color lightGray = secondaryText;
  static const Color lightText = ink;

  static const LinearGradient orangeGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [highlightSoft, brandPressed],
  );
  static const LinearGradient darkGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [surfaceDark, canvasDark],
  );

  /// Teal mark. Use this for headers and primary surfaces.
  static const LinearGradient primaryGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [brandPressed, highlightSoft],
  );
  static const LinearGradient logoGradient = primaryGradient;
  static const LinearGradient lightGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [surface, canvas],
  );
}

class AppThemeColors {
  AppThemeColors._();

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color background(BuildContext context) =>
      isDark(context) ? AppColors.canvasDark : AppColors.canvas;

  static Color surface(BuildContext context) =>
      isDark(context) ? AppColors.surfaceDark : AppColors.surface;

  static Color surfaceSoft(BuildContext context) =>
      isDark(context) ? AppColors.surfaceDark2 : AppColors.canvas;

  static Color text(BuildContext context) =>
      isDark(context) ? AppColors.textDark : AppColors.ink;

  static Color muted(BuildContext context) =>
      isDark(context) ? AppColors.mutedDark : AppColors.secondaryText;

  static Color border(BuildContext context) =>
      isDark(context) ? AppColors.lineDark : AppColors.line;

  static Color shadow(BuildContext context) =>
      Colors.black.withValues(alpha: isDark(context) ? 0.28 : 0.04);

  static LinearGradient pageGradient(BuildContext context) =>
      isDark(context) ? AppColors.darkGradient : AppColors.lightGradient;
}

class AppTheme {
  static const String fontFamily = 'PlusJakartaSans';

  static ThemeData get lightTheme => _theme(Brightness.light);
  static ThemeData get darkTheme => _theme(Brightness.dark);

  static ThemeData _theme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: AppColors.brand,
      onPrimary: AppColors.white,
      secondary: AppColors.brandPressed,
      onSecondary: AppColors.white,
      tertiary: AppColors.caution,
      onTertiary: AppColors.white,
      error: AppColors.danger,
      onError: AppColors.white,
      surface: isDark ? AppColors.surfaceDark : AppColors.surface,
      onSurface: isDark ? AppColors.textDark : AppColors.ink,
    );
    final textTheme = _textTheme(scheme);
    final radius = BorderRadius.circular(12);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      fontFamily: fontFamily,
      scaffoldBackgroundColor: isDark ? AppColors.canvasDark : AppColors.canvas,
      colorScheme: scheme,
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      dividerColor: isDark ? AppColors.lineDark : AppColors.line,
      splashFactory: InkSparkle.splashFactory,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: ZoomPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: isDark ? AppColors.canvasDark : AppColors.canvas,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge,
        iconTheme: IconThemeData(color: scheme.onSurface),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.brand,
          foregroundColor: AppColors.white,
          disabledBackgroundColor: AppColors.brand.withValues(alpha: 0.45),
          disabledForegroundColor: AppColors.white,
          elevation: 0,
          minimumSize: const Size(64, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: textTheme.labelLarge?.copyWith(
            color: AppColors.white,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: scheme.onSurface,
          minimumSize: const Size(64, 48),
          side: BorderSide(color: isDark ? AppColors.lineDark : AppColors.line),
          shape: RoundedRectangleBorder(borderRadius: radius),
          textStyle: textTheme.labelLarge,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.brand,
          textStyle: textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? AppColors.surfaceDark : AppColors.surface,
        hintStyle: textTheme.bodyMedium?.copyWith(
          color: isDark ? AppColors.mutedDark : AppColors.mutedText,
          fontWeight: FontWeight.w500,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: isDark ? AppColors.lineDark : AppColors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: isDark ? AppColors.lineDark : AppColors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius,
          borderSide: const BorderSide(color: AppColors.brand, width: 1.4),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surface,
        selectedColor: AppColors.brand,
        disabledColor: isDark ? AppColors.surfaceDark2 : AppColors.canvas,
        labelStyle: textTheme.labelLarge!.copyWith(color: scheme.onSurface),
        secondaryLabelStyle: textTheme.labelLarge!.copyWith(
          color: AppColors.white,
        ),
        side: BorderSide(color: isDark ? AppColors.lineDark : AppColors.line),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 8),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? AppColors.surfaceDark2 : AppColors.ink,
        contentTextStyle: textTheme.bodyMedium?.copyWith(color: AppColors.white),
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
      dividerTheme: DividerThemeData(
        color: isDark ? AppColors.lineDark : AppColors.line,
        thickness: 1,
        space: 1,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.brand,
      ),
    );
  }

  static TextTheme _textTheme(ColorScheme scheme) {
    TextStyle style(
      double size,
      FontWeight weight, {
      double height = 1.35,
      double letterSpacing = 0,
      Color? color,
    }) {
      return TextStyle(
        fontFamily: fontFamily,
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: letterSpacing,
        color: color ?? scheme.onSurface,
      );
    }

    final muted = scheme.brightness == Brightness.dark
        ? AppColors.mutedDark
        : AppColors.secondaryText;

    return TextTheme(
      displaySmall: style(28, FontWeight.w800, height: 1.15, letterSpacing: -0.6),
      headlineMedium: style(22, FontWeight.w700, height: 1.2, letterSpacing: -0.4),
      titleLarge: style(17, FontWeight.w700, height: 1.25, letterSpacing: -0.3),
      titleMedium: style(15, FontWeight.w600, height: 1.3),
      bodyLarge: style(15, FontWeight.w500, height: 1.45),
      bodyMedium: style(14, FontWeight.w500, height: 1.45),
      bodySmall: style(12, FontWeight.w500, height: 1.35, color: muted),
      labelLarge: style(13, FontWeight.w600, height: 1.2),
      labelMedium: style(12, FontWeight.w600, height: 1.2),
      labelSmall: style(11, FontWeight.w600, height: 1.2, color: muted),
    );
  }
}
