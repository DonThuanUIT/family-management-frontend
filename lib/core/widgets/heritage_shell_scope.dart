import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Cho phép các màn hình con nhận biết đang nằm trong [HeritageAppShell]
/// (từ `ShellRoute`) để không render trùng [HeritageNavBar] hoặc [HeritageBottomNavBar],
/// đồng thời vẫn giữ nguyên thanh điều hướng khi widget test pump màn hình độc lập.
class HeritageShellScope extends InheritedWidget {
  final bool isInsideShell;

  const HeritageShellScope({
    super.key,
    required this.isInsideShell,
    required super.child,
  });

  static bool isInside(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<HeritageShellScope>();
    return scope?.isInsideShell ?? false;
  }

  /// Trả về `null` nếu đang nằm trong [HeritageAppShell], ngược lại trả về [fallback].
  static PreferredSizeWidget? appBarOrNull(
    BuildContext context,
    PreferredSizeWidget fallback,
  ) {
    return isInside(context) ? null : fallback;
  }

  /// Trả về [Colors.transparent] khi màn hình nằm trong [HeritageAppShell]
  /// để lớp nền Trống đồng của shell hiển thị xuyên suốt; ngược lại trả về [fallback].
  static Color scaffoldBackgroundColor(
    BuildContext context, [
    Color fallback = AppColors.canvas,
  ]) {
    return isInside(context) ? Colors.transparent : fallback;
  }

  @override
  bool updateShouldNotify(HeritageShellScope oldWidget) =>
      isInsideShell != oldWidget.isInsideShell;
}
