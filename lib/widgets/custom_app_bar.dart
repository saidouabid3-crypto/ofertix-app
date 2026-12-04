import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import './alvenook_app_bar.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final VoidCallback? onSearch;
  final VoidCallback? onProfile;

  const CustomAppBar({
    super.key,
    required this.title,
    this.onSearch,
    this.onProfile,
  });

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    return AlvenookAppBar(
      backgroundColor: AppThemeColors.background(context),
      foregroundColor: AppThemeColors.text(context),
      elevation: 0,
      centerTitle: false,
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 20),
      ),
      actions: [
        IconButton(
          onPressed: onSearch,
          icon: Icon(Icons.search_rounded, color: AppThemeColors.text(context)),
        ),
        IconButton(
          onPressed: onProfile,
          icon: Icon(Icons.person_outline_rounded, color: AppThemeColors.text(context)),
        ),
      ],
    );
  }
}
