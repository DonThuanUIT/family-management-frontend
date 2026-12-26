import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

import '../../data/models/event_transparency_report_models.dart';
import '../../data/models/financial_vouchers_report_models.dart';

import '../../../../core/l10n/app_translator.dart';

/// Khối tổng hợp cân đối Thu — Chi và bảng kê gom nhóm theo 3 loại chứng từ (US-70).
class FinancialVouchersSummarySection extends StatelessWidget {
  final FinancialVouchersSummaryModel summary;
  final FinancialVoucherTypeFilter activeType;
  final ValueChanged<FinancialVoucherTypeFilter> onSelectType;

  const FinancialVouchersSummarySection({
    super.key,
    required this.summary,
    required this.activeType,
    required this.onSelectType,
  });

  static (Color accent, Color bg, Color border, IconData icon) _balanceStyle(
    TransparencyBalanceStatus status,
  ) {
    return switch (status) {
      TransparencyBalanceStatus.surplus => (
        AppColors.emerald,
        AppColors.emeraldSoft,
        const Color(0xFFC9EAD0),
        Icons.trending_up_rounded,
      ),
      TransparencyBalanceStatus.deficit => (
        AppColors.danger,
        AppColors.dangerSoft,
        const Color(0xFFFCA5A5),
        Icons.trending_down_rounded,
      ),
      TransparencyBalanceStatus.balanced => (
        AppColors.amber,
        AppColors.goldSoft,
        const Color(0xFFF2D7A0),
        Icons.balance_rounded,
      ),
    };
  }

