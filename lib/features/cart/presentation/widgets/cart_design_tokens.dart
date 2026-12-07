import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';

abstract final class CartDesignTokens {
  static const Color pageBackground = AppColors.servicePageBackground;
  static const Color surface = Color(0xFFFFFFFF);
  static const Color primary = AppColors.primary;
  static const Color primaryEnd = AppColors.serviceCtaGradStart;
  static const Color price = AppColors.serviceButtonRed;
  static const Color danger = Color(0xFFD6453D);
  static const Color dangerSurface = Color(0xFFFFE8E5);
  static const Color summary = Color(0xFFFE273D);
  static const Color muted = Color(0xFF8E8E93);
  static const Color faint = Color(0xFFE3E7EC);
  static const Color memberGold = Color(0xFFD7B480);
  static const Color controlBackground = Color(0xFFF4F5F7);

  static const double pageWidth = 440;
  static const double panelRadius = 14;
  static const double cardRadius = 14;
}
