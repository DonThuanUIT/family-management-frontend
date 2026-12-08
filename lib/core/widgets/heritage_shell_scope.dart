import 'package:flutter/material.dart';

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

  @override
  bool updateShouldNotify(HeritageShellScope oldWidget) =>
      isInsideShell != oldWidget.isInsideShell;
}
