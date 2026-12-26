import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/models/branch_contributions_report_models.dart';

import '../../../../core/l10n/app_translator.dart';

/// 4 thẻ KPI tổng hợp toàn phạm vi cho Báo cáo Đóng góp theo Nhánh (US-69).
class BranchContributionsSummaryCards extends StatelessWidget {
  final BranchContributionsSummaryModel summary;

  const BranchContributionsSummaryCards({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    final totalCard = _KpiCard(
      icon: Icons.account_balance_outlined,
      title: appTr('Tổng Đóng Góp Phạm Vi'),
      valueText: AppFormatters.formatVnd(summary.clanTotalAmount.round()),
      subtitle:
          'TM: ${AppFormatters.formatVnd(summary.clanCashAmount.round())} • '
          'HV: ${AppFormatters.formatVnd(summary.clanInKindAmount.round())}',
      accentColor: AppColors.primary,
      bgColor: AppColors.primarySoft,
      borderColor: const Color(0xFFEBC5C5),
    );

    final topBranchCard = _KpiCard(
      icon: Icons.emoji_events_outlined,
      title: appTr('Chi Nhánh Dẫn Đầu'),
      valueText: summary.topBranchName ?? appTr('Chưa có dữ liệu'),
      subtitle: summary.topBranchId != null
          ? appTr(
              'Đóng góp: ${AppFormatters.formatVnd(summary.topBranchAmount.round())}',
            )
          : appTr('Chưa phát sinh đóng góp'),
      accentColor: AppColors.amber,
      bgColor: AppColors.goldSoft,
      borderColor: const Color(0xFFF2D7A0),
      isTextPrimaryValue: true,
    );

    final participationPct = (summary.participationRate * 100).round();
    final participationCard = _KpiCard(
      icon: Icons.account_tree_outlined,
      title: appTr('Chi Nhánh Tham Gia'),
      valueText:
          '${summary.contributingBranchCount} / ${summary.branchCount} chi',
      subtitle: appTr('Tỷ lệ hưởng ứng $participationPct% trong phạm vi'),
      accentColor: AppColors.emerald,
      bgColor: AppColors.emeraldSoft,
      borderColor: const Color(0xFFC9EAD0),
    );

    final avgCard = _KpiCard(
      icon: Icons.analytics_outlined,
      title: appTr('Bình Quân Mỗi Chi'),
      valueText: AppFormatters.formatVnd(summary.averagePerBranch.round()),
      subtitle: appTr('Trung bình trên ${summary.branchCount} cành nhánh'),
      accentColor: AppColors.tealLedger,
      bgColor: const Color(0xFFF1FBF9),
      borderColor: const Color(0xFFBFE8DF),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 960) {
          return Row(
            children: [
              Expanded(child: totalCard),
              const SizedBox(width: 12),
              Expanded(child: topBranchCard),
              const SizedBox(width: 12),
              Expanded(child: participationCard),
              const SizedBox(width: 12),
              Expanded(child: avgCard),
            ],
          );
        }
        return Column(
          children: [
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: totalCard),
                  const SizedBox(width: 10),
                  Expanded(child: topBranchCard),
                ],
              ),
            ),
            const SizedBox(height: 10),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: participationCard),
                  const SizedBox(width: 10),
                  Expanded(child: avgCard),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _KpiCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String valueText;
  final String subtitle;
  final Color accentColor;
  final Color bgColor;
  final Color borderColor;
  final bool isTextPrimaryValue;

  const _KpiCard({
    required this.icon,
    required this.title,
    required this.valueText,
    required this.subtitle,
    required this.accentColor,
    required this.bgColor,
    required this.borderColor,
    this.isTextPrimaryValue = false,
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
                    fontSize: 11.5,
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
          if (isTextPrimaryValue)
            Text(
              valueText,
              style: TextStyle(
                fontFamily: AppTypography.serif,
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: accentColor,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            )
          else
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                valueText,
                style: TextStyle(
                  fontFamily: AppTypography.monoFamily,
                  fontSize: 16.5,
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
              height: 1.3,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
