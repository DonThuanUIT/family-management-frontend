import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/models/event_transparency_report_models.dart';

import '../../../../core/l10n/app_translator.dart';

/// Thẻ hiển thị Giá Trị Hiện Vật Quy Đổi (loại trừ hiện vật hoàn trả).
class InKindSummaryCard extends StatelessWidget {
  final EventTransparencyReportModel report;

  const InKindSummaryCard({super.key, required this.report});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF4),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEBD9B8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(6),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: const Color(0xFFFEF0D1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFF0D290)),
            ),
            child: const Icon(
              Icons.inventory_2_outlined,
              size: 20,
              color: Color(0xFFB36E1B),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        appTr('Giá Trị Hiện Vật Quy Đổi'),
                        style: TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2B1810),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF0D1),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        appTr(
                          '${report.inKindContributionCount} lượt hiện vật',
                        ),
                        style: const TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF8A520B),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  AppFormatters.formatVnd(
                    report.totalInKindConvertedValue.round(),
                  ),
                  style: const TextStyle(
                    fontFamily: AppTypography.monoFamily,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF9C5E12),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  appTr(
                    'Chỉ tính các lễ vật, vật phẩm phục vụ nghi lễ hoặc nhập kho Từ Đường; không tính các hiện vật đã hoàn trả lại người đóng góp.',
                  ),
                  style: TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 11.5,
                    color: Color(0xFF6B584E),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Mục 1: Chi Tiết Thu Công Đức (phân tách tiền mặt trực tiếp, chuyển khoản và quy đổi hiện vật).
class RevenueBreakdownCard extends StatefulWidget {
  final EventTransparencyReportModel report;

  const RevenueBreakdownCard({super.key, required this.report});

  @override
  State<RevenueBreakdownCard> createState() => _RevenueBreakdownCardState();
}

class _RevenueBreakdownCardState extends State<RevenueBreakdownCard> {
  bool _expanded = true;

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final directPct = (report.cashDirectRatio * 100).round();
    final bankPct = (report.bankTransferRatio * 100).round();

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.cardShadow,
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF7EE),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.volunteer_activism_outlined,
                      size: 18,
                      color: Color(0xFF2E8B43),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          appTr('1. Chi Tiết Thu Công Đức'),
                          style: TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1F1610),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          appTr(
                            'Tổng thu hợp nhất: ${AppFormatters.formatVnd(report.totalRevenueValue.round())}',
                          ),
                          style: const TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF2E8B43),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: const Color(0xFF6B584E),
                  ),
                ],
              ),
            ),
          ),
          if (_expanded) ...[
            const Divider(height: 1, color: Color(0xFFF0EBE6)),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _RevenueChannelRow(
                    title: appTr('Tiền mặt đóng trực tiếp'),
                    subtitle: appTr(
                      'Tiếp nhận tại bàn lễ tân / trực tiếp ($directPct% tiền mặt)',
                    ),
                    amountText: AppFormatters.formatVnd(
                      report.cashDirectAmount.round(),
                    ),
                    ratio: report.cashDirectRatio,
                    color: const Color(0xFF2E8B43),
                  ),
                  const SizedBox(height: 12),
                  _RevenueChannelRow(
                    title: appTr('Chuyển khoản ngân hàng'),
                    subtitle: appTr(
                      'Con cháu ở xa hoặc quét mã trực tuyến ($bankPct% tiền mặt)',
                    ),
                    amountText: AppFormatters.formatVnd(
                      report.bankTransferAmount.round(),
                    ),
                    ratio: report.bankTransferRatio,
                    color: const Color(0xFF0F766E),
                  ),
                  if (report.hasInKindRevenue) ...[
                    const SizedBox(height: 12),
                    const Divider(height: 1, color: Color(0xFFF0EBE6)),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                appTr('Quy đổi hiện vật công đức'),
                                style: TextStyle(
                                  fontFamily: AppTypography.sans,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF2B1810),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                appTr(
                                  '${report.inKindContributionCount} lượt đóng góp hiện vật hợp lệ',
                                ),
                                style: const TextStyle(
                                  fontFamily: AppTypography.sans,
                                  fontSize: 11.5,
                                  color: Color(0xFF6B584E),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          AppFormatters.formatVnd(
                            report.totalInKindConvertedValue.round(),
                          ),
                          style: const TextStyle(
                            fontFamily: AppTypography.monoFamily,
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFFB36E1B),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RevenueChannelRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final String amountText;
  final double ratio;
  final Color color;

  const _RevenueChannelRow({
    required this.title,
    required this.subtitle,
    required this.amountText,
    required this.ratio,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF8F5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEFE9E2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 11.5,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    amountText,
                    style: AppTypography.mono(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 5,
              backgroundColor: const Color(0xFFE7E0D8),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }
}
