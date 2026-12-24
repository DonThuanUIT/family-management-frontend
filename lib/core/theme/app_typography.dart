import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Hệ thống kiểu chữ tối ưu dấu tiếng Việt cho toàn bộ ứng dụng FamilyFund.
class AppTypography {
  AppTypography._();

  static const String sans = 'Be Vietnam Pro';
  // Display/headline typography is unified on Be Vietnam Pro for consistent Vietnamese diacritics.
  static const String serif = sans;
  static const String monoFamily = 'JetBrains Mono';

  /// Xây dựng TextTheme chuẩn với chiều cao dòng thoáng cho dấu tiếng Việt.
  static TextTheme buildTextTheme() {
    return const TextTheme(
      displayLarge: TextStyle(
        fontFamily: serif,
        fontSize: 36,
        fontWeight: FontWeight.w700,
        height: 1.35,
        letterSpacing: -0.4,
        color: AppColors.ink,
      ),
      displayMedium: TextStyle(
        fontFamily: serif,
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 1.35,
        letterSpacing: -0.3,
        color: AppColors.ink,
      ),
      headlineLarge: TextStyle(
        fontFamily: serif,
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 1.4,
        letterSpacing: -0.2,
        color: AppColors.ink,
      ),
      headlineMedium: TextStyle(
        fontFamily: serif,
        fontSize: 20,
        fontWeight: FontWeight.w700,
        height: 1.4,
        color: AppColors.ink,
      ),
      headlineSmall: TextStyle(
        fontFamily: serif,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        height: 1.45,
        color: AppColors.ink,
      ),
      titleLarge: TextStyle(
        fontFamily: sans,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        height: 1.45,
        color: AppColors.ink,
      ),
      titleMedium: TextStyle(
        fontFamily: sans,
        fontSize: 16,
        fontWeight: FontWeight.w600,
        height: 1.5,
        color: AppColors.ink,
      ),
      titleSmall: TextStyle(
        fontFamily: sans,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.45,
        color: AppColors.ink,
      ),
      bodyLarge: TextStyle(
        fontFamily: sans,
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: AppColors.ink,
      ),
      bodyMedium: TextStyle(
        fontFamily: sans,
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: AppColors.ink,
      ),
      bodySmall: TextStyle(
        fontFamily: sans,
        fontSize: 12.5,
        fontWeight: FontWeight.w400,
        height: 1.35,
        color: AppColors.inkSecondary,
      ),
      labelLarge: TextStyle(
        fontFamily: sans,
        fontSize: 14,
        fontWeight: FontWeight.w600,
        height: 1.35,
        color: AppColors.ink,
      ),
      labelMedium: TextStyle(
        fontFamily: sans,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        height: 1.3,
        color: AppColors.inkSecondary,
      ),
      labelSmall: TextStyle(
        fontFamily: sans,
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        height: 1.3,
        letterSpacing: 0.3,
        color: AppColors.inkMuted,
      ),
    );
  }

  /// Kiểu chữ đơn cách có căn thẳng hàng cột số (tiền tệ VNĐ, mã GD, SHA-256).
  static TextStyle mono({
    double fontSize = 13,
    FontWeight fontWeight = FontWeight.w600,
    Color? color,
    double? height,
  }) {
    return TextStyle(
      fontFamily: monoFamily,
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color ?? AppColors.ink,
      height: height ?? 1.4,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }
}
