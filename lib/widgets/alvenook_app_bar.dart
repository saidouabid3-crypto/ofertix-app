import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_theme.dart';

/// App bar whose default face is the purple-to-blue mark.
///
/// Near-black bars (camera, reels, video) keep the color they were given.
class AlvenookAppBar extends StatelessWidget implements PreferredSizeWidget {
  final Widget? leading;
  final bool automaticallyImplyLeading;
  final Widget? title;
  final List<Widget>? actions;
  final Widget? flexibleSpace;
  final PreferredSizeWidget? bottom;
  final double? elevation;
  final double? scrolledUnderElevation;
  final Color? shadowColor;
  final Color? surfaceTintColor;
  final ShapeBorder? shape;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final IconThemeData? iconTheme;
  final IconThemeData? actionsIconTheme;
  final bool? centerTitle;
  final double? titleSpacing;
  final double? toolbarHeight;
  final double? leadingWidth;
  final TextStyle? titleTextStyle;
  final SystemUiOverlayStyle? systemOverlayStyle;
  final bool forceMaterialTransparency;
  final Clip? clipBehavior;
  final bool primary;

  const AlvenookAppBar({
    super.key,
    this.leading,
    this.automaticallyImplyLeading = true,
    this.title,
    this.actions,
    this.flexibleSpace,
    this.bottom,
    this.elevation,
    this.scrolledUnderElevation,
    this.shadowColor,
    this.surfaceTintColor,
    this.shape,
    this.backgroundColor,
    this.foregroundColor,
    this.iconTheme,
    this.actionsIconTheme,
    this.centerTitle,
    this.titleSpacing,
    this.toolbarHeight,
    this.leadingWidth,
    this.titleTextStyle,
    this.systemOverlayStyle,
    this.forceMaterialTransparency = false,
    this.clipBehavior,
    this.primary = true,
  });

  bool get _branded {
    final color = backgroundColor;
    if (color == null || color.a < 0.2) return true;
    if (color == AppColors.canvasDark ||
        color == AppColors.background ||
        color == AppColors.dark ||
        color == AppColors.surfaceDark) {
      return true;
    }
    return color.computeLuminance() >= 0.08;
  }

  @override
  Size get preferredSize => Size.fromHeight(
    (toolbarHeight ?? kToolbarHeight) + (bottom?.preferredSize.height ?? 0),
  );

  @override
  Widget build(BuildContext context) {
    final branded = _branded;
    final titleStyle = const TextStyle(
      color: Colors.white,
      fontFamily: 'PlusJakartaSans',
      fontWeight: FontWeight.w700,
      fontSize: 17,
    );

    return AppBar(
      leading: leading,
      automaticallyImplyLeading: automaticallyImplyLeading,
      title: title,
      actions: actions,
      flexibleSpace: branded
          ? Container(
              decoration: const BoxDecoration(
                gradient: AppColors.primaryGradient,
              ),
            )
          : flexibleSpace,
      bottom: bottom,
      elevation: elevation ?? 0,
      scrolledUnderElevation: scrolledUnderElevation ?? 0,
      shadowColor: shadowColor,
      surfaceTintColor: branded ? Colors.transparent : surfaceTintColor,
      shape: shape,
      backgroundColor: branded ? Colors.transparent : backgroundColor,
      foregroundColor: branded ? Colors.white : foregroundColor,
      iconTheme: branded
          ? const IconThemeData(color: Colors.white)
          : iconTheme,
      actionsIconTheme: branded
          ? const IconThemeData(color: Colors.white)
          : actionsIconTheme,
      centerTitle: centerTitle,
      titleSpacing: titleSpacing,
      toolbarHeight: toolbarHeight,
      leadingWidth: leadingWidth,
      titleTextStyle: branded ? titleStyle : titleTextStyle,
      systemOverlayStyle: branded
          ? SystemUiOverlayStyle.light
          : systemOverlayStyle,
      forceMaterialTransparency: forceMaterialTransparency,
      clipBehavior: clipBehavior,
      primary: primary,
    );
  }
}
