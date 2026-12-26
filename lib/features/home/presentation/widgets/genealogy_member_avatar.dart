import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../member_media/presentation/widgets/private_media_image.dart';

import '../../../../core/l10n/app_translator.dart';

/// Avatar thành viên hiển thị trên sơ đồ Cây Phả Hệ:
/// - Nếu thành viên đã có `avatarUrl`: tải ảnh bảo mật qua [PrivateMediaImage].
/// - Nếu chưa có ảnh đại diện: vẽ hình đại diện silhouette mặc định tối giản, sắc nét ở mọi mức zoom.
/// - Tùy chọn [showRootBadge] bổ sung viền vàng & huy hiệu Thủy Tổ ở góc phải dưới.
class GenealogyMemberAvatar extends StatelessWidget {
  final String? memberId;
  final String? avatarUrl;
  final String fullName;
  final double size;
  final bool showRootBadge;
  final Color? borderColor;

  const GenealogyMemberAvatar({
    super.key,
    this.memberId,
    this.avatarUrl,
    required this.fullName,
    this.size = 52,
    this.showRootBadge = false,
    this.borderColor,
  });

  bool get _hasNetworkAvatar =>
      memberId != null &&
      memberId!.trim().isNotEmpty &&
      avatarUrl != null &&
      avatarUrl!.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final Widget fallback = _DefaultSilhouetteAvatar(size: size);

    final Widget innerAvatar = _hasNetworkAvatar
        ? ClipOval(
            child: SizedBox.square(
              dimension: size,
              child: PrivateMediaImage(
                contentKey: (
                  memberId: memberId!.trim(),
                  attachmentId: null,
                  version: avatarUrl.hashCode,
                ),
                label: appTr('Ảnh chân dung $fullName'),
                size: size,
              ),
            ),
          )
        : fallback;

    if (!showRootBadge) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: borderColor ?? AppColors.border,
            width: 1.2,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: innerAvatar,
      );
    }

    final badgeSize = math.max(20.0, size * 0.42);
    return SizedBox(
      width: size + 6,
      height: size + 6,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              border: Border.all(
                color: borderColor ?? const Color(0xFFE6B84D),
                width: 2,
              ),
            ),
            child: ClipOval(
              child: SizedBox.square(dimension: size, child: innerAvatar),
            ),
          ),
          Positioned(
            bottom: -1,
            right: -1,
            child: Container(
              width: badgeSize,
              height: badgeSize,
              decoration: BoxDecoration(
                color: const Color(0xFFF5C542),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x261B1715),
                    blurRadius: 4,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              child: Icon(
                Icons.workspace_premium_outlined,
                size: badgeSize * 0.58,
                color: const Color(0xFF3B2608),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DefaultSilhouetteAvatar extends StatelessWidget {
  final double size;

  const _DefaultSilhouetteAvatar({required this.size});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: const _DefaultAvatarSilhouettePainter(),
    );
  }
}

class _DefaultAvatarSilhouettePainter extends CustomPainter {
  const _DefaultAvatarSilhouettePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final center = Offset(size.width / 2, size.height / 2);
    final circleRect = Rect.fromCircle(center: center, radius: s / 2);
    final clipPath = Path()..addOval(circleRect);

    canvas.save();
    canvas.clipPath(clipPath);

    // Nền tròn xám sáng đồng nhất với avatar mặc định
    final bgPaint = Paint()
      ..color = const Color(0xFFE6E8EC)
      ..style = PaintingStyle.fill;
    canvas.drawRect(circleRect, bgPaint);

    final figurePaint = Paint()
      ..color = const Color(0xFF747B86)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    // Đầu oval cân giữa
    final headRect = Rect.fromCenter(
      center: Offset(size.width * 0.5, size.height * 0.39),
      width: s * 0.29,
      height: s * 0.36,
    );
    canvas.drawOval(headRect, figurePaint);

    // Thân/vai bo tròn mềm mại ở phần dưới vòng tròn
    final shoulderPath = Path()
      ..moveTo(size.width * 0.20, size.height * 0.90)
      ..cubicTo(
        size.width * 0.22,
        size.height * 0.68,
        size.width * 0.34,
        size.height * 0.61,
        size.width * 0.50,
        size.height * 0.61,
      )
      ..cubicTo(
        size.width * 0.66,
        size.height * 0.61,
        size.width * 0.78,
        size.height * 0.68,
        size.width * 0.80,
        size.height * 0.90,
      )
      ..lineTo(size.width * 0.80, size.height * 1.02)
      ..lineTo(size.width * 0.20, size.height * 1.02)
      ..close();
    canvas.drawPath(shoulderPath, figurePaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _DefaultAvatarSilhouettePainter oldDelegate) =>
      false;
}
