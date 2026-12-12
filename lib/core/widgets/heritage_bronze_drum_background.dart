import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Lớp nền hoa văn Trống đồng Đông Sơn chìm (sắc đỏ huyết dụ trên giấy ngà)
/// dành cho toàn bộ hệ thống FamilyFund, tự động điều chỉnh độ mờ và vị trí
/// theo từng nhóm màn hình để vừa đậm bản sắc vừa giữ độ rõ nét số liệu.
class HeritageBronzeDrumBackground extends StatelessWidget {
  static const String assetPath = 'assets/images/trong_dong_watermark.png';
  static const Color defaultCrimsonTint = AppColors.primary;

  final Widget child;
  final Color backgroundColor;
  final Color tintColor;
  final double opacity;
  final Alignment alignment;
  final double desktopMaxSize;
  final double mobileWidthFactor;
  final Offset offset;
  final bool useMaxDimension;

  const HeritageBronzeDrumBackground({
    super.key,
    required this.child,
    this.backgroundColor = AppColors.canvas,
    this.tintColor = defaultCrimsonTint,
    this.opacity = 0.18,
    this.alignment = Alignment.center,
    this.desktopMaxSize = 980.0,
    this.mobileWidthFactor = 1.15,
    this.offset = Offset.zero,
    this.useMaxDimension = false,
  });

  static bool _isDenseDataRoute(String route) {
    return route.startsWith('/finance/') ||
        route.startsWith('/reports') ||
        route.startsWith('/audit-logs') ||
        route.startsWith('/roles') ||
        route.startsWith('/admin/') ||
        route == '/contributions' ||
        route.startsWith('/contributions/reconcile') ||
        route.startsWith('/bank-reconciliation') ||
        route.startsWith('/join-requests') ||
        route.startsWith('/clan-invites') ||
        route.startsWith('/members/import');
  }

  /// Chọn mức độ hiển thị Trống đồng phù hợp với từng route trong [HeritageAppShell]:
  /// - Mọi route đều căn giữa đối xứng (`Alignment.center`) với kích thước lớn làm nền di sản.
  /// - Màn hình phả hệ (`/home`): phóng to hơn và đậm nét làm điểm nhấn trung tâm.
  /// - Màn hình bảng số liệu / quản trị: giữ chính giữa nhưng dịu độ mờ hơn để tránh rối số liệu.
  factory HeritageBronzeDrumBackground.forRoute({
    Key? key,
    required String route,
    required Widget child,
  }) {
    if (_isDenseDataRoute(route)) {
      return HeritageBronzeDrumBackground(
        key: key,
        opacity: 0.17,
        alignment: Alignment.center,
        desktopMaxSize: 980.0,
        child: child,
      );
    }
    if (route == '/home') {
      return HeritageBronzeDrumBackground(
        key: key,
        opacity: 0.20,
        alignment: Alignment.center,
        desktopMaxSize: 1040.0,
        child: child,
      );
    }
    return HeritageBronzeDrumBackground(
      key: key,
      opacity: 0.18,
      alignment: Alignment.center,
      desktopMaxSize: 980.0,
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: backgroundColor,
      child: ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            Positioned.fill(
              child: IgnorePointer(
                child: RepaintBoundary(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final maxW = constraints.maxWidth.isFinite
                          ? constraints.maxWidth
                          : 1200.0;
                      final maxH = constraints.maxHeight.isFinite
                          ? constraints.maxHeight
                          : 800.0;
                      final size = maxW >= 900
                          ? (useMaxDimension
                                ? math
                                      .max(maxW * 0.98, maxH * 1.18)
                                      .clamp(480.0, desktopMaxSize)
                                : math
                                      .min(maxW * 0.90, maxH * 1.10)
                                      .clamp(360.0, desktopMaxSize))
                          : (maxW * mobileWidthFactor).clamp(280.0, 560.0);

                      return Align(
                        alignment: alignment,
                        child: Transform.translate(
                          offset: offset,
                          child: OverflowBox(
                            minWidth: size,
                            maxWidth: size,
                            minHeight: size,
                            maxHeight: size,
                            alignment: Alignment.center,
                            child: Opacity(
                              opacity: opacity,
                              child: Image.asset(
                                assetPath,
                                width: size,
                                height: size,
                                fit: BoxFit.contain,
                                color: tintColor,
                                colorBlendMode: BlendMode.srcIn,
                                filterQuality: FilterQuality.medium,
                                errorBuilder: (_, _, _) =>
                                    const SizedBox.shrink(),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}

/// Lớp phủ hoa văn Trống đồng không đổi màu nền gốc, dùng cho các panel sơn mài / đỏ huyết dụ.
class BronzeDrumPanelOverlay extends StatelessWidget {
  final Color tintColor;
  final double opacity;
  final Alignment alignment;
  final double size;
  final Offset offset;

  const BronzeDrumPanelOverlay({
    super.key,
    this.tintColor = AppColors.goldBright,
    this.opacity = 0.14,
    this.alignment = Alignment.center,
    this.size = 460.0,
    this.offset = Offset.zero,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: RepaintBoundary(
          child: Align(
            alignment: alignment,
            child: Transform.translate(
              offset: offset,
              child: OverflowBox(
                minWidth: size,
                maxWidth: size,
                minHeight: size,
                maxHeight: size,
                alignment: Alignment.center,
                child: Opacity(
                  opacity: opacity,
                  child: Image.asset(
                    HeritageBronzeDrumBackground.assetPath,
                    width: size,
                    height: size,
                    fit: BoxFit.contain,
                    color: tintColor,
                    colorBlendMode: BlendMode.srcIn,
                    filterQuality: FilterQuality.medium,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
