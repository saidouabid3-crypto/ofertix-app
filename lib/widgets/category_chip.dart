import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

class CategoryChip extends StatelessWidget {
  final String category;
  final bool selected;
  final VoidCallback? onTap;

  const CategoryChip({
    super.key,
    required this.category,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ink = AppThemeColors.text(context);
    final canvas = AppThemeColors.background(context);
    final surface = AppThemeColors.surface(context);
    final border = AppThemeColors.border(context);

    return ChoiceChip(
      label: Text(category),
      selected: selected,
      onSelected: (_) => onTap?.call(),
      selectedColor: ink,
      backgroundColor: surface,
      side: BorderSide(color: selected ? ink : border),
      labelStyle: TextStyle(
        color: selected ? canvas : ink,
        fontWeight: FontWeight.w600,
        fontSize: 13,
      ),
      shape: const StadiumBorder(),
    );
  }
}
