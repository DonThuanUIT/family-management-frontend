import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/models/contributions_list_report_models.dart';

import '../../../../core/l10n/app_translator.dart';

/// 3 thẻ KPI tổng hợp trên TOÀN BỘ tập dữ liệu đóng góp đã lọc (US-68).
class ContributionsReportSummaryBar extends StatelessWidget {
  final ContributionsReportSummaryModel summary;

  const ContributionsReportSummaryBar({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cashCard = _SummaryKpiCard(
          icon: Icons.payments_outlined,
          title: appTr('Tổng Thu Tiền Mặt'),
          amountText: AppFormatters.formatVnd(summary.cashTotal.round()),
          countText: appTr('${summary.cashCount} phiếu tiền mặt / CK'),
          accentColor: AppColors.emerald,
          bgColor: AppColors.emeraldSoft,
          borderColor: const Color(0xFFC9EAD0),
        );

        final inKindCard = _SummaryKpiCard(
          icon: Icons.inventory_2_outlined,
          title: appTr('Tổng Quy Đổi Hiện Vật'),
          amountText: AppFormatters.formatVnd(summary.inKindTotal.round()),
          countText: appTr('${summary.inKindCount} lượt đóng góp hiện vật'),
          accentColor: AppColors.amber,
          bgColor: AppColors.goldSoft,
          borderColor: const Color(0xFFF2D7A0),
        );

        final grandTotalCard = _SummaryKpiCard(
          icon: Icons.workspace_premium_outlined,
          title: appTr('Tổng Cộng Công Đức'),
          amountText: AppFormatters.formatVnd(summary.grandTotal.round()),
          countText: appTr(
            '${summary.contributionCount} phiếu trong danh sách',
          ),
          accentColor: AppColors.primary,
          bgColor: AppColors.primarySoft,
          borderColor: const Color(0xFFEBC5C5),
        );

        if (constraints.maxWidth >= 720) {
          return Row(
            children: [
              Expanded(child: cashCard),
              const SizedBox(width: 12),
              Expanded(child: inKindCard),
              const SizedBox(width: 12),
              Expanded(child: grandTotalCard),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            grandTotalCard,
            const SizedBox(height: 10),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: cashCard),
                  const SizedBox(width: 10),
                  Expanded(child: inKindCard),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SummaryKpiCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String amountText;
  final String countText;
  final Color accentColor;
  final Color bgColor;
  final Color borderColor;

  const _SummaryKpiCard({
    required this.icon,
    required this.title,
    required this.amountText,
    required this.countText,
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
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(6),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha(220),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 16, color: accentColor),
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
                    height: 1.25,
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
              amountText,
              style: TextStyle(
                fontFamily: AppTypography.monoFamily,
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: accentColor,
              ),
              maxLines: 1,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            countText,
            style: const TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 11,
              color: AppColors.inkMuted,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
