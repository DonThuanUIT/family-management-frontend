import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

import '../../data/models/annual_fund_flow_report_models.dart';

import '../../../../core/l10n/app_translator.dart';

/// Biểu đồ đường biến động số dư Quỹ chung theo thời gian (US-71).
/// Vẽ trực tiếp bằng CustomPainter, hỗ trợ chạm điểm hoặc chọn kỳ để xem thu/chi/số dư.
class AnnualFundBalanceLineChartCard extends StatefulWidget {
  final List<MonthlyFundBalancePointModel> points;

  const AnnualFundBalanceLineChartCard({super.key, required this.points});

  @override
  State<AnnualFundBalanceLineChartCard> createState() =>
      _AnnualFundBalanceLineChartCardState();
}

class _AnnualFundBalanceLineChartCardState
    extends State<AnnualFundBalanceLineChartCard> {
  int? _selectedIndex;

  @override
  void didUpdateWidget(covariant AnnualFundBalanceLineChartCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_selectedIndex != null && _selectedIndex! >= widget.points.length) {
      _selectedIndex = null;
    }
  }

  static String _compactMoney(double value) {
    final absVal = value.abs();
    final sign = value < 0 ? '-' : '';
    if (absVal == 0) return '0 đ';
    if (absVal >= 1000000000) {
      return appTr('$sign${(absVal / 1000000000).toStringAsFixed(1)} Tỷ');
    }
    if (absVal >= 1000000) {
      final m = absVal / 1000000;
      final str = m == m.roundToDouble()
          ? m.toStringAsFixed(0)
          : m.toStringAsFixed(1);
      return '$sign$str Tr';
    }
    if (absVal >= 1000) {
      return '$sign${(absVal / 1000).round()}k';
    }
    return appTr('$sign${absVal.round()} đ');
  }

  void _selectNearestPoint(double localX, double chartWidth, int count) {
    if (count <= 0) return;
    if (count == 1) {
      setState(() => _selectedIndex = _selectedIndex == 0 ? null : 0);
      return;
    }
    const leftPad = 56.0;
    const rightPad = 18.0;
    final usableWidth = math.max(1.0, chartWidth - leftPad - rightPad);
    final ratio = ((localX - leftPad) / usableWidth).clamp(0.0, 1.0);
    final idx = (ratio * (count - 1)).round().clamp(0, count - 1);
    setState(() {
      _selectedIndex = _selectedIndex == idx ? null : idx;
    });
  }

  @override
  Widget build(BuildContext context) {
    final points = widget.points;
    final selectedPoint =
        (_selectedIndex != null &&
            _selectedIndex! >= 0 &&
            _selectedIndex! < points.length)
        ? points[_selectedIndex!]
        : null;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE6D7BC), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(6),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: AppColors.dangerSoft,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.show_chart_rounded,
                      size: 19,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          appTr('Biểu Đồ Đường Biến Động Số Dư Quỹ Chung'),
                          style: TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.ink,
                          ),
                        ),
                        Text(
                          appTr(
                            'Chạm các điểm mốc hoặc chọn kỳ tháng bên dưới để xem chi tiết thu — chi',
                          ),
                          style: TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 11.5,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAF6EE),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFFE4D1A7)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 12,
                      height: 3,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      appTr('Số dư cuối tháng (Sổ cái)'),
                      style: TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryDeep,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          if (points.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 34, horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFEDE6DE)),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.show_chart_outlined,
                    size: 36,
                    color: Color(0xFF9A8B82),
                  ),
                  SizedBox(height: 8),
                  Text(
                    appTr(
                      'Chưa có biến động tháng nào trong khoảng năm đã chọn',
                    ),
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else ...[
            LayoutBuilder(
              builder: (context, constraints) {
                const chartHeight = 225.0;
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (details) => _selectNearestPoint(
                    details.localPosition.dx,
                    constraints.maxWidth,
                    points.length,
                  ),
                  child: SizedBox(
                    height: chartHeight,
                    width: double.infinity,
                    child: CustomPaint(
                      painter: _FundBalanceLinePainter(
                        points: points,
                        selectedIndex: _selectedIndex,
                        compactFormatter: _compactMoney,
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < points.length; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    ChoiceChip(
                      label: Text(
                        points[i].shortPeriodLabel,
                        style: TextStyle(
                          fontFamily: AppTypography.monoFamily,
                          fontSize: 11,
                          fontWeight: _selectedIndex == i
                              ? FontWeight.bold
                              : FontWeight.w500,
                          color: _selectedIndex == i
                              ? Colors.white
                              : AppColors.inkSecondary,
                        ),
                      ),
                      selected: _selectedIndex == i,
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.canvas,
                      side: BorderSide(
                        color: _selectedIndex == i
                            ? AppColors.primary
                            : const Color(0xFFE0D7CE),
                      ),
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) {
                        setState(() {
                          _selectedIndex = _selectedIndex == i ? null : i;
                        });
                      },
                    ),
                  ],
                ],
              ),
            ),
          ],

          if (selectedPoint != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFAF6EE),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE4D1A7)),
              ),
              child: Wrap(
                spacing: 14,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '${selectedPoint.displayMonthYear} (${selectedPoint.period})',
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  Text(
                    appTr(
                      'Số dư cuối tháng: ${selectedPoint.formattedClosingBalance}',
                    ),
                    style: const TextStyle(
                      fontFamily: AppTypography.monoFamily,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.ink,
                    ),
                  ),
                  Text(
                    appTr('Thu tháng: +${selectedPoint.formattedIncome}'),
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.emerald,
                    ),
                  ),
                  Text(
                    appTr('Chi tháng: -${selectedPoint.formattedExpense}'),
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.amber,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FundBalanceLinePainter extends CustomPainter {
  final List<MonthlyFundBalancePointModel> points;
  final int? selectedIndex;
  final String Function(double) compactFormatter;

  const _FundBalanceLinePainter({
    required this.points,
    required this.selectedIndex,
    required this.compactFormatter,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    const leftPad = 62.0;
    const rightPad = 18.0;
    const topPad = 16.0;
    const bottomPad = 28.0;

    final chartLeft = leftPad;
    final chartRight = math.max(leftPad + 10, size.width - rightPad);
    final chartTop = topPad;
    final chartBottom = math.max(topPad + 20, size.height - bottomPad);
    final plotWidth = chartRight - chartLeft;
    final plotHeight = chartBottom - chartTop;

    var minBalance = points.map((p) => p.closingBalance).reduce(math.min);
    var maxBalance = points.map((p) => p.closingBalance).reduce(math.max);
    if (minBalance > 0) minBalance = 0;
    if ((maxBalance - minBalance).abs() < 1) {
      maxBalance = minBalance + 1000000;
    } else {
      maxBalance = minBalance + (maxBalance - minBalance) * 1.12;
    }

    double yFor(double value) {
      final norm = ((value - minBalance) / (maxBalance - minBalance)).clamp(
        0.0,
        1.0,
      );
      return chartBottom - norm * plotHeight;
    }

    double xFor(int idx) {
      if (points.length == 1) return chartLeft + plotWidth / 2;
      return chartLeft + (idx / (points.length - 1)) * plotWidth;
    }

    // Horizontal gridlines & Y-axis labels
    final gridPaint = Paint()
      ..color = const Color(0xFFEBE4DA)
      ..strokeWidth = 1.0;

    const gridSteps = 4;
    for (var step = 0; step <= gridSteps; step++) {
      final value = minBalance + (maxBalance - minBalance) * (step / gridSteps);
      final y = yFor(value);
      canvas.drawLine(Offset(chartLeft, y), Offset(chartRight, y), gridPaint);

      final tp = TextPainter(
        text: TextSpan(
          text: compactFormatter(value),
          style: const TextStyle(
            fontFamily: AppTypography.monoFamily,
            fontSize: 10,
            color: AppColors.inkMuted,
          ),
        ),
        maxLines: 1,
        ellipsis: '',
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: leftPad - 8);
      tp.paint(
        canvas,
        Offset(math.max(0, leftPad - tp.width - 8), y - tp.height / 2),
      );
    }

    final coords = [
      for (var i = 0; i < points.length; i++)
        Offset(xFor(i), yFor(points[i].closingBalance)),
    ];

    // Gradient area fill under curve
    final zeroY = yFor(0.0).clamp(chartTop, chartBottom);
    final areaPath = Path();
    if (coords.length == 1) {
      final p = coords.first;
      areaPath.moveTo(p.dx - 16, zeroY);
      areaPath.lineTo(p.dx - 16, p.dy);
      areaPath.lineTo(p.dx + 16, p.dy);
      areaPath.lineTo(p.dx + 16, zeroY);
      areaPath.close();
    } else {
      areaPath.moveTo(coords.first.dx, zeroY);
      for (final c in coords) {
        areaPath.lineTo(c.dx, c.dy);
      }
      areaPath.lineTo(coords.last.dx, zeroY);
      areaPath.close();
    }

    final areaPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [AppColors.primary.withAlpha(48), AppColors.gold.withAlpha(10)],
      ).createShader(Rect.fromLTRB(chartLeft, chartTop, chartRight, zeroY));
    canvas.drawPath(areaPath, areaPaint);

    // Line stroke
    if (coords.length > 1) {
      final linePath = Path()..moveTo(coords.first.dx, coords.first.dy);
      for (var i = 1; i < coords.length; i++) {
        linePath.lineTo(coords[i].dx, coords[i].dy);
      }
      final linePaint = Paint()
        ..color = AppColors.primary
        ..strokeWidth = 2.6
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      canvas.drawPath(linePath, linePaint);
    }

    // Selected vertical indicator
    if (selectedIndex != null &&
        selectedIndex! >= 0 &&
        selectedIndex! < coords.length) {
      final sel = coords[selectedIndex!];
      final guidePaint = Paint()
        ..color = AppColors.gold
        ..strokeWidth = 1.5;
      canvas.drawLine(
        Offset(sel.dx, chartTop),
        Offset(sel.dx, chartBottom),
        guidePaint,
      );
    }

    // Data point dots + X-axis period ticks
    final maxLabels = math.max(2, (plotWidth / 58).floor());
    final labelStep = math.max(1, (points.length / maxLabels).ceil());

    final selDx =
        (selectedIndex != null &&
            selectedIndex! >= 0 &&
            selectedIndex! < coords.length)
        ? coords[selectedIndex!].dx
        : null;

    for (var i = 0; i < coords.length; i++) {
      final c = coords[i];
      final isSel = selectedIndex == i;

      final outerPaint = Paint()..color = isSel ? AppColors.gold : Colors.white;
      final innerPaint = Paint()..color = AppColors.primary;

      canvas.drawCircle(c, isSel ? 6.5 : 4.8, outerPaint);
      canvas.drawCircle(c, isSel ? 4.2 : 3.2, innerPaint);

      final isRegularTick =
          i == 0 || i == coords.length - 1 || i % labelStep == 0;
      final collidesWithSelected =
          !isSel && selDx != null && (c.dx - selDx).abs() < 34.0;
      if (isSel || (isRegularTick && !collidesWithSelected)) {
        final xp = TextPainter(
          text: TextSpan(
            text: points[i].shortPeriodLabel,
            style: TextStyle(
              fontFamily: AppTypography.monoFamily,
              fontSize: 10,
              fontWeight: isSel ? FontWeight.bold : FontWeight.w500,
              color: isSel ? AppColors.primary : AppColors.inkMuted,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        final dx = (c.dx - xp.width / 2).clamp(
          chartLeft - 8,
          chartRight - xp.width + 8,
        );
        xp.paint(canvas, Offset(dx, chartBottom + 8));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FundBalanceLinePainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.selectedIndex != selectedIndex;
  }
}
