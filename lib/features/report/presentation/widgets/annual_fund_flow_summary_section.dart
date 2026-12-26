import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

import '../../data/models/annual_fund_flow_report_models.dart';

import '../../../../core/l10n/app_translator.dart';

/// Khối tổng hợp sức khỏe tài chính toàn khoảng năm và biểu ngữ xác thực khớp sổ cái (US-71).
class AnnualFundFlowSummarySection extends StatelessWidget {
  final AnnualFundFlowReportModel report;
  final VoidCallback onOpenLedger;

  const AnnualFundFlowSummarySection({
    super.key,
    required this.report,
    required this.onOpenLedger,
  });

  @override
  Widget build(BuildContext context) {
    final s = report.summary;
    final inconsistent = report.inconsistentYears;
    final isConsistent = s.consistent && inconsistent.isEmpty;

    final closingCard = _FundKpiCard(
      icon: Icons.account_balance_wallet_outlined,
      title: appTr('Số Dư Quỹ Chung Hiện Tại'),
      valueText: s.formattedClosingBalance,
      subtitle: appTr('Đầu kỳ phạm vi: ${s.formattedOpeningBalance}'),
      accentColor: AppColors.primary,
      bgColor: AppColors.primarySoft,
      borderColor: const Color(0xFFEBC5C5),
    );

    final incomeCard = _FundKpiCard(
      icon: Icons.trending_up_rounded,
      title: appTr('Tổng Thu Quỹ Chung'),
      valueText: s.formattedTotalIncome,
      subtitle: appTr(
        'Tiền còn dư kết chuyển: ${s.formattedEventSurplusTotal}',
      ),
      accentColor: AppColors.emerald,
      bgColor: AppColors.emeraldSoft,
      borderColor: const Color(0xFFC9EAD0),
    );

    final expenseCard = _FundKpiCard(
      icon: Icons.foundation_outlined,
      title: appTr('Tổng Chi Việc Lớn'),
      valueText: s.formattedCommonFundExpense,
      subtitle: appTr('Tổng chi toàn khoảng: ${s.formattedTotalExpense}'),
      accentColor: AppColors.amber,
      bgColor: AppColors.goldSoft,
      borderColor: const Color(0xFFF2D7A0),
    );

    final netChangeCard = _FundKpiCard(
      icon: Icons.swap_vert_rounded,
      title: appTr('Biến Động Ròng Quỹ'),
      valueText: s.formattedNetChange,
      subtitle: appTr('Qua ${s.yearCount} năm tài chính'),
      accentColor: s.netChange >= 0 ? AppColors.tealLedger : AppColors.danger,
      bgColor: s.netChange >= 0
          ? const Color(0xFFF1FBF9)
          : AppColors.dangerSoft,
      borderColor: s.netChange >= 0
          ? const Color(0xFFBFE8DF)
          : const Color(0xFFFCA5A5),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Banner đối chiếu khớp Sổ cái SHA-256
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
          decoration: BoxDecoration(
            color: isConsistent
                ? const Color(0xFFF0FDF4)
                : AppColors.dangerSoft,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isConsistent ? AppColors.emerald : const Color(0xFFFCA5A5),
              width: 1.2,
            ),
          ),
          child: Wrap(
            spacing: 12,
            runSpacing: 10,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isConsistent
                            ? const Color(0xFFBBF7D0)
                            : const Color(0xFFFECACA),
                      ),
                    ),
                    child: Icon(
                      isConsistent
                          ? Icons.verified_user_outlined
                          : Icons.warning_amber_rounded,
                      size: 20,
                      color: isConsistent
                          ? AppColors.emerald
                          : AppColors.danger,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isConsistent
                              ? appTr('Khớp Sổ Cái Bất Biến (SHA-256)')
                              : appTr('Phát Hiện Chênh Lệch Khớp Sổ Cái'),
                          style: TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 13.5,
                            fontWeight: FontWeight.bold,
                            color: isConsistent
                                ? const Color(0xFF14532D)
                                : const Color(0xFF7F1D1D),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isConsistent
                              ? appTr(
                                  'Toàn bộ ${s.yearCount} năm tài chính khớp công thức: Đầu kỳ + Tổng thu − Tổng chi = Số dư cuối kỳ',
                                )
                              : appTr(
                                  'Phát hiện chênh lệch số học tại năm: ${inconsistent.map((y) => y.year).join(', ')}. Vui lòng đối chiếu trực tiếp trên Sổ cái.',
                                ),
                          style: TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 11.5,
                            color: isConsistent
                                ? const Color(0xFF166534)
                                : const Color(0xFF991B1B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              OutlinedButton.icon(
                onPressed: onOpenLedger,
                icon: const Icon(Icons.menu_book_outlined, size: 16),
                label: Text(
                  isConsistent ? appTr('Mở Sổ Cái') : appTr('Kiểm Tra Sổ Cái'),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: isConsistent
                      ? AppColors.emerald
                      : AppColors.danger,
                  backgroundColor: Colors.white,
                  side: BorderSide(
                    color: isConsistent
                        ? AppColors.emerald
                        : const Color(0xFFFCA5A5),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // 4 Thẻ KPI Tài chính
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 960) {
              return Row(
                children: [
                  Expanded(child: closingCard),
                  const SizedBox(width: 12),
                  Expanded(child: incomeCard),
                  const SizedBox(width: 12),
                  Expanded(child: expenseCard),
                  const SizedBox(width: 12),
                  Expanded(child: netChangeCard),
                ],
              );
            }
            return Column(
              children: [
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: closingCard),
                      const SizedBox(width: 10),
                      Expanded(child: incomeCard),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: expenseCard),
                      const SizedBox(width: 10),
                      Expanded(child: netChangeCard),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _FundKpiCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String valueText;
  final String subtitle;
  final Color accentColor;
  final Color bgColor;
  final Color borderColor;

  const _FundKpiCard({
    required this.icon,
    required this.title,
    required this.valueText,
    required this.subtitle,
    required this.accentColor,
    required this.bgColor,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1.1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 17, color: accentColor),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.inkSecondary,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              valueText,
              style: TextStyle(
                fontFamily: AppTypography.monoFamily,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: accentColor,
              ),
              maxLines: 1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 11,
              color: AppColors.inkMuted,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
