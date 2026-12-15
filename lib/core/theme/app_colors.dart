import 'package:flutter/material.dart';

/// Bảng màu chuẩn "Sơn Mài & Hoàng Kim" cho toàn hệ thống FamilyFund.
/// Thống nhất từ bản thiết kế Di Sản & Gia Tộc nhằm loại bỏ màu hardcode rời rạc.
class AppColors {
  AppColors._();

  // Canvas & Surfaces
  static const Color canvas = Color(0xFFF8F6F2);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFF3EFE9);
  static const Color surfaceHover = Color(0xFFEAE4DA);
  static const Color border = Color(0xFFE8E1D7);
  static const Color borderStrong = Color(0xFFD6CBC0);

  // Sidebar (Bright Crimson Lacquer) & Snackbar
  static const Color sidebarBg = Color(0xFFA31D22);
  static const Color sidebarSurface = Color(0xFF8B161B);
  static const Color sidebarText = Color(0xFFFFFAF4);
  static const Color sidebarMuted = Color(0xFFF3D7D2);
  static const Color sidebarActiveBg = Color(0x40FFFFFF);
  static const Color sidebarActiveText = Color(0xFFFFFFFF);
  static const Color sidebarBorder = Color(0x29FFFFFF);
  static const Color snackbarBg = Color(0xFF1F1312);

  // Brand & Semantic
  static const Color primary = Color(0xFF8B1E1E);
  static const Color primaryHover = Color(0xFF6E1515);
  static const Color primaryDeep = Color(0xFF511012);
  static const Color primarySoft = Color(0xFFF9EBEB);

  static const Color gold = Color(0xFFC69736);
  static const Color goldBright = Color(0xFFE2B75B);
  static const Color goldSoft = Color(0xFFFBF4E3);
  static const Color goldText = Color(0xFF7D560D);

  static const Color emerald = Color(0xFF157F46);
  static const Color emeraldSoft = Color(0xFFE8F6EE);
  static const Color tealLedger = Color(0xFF0F766E);

  static const Color amber = Color(0xFFB45309);
  static const Color amberSoft = Color(0xFFFEF3E2);

  static const Color danger = Color(0xFFC5221F);
  static const Color dangerSoft = Color(0xFFFCEAEA);

  // Text Ink Hierarchy
  static const Color ink = Color(0xFF1B1715);
  static const Color inkSecondary = Color(0xFF574E49);
  static const Color inkMuted = Color(0xFF7C716A);

  // Hero Gradient
  static const LinearGradient heroGradient = LinearGradient(
    colors: [Color(0xFF6E1315), Color(0xFF8B1E1E), Color(0xFF511012)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
