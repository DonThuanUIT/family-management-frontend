import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/models/branch_contributions_report_models.dart';

import '../../../../core/l10n/app_translator.dart';

/// Biểu đồ cột xếp chồng so sánh mức đóng góp giữa các chi họ (US-69).
/// Hỗ trợ chuyển đổi giữa 2 góc nhìn:
/// - Trực tiếp (chi tự đóng) vs Nhánh con (cộng dồn cấp dưới)
/// - Tiền mặt vs Hiện vật quy đổi
class BranchComparisonBarChartCard extends StatefulWidget {
  final BranchContributionsReportModel report;

  const BranchComparisonBarChartCard({super.key, required this.report});

  @override
  State<BranchComparisonBarChartCard> createState() =>
      _BranchComparisonBarChartCardState();
}

class _BranchComparisonBarChartCardState
    extends State<BranchComparisonBarChartCard> {
  BranchChartMetricMode _metricMode = BranchChartMetricMode.directVsDescendants;
  BranchChartScopeMode _scopeMode = BranchChartScopeMode.topLevelOnly;
  String? _selectedBranchId;

  String _formatCompactMoney(double value) {
    if (value <= 0) return '0 đ';
    if (value >= 1000000000) {
      final b = value / 1000000000;
      return appTr('${b.toStringAsFixed(1)} Tỷ');
    }
    if (value >= 1000000) {
      final m = value / 1000000;
      final str = m == m.roundToDouble()
          ? m.toStringAsFixed(0)
          : m.toStringAsFixed(1);
      return '$str Tr';
    }
    if (value >= 1000) {
      return '${(value / 1000).round()}k';
    }
    return appTr('${value.round()} đ');
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final hasMultiLevel = report.hasMultiLevelHierarchy;
    final displayedBranches =
        (!hasMultiLevel || _scopeMode == BranchChartScopeMode.allBranches)
        ? report.branches
        : report.topLevelBranches;

    final maxAmount = displayedBranches.fold<double>(
      0.0,
      (best, b) => math.max(best, b.recursiveTotalAmount),
    );

    BranchContributionRowModel? selectedBranch;
    if (_selectedBranchId != null) {
      for (final b in displayedBranches) {
        if (b.branchId == _selectedBranchId) {
          selectedBranch = b;
          break;
        }
      }
    }

    final isDirectSplit =
        _metricMode == BranchChartMetricMode.directVsDescendants;
    final primaryColor = isDirectSplit ? AppColors.primary : AppColors.emerald;
    final secondaryColor = isDirectSplit
        ? AppColors.gold
        : const Color(0xFFD97706);
    final primaryLabel = isDirectSplit
        ? appTr('Đóng góp trực tiếp')
        : appTr('Tiền mặt');
    final secondaryLabel = isDirectSplit
        ? appTr('Từ các nhánh con')
        : appTr('Hiện vật quy đổi');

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
          // Header + Controls
          Wrap(
            spacing: 12,
            runSpacing: 10,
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
                      Icons.bar_chart_rounded,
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
                          appTr('Biểu Đồ So Sánh Đóng Góp Giữa Các Chi'),
                          style: TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.ink,
                          ),
                        ),
                        Text(
                          appTr(
                            'Chạm vào từng cột để xem phân rã trực tiếp, nhánh con và tỷ trọng',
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
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final mode in BranchChartMetricMode.values)
                    ChoiceChip(
                      label: Text(
                        mode.label,
                        style: TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 11.5,
                          fontWeight: _metricMode == mode
                              ? FontWeight.bold
                              : FontWeight.w500,
                          color: _metricMode == mode
                              ? Colors.white
                              : AppColors.inkSecondary,
                        ),
                      ),
                      selected: _metricMode == mode,
                      selectedColor: AppColors.primary,
                      backgroundColor: AppColors.canvas,
                      onSelected: (_) => setState(() => _metricMode = mode),
                    ),
                  if (hasMultiLevel)
                    for (final scope in BranchChartScopeMode.values)
                      ChoiceChip(
                        label: Text(
                          scope.label,
                          style: TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 11.5,
                            fontWeight: _scopeMode == scope
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: _scopeMode == scope
                                ? AppColors.primaryDeep
                                : AppColors.inkSecondary,
                          ),
                        ),
                        selected: _scopeMode == scope,
                        selectedColor: const Color(0xFFFFF0C2),
                        backgroundColor: AppColors.canvas,
                        side: BorderSide(
                          color: _scopeMode == scope
                              ? AppColors.gold
                              : const Color(0xFFE0D7CE),
                        ),
                        onSelected: (_) => setState(() => _scopeMode = scope),
                      ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Legend
          Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              _LegendDot(color: primaryColor, label: primaryLabel),
              _LegendDot(color: secondaryColor, label: secondaryLabel),
            ],
          ),
          const SizedBox(height: 16),

          if (displayedBranches.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
              decoration: BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFEDE6DE)),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.bar_chart_outlined,
                    size: 36,
                    color: Color(0xFF9A8B82),
                  ),
                  SizedBox(height: 8),
                  Text(
                    appTr('Chưa có chi nhánh nào để hiển thị biểu đồ'),
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ],
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                const maxBarHeight = 165.0;
                final useScroll =
                    displayedBranches.length > 5 || constraints.maxWidth < 460;
                final barSlotWidth = useScroll
                    ? math.max(92.0, constraints.maxWidth / 5.5)
                    : (constraints.maxWidth / displayedBranches.length);

                final bars = [
                  for (final branch in displayedBranches)
                    SizedBox(
                      width: barSlotWidth,
                      child: _ChartColumnItem(
                        branch: branch,
                        maxAmount: maxAmount,
                        maxBarHeight: maxBarHeight,
                        primaryValue: isDirectSplit
                            ? branch.directTotalAmount
                            : branch.recursiveCashAmount,
                        secondaryValue: isDirectSplit
                            ? branch.descendantsTotalAmount
                            : branch.recursiveInKindAmount,
                        primaryColor: primaryColor,
                        secondaryColor: secondaryColor,
                        compactLabel: _formatCompactMoney(
                          branch.recursiveTotalAmount,
                        ),
                        isSelected: selectedBranch?.branchId == branch.branchId,
                        onTap: () {
                          setState(() {
                            _selectedBranchId =
                                _selectedBranchId == branch.branchId
                                ? null
                                : branch.branchId;
                          });
                        },
                      ),
                    ),
                ];

                if (useScroll) {
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: bars,
                    ),
                  );
                }

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: bars,
                );
              },
            ),

          if (selectedBranch != null) ...[
            const SizedBox(height: 14),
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
                    '#${selectedBranch.rank} • ${selectedBranch.branchName}',
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                  Text(
                    appTr('Trực tiếp: ${selectedBranch.formattedDirectTotal}'),
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                  Text(
                    appTr(
                      'Nhánh con: ${selectedBranch.formattedDescendantsTotal}',
                    ),
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12,
                      color: AppColors.goldText,
                    ),
                  ),
                  Text(
                    appTr(
                          'Tiền mặt: ${AppFormatters.formatVnd(selectedBranch.recursiveCashAmount.round())} • ',
                        ) +
                        appTr(
                          'Hiện vật: ${AppFormatters.formatVnd(selectedBranch.recursiveInKindAmount.round())}',
                        ),
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12,
                      color: AppColors.emerald,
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

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 11,
          height: 11,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontFamily: AppTypography.sans,
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
            color: AppColors.inkSecondary,
          ),
        ),
      ],
    );
  }
}

