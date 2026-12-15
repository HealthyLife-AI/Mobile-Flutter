import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_radius.dart';
import '../../core/theme/app_text_styles.dart';

/// A macro value with its label in one pill ("البروتين 50 غ"), never a bare
/// number in a box labelled elsewhere (design doc §4.3).
class MacroPill extends StatelessWidget {
  const MacroPill(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.panel,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(text,
          style:
              AppTextStyles.pillLabel.copyWith(color: AppColors.textSecondary)),
    );
  }
}
