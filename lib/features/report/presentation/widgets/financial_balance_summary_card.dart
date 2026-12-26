import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/models/event_transparency_report_models.dart';

import '../../../../core/l10n/app_translator.dart';

/// Khối tổng quan Cân Đối Tài Chính Sự Kiện: Tổng thu tiền mặt, Tổng thực chi,
/// Thặng dư / Thâm hụt và thông báo các khoản chi chờ đối soát (nếu có).
class FinancialBalanceSummaryCard extends StatelessWidget {
  final EventTransparencyReportModel report;

  const FinancialBalanceSummaryCard({super.key, required this.report});

  static const Color _inkColor = AppColors.ink;
  static const Color _subtextColor = AppColors.inkSecondary;
  static const Color _emeraldColor = AppColors.emerald;
  static const Color _crimsonColor = AppColors.danger;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.cardShadow,
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6EFE7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.balance_rounded,
                  size: 18,
                  color: Color(0xFF8B1E1E),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  appTr('Cân Đối Tài Chính Sự Kiện'),
                  style: TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: _inkColor,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF6F2EC),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  appTr('VNĐ'),
                  style: TextStyle(
                    fontFamily: AppTypography.monoFamily,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: _subtextColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 2 ô chỉ số chính: Tổng thu tiền mặt & Tổng thực chi
          LayoutBuilder(
            builder: (context, constraints) {
              final stackVertical = constraints.maxWidth < 310;
              final cashCard = _MetricBox(
                icon: Icons.south_west_rounded,
                label: appTr('Tổng thu tiền mặt'),
                amountText: AppFormatters.formatVnd(
                  report.totalCashContribution.round(),
                ),
                subtitle: appTr(
                  '${report.cashContributionCount} lượt đóng góp',
                ),
                accentColor: _emeraldColor,
                backgroundColor: const Color(0xFFF4FAF5),
                borderColor: const Color(0xFFCDEBD3),
              );
              final expenseCard = _MetricBox(
                icon: Icons.north_east_rounded,
                label: appTr('Tổng thực chi'),
                amountText: AppFormatters.formatVnd(
                  report.totalActualExpense.round(),
                ),
                subtitle: appTr(
                  '${report.actualExpenseCount} khoản đã tất toán',
                ),
                accentColor: _crimsonColor,
                backgroundColor: const Color(0xFFFFF6F6),
                borderColor: const Color(0xFFF8D0D0),
              );

              if (stackVertical) {
                return Column(
                  children: [cashCard, const SizedBox(height: 10), expenseCard],
                );
              }
              return Row(
                children: [
                  Expanded(child: cashCard),
                  const SizedBox(width: 10),
                  Expanded(child: expenseCard),
                ],
              );
            },
          ),
          const SizedBox(height: 12),

          // Hộp Thặng dư / Thâm hụt tiền mặt & Tổng hợp
          _SurplusDeficitBanner(report: report),

          // Ghi chú khoản chi đang chờ đối soát (không cộng khống vào thực chi)
          if (report.hasPendingExpenses) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF7EC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFF5D08A)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(
                      Icons.hourglass_bottom_rounded,
                      size: 16,
                      color: Color(0xFFB45309),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      appTr(
                            'Hiện có ${report.pendingExpenseCount} khoản chi ',
                          ) +
                          '(${AppFormatters.formatVnd(report.pendingExpenseAmount.round())}) ' +
                          appTr(
                            'đang chờ đối soát hoặc giải trình nên chưa cộng vào tổng thực chi.',
                          ),
                      style: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 11.5,
                        color: Color(0xFF7C3A06),
                        height: 1.4,
                      ),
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

class _MetricBox extends StatelessWidget {
  final IconData icon;
  final String label;
  final String amountText;
  final String subtitle;
  final Color accentColor;
  final Color backgroundColor;
  final Color borderColor;

  const _MetricBox({
    required this.icon,
    required this.label,
    required this.amountText,
    required this.subtitle,
    required this.accentColor,
    required this.backgroundColor,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: accentColor),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF4A3B32),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              amountText,
              style: AppTypography.mono(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: accentColor,
              ),
              maxLines: 1,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            subtitle,
            style: const TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 11,
              color: Color(0xFF6B584E),
            ),
          ),
        ],
      ),
    );
  }
}

class _SurplusDeficitBanner extends StatelessWidget {
  final EventTransparencyReportModel report;

  const _SurplusDeficitBanner({required this.report});

  @override
  Widget build(BuildContext context) {
    final status = report.balanceStatus;
    final (bg, border, icon, title, subtitle, valueColor) = switch (status) {
      TransparencyBalanceStatus.surplus => (
        const Color(0xFFFFF8E1),
        const Color(0xFFF3D98B),
        Icons.savings_outlined,
        appTr('Thặng Dư Tiền Mặt'),
        appTr('Thu tiền mặt vượt thực chi'),
        const Color(0xFF1F6E33),
      ),
      TransparencyBalanceStatus.deficit => (
        const Color(0xFFFFF1F0),
        const Color(0xFFFCA5A5),
        Icons.trending_down_rounded,
        appTr('Thâm Hụt Tiền Mặt'),
        appTr('Thực chi vượt thu tiền mặt'),
        const Color(0xFFBA1A1A),
      ),
      TransparencyBalanceStatus.balanced => (
        const Color(0xFFF5F2EC),
        const Color(0xFFE0D7CE),
        Icons.check_circle_outline_rounded,
        appTr('Cân Bằng Thu Chi'),
        appTr('Thu tiền mặt và thực chi khớp nhau'),
        const Color(0xFF4A3B32),
      ),
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(200),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 18, color: valueColor),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2B1810),
                      ),
                    ),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 11,
                        color: Color(0xFF6B584E),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    report.formatSignedCurrency(report.surplusOrDeficit),
                    style: TextStyle(
                      fontFamily: AppTypography.monoFamily,
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: valueColor,
                    ),
                  ),
                  Text(
                    status.displayName,
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 10.5,
                      fontWeight: FontWeight.bold,
                      color: valueColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (report.hasInKindRevenue) ...[
            const SizedBox(height: 10),
            const Divider(height: 1, color: Color(0x22000000)),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: Wrap(
                spacing: 8,
                runSpacing: 4,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    appTr('Tổng hợp (gồm quy đổi hiện vật):'),
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF5C4A42),
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${report.formatSignedCurrency(report.totalSurplusOrDeficit)} '
                      '(${report.totalBalanceStatus.displayName})',
                      style: AppTypography.mono(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color:
                            report.totalBalanceStatus ==
                                TransparencyBalanceStatus.deficit
                            ? AppColors.danger
                            : AppColors.emerald,
                      ),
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
