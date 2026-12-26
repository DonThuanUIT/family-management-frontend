import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import 'genealogy_tree_connectors.dart';

import '../../../../core/l10n/app_translator.dart';

/// Khung xương tải dữ liệu (Skeleton Loading) cho Cây Phả Hệ Trực Quan
/// chuẩn "Sơn Mài & Hoàng Kim", ngăn hiển thị nhầm cây mặc định khi mới đăng nhập.
class GenealogyTreeSkeleton extends StatefulWidget {
  final bool isWide;

  const GenealogyTreeSkeleton({super.key, required this.isWide});

  @override
  State<GenealogyTreeSkeleton> createState() => _GenealogyTreeSkeletonState();
}

class _GenealogyTreeSkeletonState extends State<GenealogyTreeSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _bone(
    double t, {
    double? width,
    required double height,
    double radius = 8,
  }) {
    final shift = -1.6 + t * 3.2;
    const colors = [Color(0xFFEFE7DC), Color(0xFFFAF5EE), Color(0xFFEFE7DC)];

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment(shift - 0.8, -0.2),
          end: Alignment(shift + 0.8, 0.2),
          colors: colors,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        return Column(
          key: const ValueKey('genealogy-tree-skeleton'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildToolbarSkeleton(t),
            Expanded(
              child: ColoredBox(
                color: Colors.transparent,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: const _SkeletonDotGridPainter(),
                      ),
                    ),
                    SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 24,
                      ),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildLoadingPill(),
                            const SizedBox(height: 18),
                            _buildRootCardSkeleton(t),
                            if (widget.isWide)
                              _buildDesktopBranchesSkeleton(t)
                            else
                              _buildMobileBranchSkeleton(t),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 20,
                      right: 20,
                      child: Container(
                        width: widget.isWide ? 168 : 128,
                        height: 42,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: AppColors.border),
                          boxShadow: AppShadows.elevatedShadow,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            for (int i = 0; i < (widget.isWide ? 4 : 3); i++)
                              _bone(t, width: 18, height: 18, radius: 9),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildToolbarSkeleton(double t) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1120),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _bone(t, width: 24, height: 24, radius: 6),
                        const SizedBox(width: 10),
                        _bone(
                          t,
                          width: widget.isWide ? 220 : 170,
                          height: 22,
                          radius: 6,
                        ),
                      ],
                    ),
                    if (widget.isWide)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _bone(t, width: 132, height: 36, radius: 8),
                          const SizedBox(width: 8),
                          _bone(t, width: 168, height: 36, radius: 8),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _bone(
                      t,
                      width: widget.isWide ? 320 : double.infinity,
                      height: 40,
                      radius: 10,
                    ),
                    _bone(t, width: 136, height: 40, radius: 10),
                    _bone(t, width: 110, height: 40, radius: 10),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingPill() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.cardShadow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
          SizedBox(width: 8),
          Flexible(
            child: Text(
              appTr('Đang tải cấu trúc cây phả hệ dòng họ...'),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRootCardSkeleton(double t) {
    return Container(
      width: widget.isWide ? 312 : 300,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFE6B84D).withValues(alpha: 0.65),
          width: 1.5,
        ),
        boxShadow: AppShadows.elevatedShadow,
      ),
      child: Row(
        children: [
          _bone(t, width: 54, height: 54, radius: 27),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _bone(t, width: 72, height: 20, radius: 6),
                const SizedBox(height: 6),
                _bone(t, width: 146, height: 16, radius: 5),
                const SizedBox(height: 6),
                _bone(t, width: 92, height: 12, radius: 4),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _bone(t, width: 34, height: 34, radius: 17),
        ],
      ),
    );
  }

  Widget _buildDesktopBranchesSkeleton(double t) {
    const colWidth = 198.0;
    const spacing = 20.0;
    const totalWidth = colWidth * 3 + spacing * 2;
    const dropXs = [
      colWidth / 2,
      colWidth + spacing + colWidth / 2,
      (colWidth + spacing) * 2 + colWidth / 2,
    ];

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: SizedBox(
        width: totalWidth,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: totalWidth,
              height: 40,
              child: CustomPaint(
                painter: OrthogonalTreeConnectorPainter(
                  childCenterXs: dropXs,
                  color: AppColors.primary.withValues(alpha: 0.24),
                ),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (int i = 0; i < 3; i++) ...[
                  if (i > 0) const SizedBox(width: spacing),
                  _buildBranchColumnSkeleton(t, width: colWidth),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileBranchSkeleton(double t) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 1.6,
          height: 28,
          color: AppColors.primary.withValues(alpha: 0.22),
        ),
        _buildBranchColumnSkeleton(t, width: 198),
      ],
    );
  }

  Widget _buildBranchColumnSkeleton(double t, {required double width}) {
    return SizedBox(
      width: width,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _bone(t, width: 132, height: 24, radius: 12),
          const SizedBox(height: 10),
          Container(
            width: width,
            padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
              boxShadow: AppShadows.cardShadow,
            ),
            child: Column(
              children: [
                _bone(t, width: 52, height: 52, radius: 26),
                const SizedBox(height: 10),
                _bone(t, width: 126, height: 15, radius: 5),
                const SizedBox(height: 6),
                _bone(t, width: 88, height: 12, radius: 4),
                const SizedBox(height: 12),
                const Divider(color: AppColors.border, height: 1),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _bone(t, width: 72, height: 13, radius: 4),
                    _bone(t, width: 30, height: 30, radius: 15),
                  ],
                ),
              ],
            ),
          ),
          Container(
            width: 1.6,
            height: 20,
            color: AppColors.primary.withValues(alpha: 0.2),
          ),
          _bone(t, width: 74, height: 22, radius: 11),
          const SizedBox(height: 8),
          Container(
            width: 180,
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.border),
              boxShadow: AppShadows.cardShadow,
            ),
            child: Column(
              children: [
                _bone(t, width: 46, height: 46, radius: 23),
                const SizedBox(height: 9),
                _bone(t, width: 116, height: 13, radius: 4),
                const SizedBox(height: 5),
                _bone(t, width: 68, height: 11, radius: 4),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SkeletonDotGridPainter extends CustomPainter {
  const _SkeletonDotGridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primary.withAlpha(20)
      ..style = PaintingStyle.fill;
    const step = 22.0;
    for (double x = step / 2; x < size.width; x += step) {
      for (double y = step / 2; y < size.height; y += step) {
        canvas.drawCircle(Offset(x, y), 1.1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SkeletonDotGridPainter oldDelegate) => false;
}