class _ChartColumnItem extends StatelessWidget {
  final BranchContributionRowModel branch;
  final double maxAmount;
  final double maxBarHeight;
  final double primaryValue;
  final double secondaryValue;
  final Color primaryColor;
  final Color secondaryColor;
  final String compactLabel;
  final bool isSelected;
  final VoidCallback onTap;

  const _ChartColumnItem({
    required this.branch,
    required this.maxAmount,
    required this.maxBarHeight,
    required this.primaryValue,
    required this.secondaryValue,
    required this.primaryColor,
    required this.secondaryColor,
    required this.compactLabel,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final total = branch.recursiveTotalAmount;
    final totalHeight = maxAmount <= 0 || total <= 0
        ? 6.0
        : math.max(12.0, (total / maxAmount) * maxBarHeight);

    final sumSegments = primaryValue + secondaryValue;
    final primaryHeight = sumSegments <= 0
        ? totalHeight
        : (totalHeight * (primaryValue / sumSegments));
    final secondaryHeight = math.max(0.0, totalHeight - primaryHeight);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.goldSoft : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.gold : Colors.transparent,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: branch.rank == 1
                    ? const Color(0xFFFEF0D1)
                    : const Color(0xFFF3EFE9),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '#${branch.rank}',
                style: TextStyle(
                  fontFamily: AppTypography.monoFamily,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: branch.rank == 1
                      ? AppColors.amber
                      : AppColors.inkSecondary,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              compactLabel,
              style: const TextStyle(
                fontFamily: AppTypography.monoFamily,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: AppColors.ink,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: maxBarHeight,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(8),
                    bottom: Radius.circular(4),
                  ),
                  child: SizedBox(
                    width: 34,
                    height: totalHeight,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (secondaryHeight > 0.5)
                          Container(
                            height: secondaryHeight,
                            color: secondaryColor,
                          ),
                        if (primaryHeight > 0.5)
                          Container(height: primaryHeight, color: primaryColor),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Container(height: 2, color: AppColors.border),
            const SizedBox(height: 6),
            Text(
              branch.branchName,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
                height: 1.25,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              branch.formattedSharePercent,
              style: const TextStyle(
                fontFamily: AppTypography.monoFamily,
                fontSize: 10,
                color: AppColors.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
