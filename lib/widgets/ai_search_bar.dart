import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

class AISearchBar extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String>? onSubmitted;
  final VoidCallback? onAiTap;
  final String? hintText;

  const AISearchBar({
    super.key,
    required this.controller,
    this.onSubmitted,
    this.onAiTap,
    this.hintText,
  });

  @override
  Widget build(BuildContext context) {
    final text = AppThemeColors.text(context);
    final muted = AppThemeColors.muted(context);
    final surface = AppThemeColors.surface(context);
    final border = AppThemeColors.border(context);

    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          const SizedBox(width: 12),
          Icon(Icons.search_rounded, color: muted, size: 20),
          Expanded(
            child: TextField(
              controller: controller,
              style: TextStyle(
                color: text,
                fontSize: 15,
                fontWeight: FontWeight.w500,
              ),
              textInputAction: TextInputAction.search,
              onSubmitted: onSubmitted,
              decoration: const InputDecoration(
                isCollapsed: true,
                filled: false,
                fillColor: Colors.transparent,
                contentPadding: EdgeInsets.symmetric(horizontal: 10),
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
              ).copyWith(hintText: hintText ?? 'home.searchHint'.tr()),
            ),
          ),
          IconButton(
            onPressed: onAiTap,
            icon: Icon(Icons.arrow_forward_rounded, color: text, size: 20),
          ),
        ],
      ),
    );
  }
}
