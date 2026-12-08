import 'package:flutter/material.dart';

/// Quy chuẩn khoảng cách & kích thước vùng chạm chuẩn (Accessibility ≥ 48px).
class AppSpacing {
  AppSpacing._();

  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 16.0;
  static const double lg = 24.0;
  static const double xl = 32.0;
  static const double pageMaxWidth = 1360.0;
  static const double kMinTouchTarget = 48.0;
}

/// Quy chuẩn bo góc thống nhất cho nút bấm, thẻ nội dung và hộp thoại.
class AppRadius {
  AppRadius._();

  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 24.0;
  static const double full = 9999.0;
}

/// Độ nổi & bóng đổ ấm áp tinh tế theo phong cách giấy dó / sơn mài.
class AppShadows {
  AppShadows._();

  static const List<BoxShadow> cardShadow = [
    BoxShadow(color: Color(0x0D1B1715), blurRadius: 3, offset: Offset(0, 1)),
    BoxShadow(color: Color(0x081B1715), blurRadius: 2, offset: Offset(0, 1)),
  ];

  static const List<BoxShadow> elevatedShadow = [
    BoxShadow(color: Color(0x1A1F1312), blurRadius: 24, offset: Offset(0, 8)),
    BoxShadow(color: Color(0x0A1F1312), blurRadius: 6, offset: Offset(0, 2)),
  ];
}