  static (
    Color accent,
    Color bg,
    Color border,
    IconData icon,
    String fallbackTitle,
  )
  _typeCardStyle(FinancialVoucherTypeFilter type) {
    return switch (type) {
      FinancialVoucherTypeFilter.advance => (
        AppColors.amber,
        AppColors.goldSoft,
        const Color(0xFFF0D49B),
        Icons.request_quote_outlined,
        appTr('Phiếu tạm ứng'),
      ),
      FinancialVoucherTypeFilter.contribution => (
        AppColors.emerald,
        AppColors.emeraldSoft,
        const Color(0xFFC5E8CD),
        Icons.volunteer_activism_outlined,
        appTr('Phiếu thu công đức'),
      ),
      FinancialVoucherTypeFilter.settlement => (
        AppColors.primary,
        AppColors.primarySoft,
        const Color(0xFFEBC5C5),
        Icons.receipt_long_outlined,
        appTr('Phiếu chi quyết toán'),
      ),
      FinancialVoucherTypeFilter.all => (
        AppColors.inkSecondary,
        AppColors.canvas,
        AppColors.border,
        Icons.description_outlined,
        appTr('Chứng từ'),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final balanceStyle = _balanceStyle(summary.statusEnum);
    final settledCount = summary.settledVoucherCount;

    final incomeCard = _BalanceKpiCard(
      icon: Icons.savings_outlined,
      title: appTr('Tổng Thu Sự Kiện'),
      valueText: summary.formattedTotalIncome,
      subtitle:
          'TM: ${summary.formattedCashIncome} • HV: ${summary.formattedInKindIncome}',
      accentColor: AppColors.emerald,
      bgColor: AppColors.emeraldSoft,
      borderColor: const Color(0xFFC9EAD0),
    );

    final expenseCard = _BalanceKpiCard(
      icon: Icons.payments_outlined,
      title: appTr('Tổng Chi Tất Toán'),
      valueText: summary.formattedTotalExpense,
      subtitle: summary.pendingExpense > 0
          ? appTr('Chờ đối soát: ${summary.formattedPendingExpense}')
          : appTr('Không có khoản chờ đối soát'),
      accentColor: AppColors.primary,
      bgColor: AppColors.primarySoft,
      borderColor: const Color(0xFFEBC5C5),
    );

    final balanceCard = _BalanceKpiCard(
      icon: balanceStyle.$4,
      title: appTr('Cân Đối Thu — Chi'),
      valueText: summary.formattedBalance,
      subtitle: appTr('Trạng thái: ${summary.statusEnum.displayName}'),
      badgeText: summary.statusEnum.displayName,
      accentColor: balanceStyle.$1,
      bgColor: balanceStyle.$2,
      borderColor: balanceStyle.$3,
    );

    final countCard = _BalanceKpiCard(
      icon: Icons.fact_check_outlined,
      title: appTr('Tổng Số Chứng Từ'),
      valueText: appTr('${summary.voucherCount} phiếu'),
      subtitle: appTr(
        '$settledCount/${summary.voucherCount} chứng từ đã tất toán',
      ),
      accentColor: AppColors.tealLedger,
      bgColor: const Color(0xFFF1FBF9),
      borderColor: const Color(0xFFBFE8DF),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 960) {
              return Row(
                children: [
                  Expanded(child: incomeCard),
                  const SizedBox(width: 12),
                  Expanded(child: expenseCard),
                  const SizedBox(width: 12),
                  Expanded(child: balanceCard),
                  const SizedBox(width: 12),
                  Expanded(child: countCard),
                ],
              );
            }
            return Column(
              children: [
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: incomeCard),
                      const SizedBox(width: 10),
                      Expanded(child: expenseCard),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: balanceCard),
                      const SizedBox(width: 10),
                      Expanded(child: countCard),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        if (summary.byType.isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE6D7BC), width: 1.1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.category_outlined,
                          size: 18,
                          color: AppColors.primary,
                        ),
                        SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            appTr('Bảng Kê Theo Loại Chứng Từ'),
                            style: TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      appTr(
                        'Chạm thẻ để lọc nhanh bên dưới • Cân đối giữ nguyên',
                      ),
                      style: TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 11.5,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final cards = [
                      for (final item in summary.byType) _buildByTypeCard(item),
                    ];
                    if (constraints.maxWidth >= 780) {
                      return Row(
                        children: [
                          for (var i = 0; i < cards.length; i++) ...[
                            if (i > 0) const SizedBox(width: 12),
                            Expanded(child: cards[i]),
                          ],
                        ],
                      );
                    }
                    return Column(
                      children: [
                        for (var i = 0; i < cards.length; i++) ...[
                          if (i > 0) const SizedBox(height: 8),
                          cards[i],
                        ],
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildByTypeCard(FinancialVoucherTypeTotalModel item) {
    final typeEnum = item.typeEnum;
    final style = _typeCardStyle(typeEnum);
    final isSelected =
        activeType != FinancialVoucherTypeFilter.all && activeType == typeEnum;

    return InkWell(
      onTap: () {
        if (typeEnum == FinancialVoucherTypeFilter.all) return;
        onSelectType(isSelected ? FinancialVoucherTypeFilter.all : typeEnum);
      },
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: isSelected ? style.$2 : AppColors.canvas,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? style.$1 : style.$3,
            width: isSelected ? 1.8 : 1.0,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: style.$2,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: style.$3),
              ),
              child: Icon(style.$4, size: 19, color: style.$1),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          style.$5,
                          style: const TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.ink,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: style.$3),
                        ),
                        child: Text(
                          appTr('${item.count} phiếu'),
                          style: TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: style.$1,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.formattedTotalAmount,
                    style: TextStyle(
                      fontFamily: AppTypography.monoFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: style.$1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    appTr('${item.settledCount}/${item.count} đã tất toán'),
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 11,
                      color: AppColors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BalanceKpiCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String valueText;
  final String subtitle;
  final String? badgeText;
  final Color accentColor;
  final Color bgColor;
  final Color borderColor;

  const _BalanceKpiCard({
    required this.icon,
    required this.title,
    required this.valueText,
    required this.subtitle,
    this.badgeText,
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
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  valueText,
                  maxLines: 1,
                  style: TextStyle(
                    fontFamily: AppTypography.monoFamily,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: accentColor,
                  ),
                ),
              ),
              if (badgeText != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: borderColor),
                  ),
                  child: Text(
                    badgeText!,
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: accentColor,
                    ),
                  ),
                ),
            ],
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
