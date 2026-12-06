import 'package:flutter/material.dart';

import '../../data/models/event_transparency_report_models.dart';
import '../../data/models/financial_vouchers_report_models.dart';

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
        const Color(0xFF1F6E33),
        const Color(0xFFF3FAF5),
        const Color(0xFFC9EAD0),
        Icons.trending_up_rounded,
      ),
      TransparencyBalanceStatus.deficit => (
        const Color(0xFFBA1A1A),
        const Color(0xFFFDF2F2),
        const Color(0xFFFCA5A5),
        Icons.trending_down_rounded,
      ),
      TransparencyBalanceStatus.balanced => (
        const Color(0xFF9C5E12),
        const Color(0xFFFFFAF0),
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
        const Color(0xFFB36E1B),
        const Color(0xFFFFFAF0),
        const Color(0xFFF0D49B),
        Icons.request_quote_outlined,
        'Phiếu tạm ứng',
      ),
      FinancialVoucherTypeFilter.contribution => (
        const Color(0xFF1F6E33),
        const Color(0xFFF3FAF5),
        const Color(0xFFC5E8CD),
        Icons.volunteer_activism_outlined,
        'Phiếu thu công đức',
      ),
      FinancialVoucherTypeFilter.settlement => (
        const Color(0xFF7A1518),
        const Color(0xFFFDF4F4),
        const Color(0xFFEBC5C5),
        Icons.receipt_long_outlined,
        'Phiếu chi quyết toán',
      ),
      FinancialVoucherTypeFilter.all => (
        const Color(0xFF5C4A42),
        const Color(0xFFFAF8F5),
        const Color(0xFFE5DDD5),
        Icons.description_outlined,
        'Chứng từ',
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final balanceStyle = _balanceStyle(summary.statusEnum);
    final settledCount = summary.settledVoucherCount;

    final incomeCard = _BalanceKpiCard(
      icon: Icons.savings_outlined,
      title: 'Tổng Thu Sự Kiện',
      valueText: summary.formattedTotalIncome,
      subtitle:
          'TM: ${summary.formattedCashIncome} • HV: ${summary.formattedInKindIncome}',
      accentColor: const Color(0xFF1F6E33),
      bgColor: const Color(0xFFF3FAF5),
      borderColor: const Color(0xFFC9EAD0),
    );

    final expenseCard = _BalanceKpiCard(
      icon: Icons.payments_outlined,
      title: 'Tổng Chi Tất Toán',
      valueText: summary.formattedTotalExpense,
      subtitle: summary.pendingExpense > 0
          ? 'Chờ đối soát: ${summary.formattedPendingExpense}'
          : 'Không có khoản chờ đối soát',
      accentColor: const Color(0xFF7A1518),
      bgColor: const Color(0xFFFDF4F4),
      borderColor: const Color(0xFFEBC5C5),
    );

    final balanceCard = _BalanceKpiCard(
      icon: balanceStyle.$4,
      title: 'Cân Đối Thu — Chi',
      valueText: summary.formattedBalance,
      subtitle: 'Trạng thái: ${summary.statusEnum.displayName}',
      badgeText: summary.statusEnum.displayName,
      accentColor: balanceStyle.$1,
      bgColor: balanceStyle.$2,
      borderColor: balanceStyle.$3,
    );

    final countCard = _BalanceKpiCard(
      icon: Icons.fact_check_outlined,
      title: 'Tổng Số Chứng Từ',
      valueText: '${summary.voucherCount} phiếu',
      subtitle: '$settledCount/${summary.voucherCount} chứng từ đã tất toán',
      accentColor: const Color(0xFF0F766E),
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
                Row(
                  children: [
                    Expanded(child: incomeCard),
                    const SizedBox(width: 10),
                    Expanded(child: expenseCard),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: balanceCard),
                    const SizedBox(width: 10),
                    Expanded(child: countCard),
                  ],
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
                const Wrap(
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
                          color: Color(0xFF7A1518),
                        ),
                        SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            'Bảng Kê Theo Loại Chứng Từ',
                            style: TextStyle(
                              fontFamily: 'Be Vietnam Pro',
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1F1610),
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'Chạm thẻ để lọc nhanh bên dưới • Cân đối giữ nguyên',
                      style: TextStyle(
                        fontFamily: 'Be Vietnam Pro',
                        fontSize: 11.5,
                        color: Color(0xFF6B584E),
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
          color: isSelected ? style.$2 : const Color(0xFFFAF9F6),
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
                            fontFamily: 'Be Vietnam Pro',
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2B1810),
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
                          '${item.count} phiếu',
                          style: TextStyle(
                            fontFamily: 'Be Vietnam Pro',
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
                      fontFamily: 'JetBrains Mono',
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: style.$1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${item.settledCount}/${item.count} đã tất toán',
                    style: const TextStyle(
                      fontFamily: 'Be Vietnam Pro',
                      fontSize: 11,
                      color: Color(0xFF6B584E),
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
                    fontFamily: 'Be Vietnam Pro',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF4A3B32),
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
              Text(
                valueText,
                style: TextStyle(
                  fontFamily: 'JetBrains Mono',
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: accentColor,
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
                      fontFamily: 'Be Vietnam Pro',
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
              fontFamily: 'Be Vietnam Pro',
              fontSize: 11,
              color: Color(0xFF6B584E),
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
