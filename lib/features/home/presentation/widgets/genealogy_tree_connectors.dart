import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Họa sĩ vẽ đường nối vuông góc bo góc mềm (orthogonal rounded-elbow connectors)
/// nối từ tâm đáy thẻ cha đến đỉnh pill/thẻ của các nhánh hoặc thành viên con.
class OrthogonalTreeConnectorPainter extends CustomPainter {
  final List<double> childCenterXs;
  final double? parentCenterX;
  final Color color;
  final double strokeWidth;
  final double cornerRadius;

  const OrthogonalTreeConnectorPainter({
    required this.childCenterXs,
    this.parentCenterX,
    this.color = const Color(0xFF96736E),
    this.strokeWidth = 1.6,
    this.cornerRadius = 11.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (childCenterXs.isEmpty || size.height <= 0) return;

    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true;

    final px = parentCenterX ?? (size.width / 2);

    if (childCenterXs.length == 1) {
      final cx = childCenterXs.first;
      if ((cx - px).abs() < 1.5) {
        canvas.drawLine(Offset(px, 0), Offset(cx, size.height), paint);
        return;
      }
      final midY = size.height / 2;
      final dir = cx > px ? 1.0 : -1.0;
      final r = math.min(
        cornerRadius,
        math.min((cx - px).abs() / 2, size.height / 2),
      );
      final path = Path()
        ..moveTo(px, 0)
        ..lineTo(px, midY - r)
        ..quadraticBezierTo(px, midY, px + dir * r, midY)
        ..lineTo(cx - dir * r, midY)
        ..quadraticBezierTo(cx, midY, cx, midY + r)
        ..lineTo(cx, size.height);
      canvas.drawPath(path, paint);
      return;
    }

    final midY = size.height * 0.46;
    canvas.drawLine(Offset(px, 0), Offset(px, midY), paint);

    for (final cx in childCenterXs) {
      final dx = cx - px;
      if (dx.abs() < 1.5) {
        canvas.drawLine(Offset(px, midY), Offset(cx, size.height), paint);
        continue;
      }
      final dir = dx > 0 ? 1.0 : -1.0;
      final r = math.min(
        cornerRadius,
        math.min(dx.abs() / 2, (size.height - midY) * 0.65),
      );
      final path = Path()
        ..moveTo(px, midY)
        ..lineTo(cx - dir * r, midY)
        ..quadraticBezierTo(cx, midY, cx, midY + r)
        ..lineTo(cx, size.height);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant OrthogonalTreeConnectorPainter oldDelegate) {
    return !listEquals(oldDelegate.childCenterXs, childCenterXs) ||
        oldDelegate.parentCenterX != parentCenterX ||
        oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.cornerRadius != cornerRadius;
  }
}
