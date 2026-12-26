import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

import '../../data/models/annual_fund_flow_report_models.dart';

import '../../../../core/l10n/app_translator.dart';

/// Bảng cân đối tài chính nhiều năm của Quỹ chung Dòng họ (US-71).
class AnnualFundBalanceSheetTable extends StatelessWidget {
  final AnnualFundFlowReportModel report;

  const AnnualFundBalanceSheetTable({super.key, required this.report});

  @override
  Widget build(BuildContext context) {
    final years = report.years;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE6D7BC), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(6),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: const BoxDecoration(
              color: Color(0xFFFBF6EE),
              borderRadius: BorderRadius.vertical(top: Radius.circular(17)),
              border: Border(bottom: BorderSide(color: Color(0xFFE8DAC0))),
            ),
            child: Wrap(
              spacing: 12,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.account_balance_rounded,
                        size: 18,
                        color: AppColors.goldBright,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            appTr('Bảng Cân Đối Tài Chính Nhiều Năm'),
                            style: TextStyle(
                              fontFamily: AppTypography.serif,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryDeep,
                            ),
                          ),
                          Text(
                            appTr(
                              'Số dư đầu kỳ, tiền còn dư sự kiện kết chuyển, chi việc lớn và số dư cuối kỳ từng năm',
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
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: const Color(0xFFE2CFA5)),
                  ),
                  child: Text(
                    appTr('${years.length} năm tài chính'),
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (years.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 38, horizontal: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.account_balance_outlined,
                    size: 40,
                    color: Color(0xFF9A8B82),
                  ),
                  SizedBox(height: 10),
                  Text(
                    appTr(
                      'Chưa phát sinh giao dịch trên Sổ cái trong khoảng năm này',
                    ),
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.ink,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.all(16),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth >= 960) {
                    return _buildDesktopTable(years);
                  }
                  return Column(
                    children: [
                      for (var i = 0; i < years.length; i++) ...[
                        if (i > 0) const SizedBox(height: 10),
                        _buildMobileCard(years[i]),
                      ],
                    ],
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDesktopTable(List<AnnualFundFlowYearModel> years) {
    final s = report.summary;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE6D7BC)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Table(
        columnWidths: const {
          0: FlexColumnWidth(1.45),
          1: FlexColumnWidth(1.3),
          2: FlexColumnWidth(1.35),
          3: FlexColumnWidth(1.3),
          4: FlexColumnWidth(1.3),
          5: FlexColumnWidth(1.4),
          6: FlexColumnWidth(1.25),
        },
        border: const TableBorder(
          horizontalInside: BorderSide(color: Color(0xFFF2EAE0)),
        ),
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          TableRow(
            decoration: const BoxDecoration(color: Color(0xFFF6EFE3)),
            children: [
              _headerCell(appTr('Năm Tài Chính')),
              _headerCell(appTr('Đầu Kỳ'), alignRight: true),
              _headerCell(appTr('Thặng Dư Sự Kiện'), alignRight: true),
              _headerCell(appTr('Tổng Thu Quỹ'), alignRight: true),
              _headerCell(appTr('Chi Việc Lớn'), alignRight: true),
              _headerCell(appTr('Số Dư Cuối Kỳ'), alignRight: true),
              _headerCell(appTr('Khớp Sổ Cái'), alignCenter: true),
            ],
          ),
          for (var i = 0; i < years.length; i++)
            _buildDesktopRow(years[i], isAlternate: i.isOdd),
          TableRow(
            decoration: const BoxDecoration(color: Color(0xFFFCF6EA)),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 12,
                ),
                child: Text(
                  appTr('TỔNG HỢP (${s.yearCount} NĂM)'),
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ),
              _footerMoneyCell(s.formattedOpeningBalance),
              _footerMoneyCell(
                s.formattedEventSurplusTotal,
                color: AppColors.emerald,
              ),
              _footerMoneyCell(
                s.formattedTotalIncome,
                color: AppColors.emerald,
              ),
              _footerMoneyCell(
                s.formattedCommonFundExpense,
                color: AppColors.amber,
              ),
              _footerMoneyCell(
                s.formattedClosingBalance,
                color: AppColors.primary,
                fontSize: 13,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 12,
                ),
                child: Center(
                  child: _StatusBadge(
                    label: s.consistent
                        ? appTr('Khớp 100%')
                        : appTr('Có chênh lệch'),
                    isOk: s.consistent,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  TableRow _buildDesktopRow(
    AnnualFundFlowYearModel row, {
    required bool isAlternate,
  }) {
    return TableRow(
      decoration: BoxDecoration(
        color: isAlternate ? const Color(0xFFFFFDF9) : Colors.white,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    appTr('Năm ${row.year}'),
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.ink,
                    ),
                  ),
                  if (row.sealed)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.goldSoft,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppColors.gold),
                      ),
                      child: Text(
                        appTr('Đã chốt sổ'),
                        style: TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.goldText,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                appTr(
                  '${row.entryCount} giao dịch • ${row.eventCount} sự kiện',
                ),
                style: const TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 10.5,
                  color: AppColors.inkMuted,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: Text(
            row.formattedOpeningBalance,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontFamily: AppTypography.monoFamily,
              fontSize: 12,
              color: AppColors.inkSecondary,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                row.formattedEventSurplusTotal,
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontFamily: AppTypography.monoFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: row.eventSurplusTotal >= 0
                      ? AppColors.emerald
                      : AppColors.danger,
                ),
              ),
              if (row.adjustmentTotal != 0)
                Text(
                  appTr('Đ/C: ${row.formattedAdjustmentTotal}'),
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 10,
                    color: AppColors.inkMuted,
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: Text(
            row.formattedTotalIncome,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontFamily: AppTypography.monoFamily,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.emerald,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                row.formattedCommonFundExpense,
                textAlign: TextAlign.right,
                style: const TextStyle(
                  fontFamily: AppTypography.monoFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.amber,
                ),
              ),
              if ((row.totalExpense - row.commonFundExpense).abs() >= 1)
                Text(
                  appTr('Tổng chi: ${row.formattedTotalExpense}'),
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 10,
                    color: AppColors.inkMuted,
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: Text(
            row.formattedClosingBalance,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontFamily: AppTypography.monoFamily,
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
          child: Center(
            child: _StatusBadge(
              label: row.consistent
                  ? appTr('Khớp sổ cái')
                  : appTr('Lệch sổ cái'),
              isOk: row.consistent,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMobileCard(AnnualFundFlowYearModel row) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: row.consistent
              ? const Color(0xFFE6D7BC)
              : const Color(0xFFFCA5A5),
        ),
      ),
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    appTr('Năm ${row.year}'),
                    style: const TextStyle(
                      fontFamily: AppTypography.serif,
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primaryDeep,
                    ),
                  ),
                  if (row.sealed)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.goldSoft,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppColors.gold),
                      ),
                      child: Text(
                        appTr('Đã chốt sổ'),
                        style: TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.goldText,
                        ),
                      ),
                    ),
                ],
              ),
              _StatusBadge(
                label: row.consistent
                    ? appTr('Khớp sổ cái')
                    : appTr('Lệch sổ cái'),
                isOk: row.consistent,
              ),
            ],
          ),
          const SizedBox(height: 8),
          _MobileRowItem(
            appTr('Số dư cuối kỳ:'),
            row.formattedClosingBalance,
            bold: true,
          ),
          const SizedBox(height: 4),
          _MobileRowItem(appTr('Số dư đầu kỳ:'), row.formattedOpeningBalance),
          const SizedBox(height: 4),
          _MobileRowItem(appTr('Tổng thu quỹ:'), row.formattedTotalIncome),
          const SizedBox(height: 4),
          _MobileRowItem(
            appTr('Tiền còn dư SK:'),
            row.formattedEventSurplusTotal,
          ),
          const SizedBox(height: 4),
          _MobileRowItem(
            appTr('Chi việc lớn:'),
            row.formattedCommonFundExpense,
          ),
          const SizedBox(height: 6),
          Text(
            appTr(
              '${row.entryCount} giao dịch sổ cái • ${row.eventCount} sự kiện kết chuyển',
            ),
            style: const TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 11,
              color: AppColors.inkMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _headerCell(
    String text, {
    bool alignRight = false,
    bool alignCenter = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Text(
        text,
        textAlign: alignCenter
            ? TextAlign.center
            : (alignRight ? TextAlign.right : TextAlign.left),
        style: const TextStyle(
          fontFamily: AppTypography.sans,
          fontSize: 11.5,
          fontWeight: FontWeight.bold,
          color: AppColors.primaryDeep,
        ),
      ),
    );
  }

  Widget _footerMoneyCell(
    String value, {
    Color color = AppColors.ink,
    double fontSize = 12,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Text(
        value,
        textAlign: TextAlign.right,
        style: TextStyle(
          fontFamily: AppTypography.monoFamily,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}

class _MobileRowItem extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;

  const _MobileRowItem(this.label, this.value, {this.bold = false});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        spacing: 8,
        runSpacing: 2,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 12,
              color: AppColors.inkSecondary,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontFamily: AppTypography.monoFamily,
              fontSize: bold ? 14 : 12,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              color: bold ? AppColors.primary : AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String label;
  final bool isOk;

  const _StatusBadge({required this.label, required this.isOk});

  @override
  Widget build(BuildContext context) {
    final bg = isOk ? AppColors.emeraldSoft : AppColors.dangerSoft;
    final fg = isOk ? AppColors.emerald : AppColors.danger;
    final border = isOk ? AppColors.emerald : const Color(0xFFFCA5A5);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isOk
                ? Icons.check_circle_outline_rounded
                : Icons.warning_amber_rounded,
            size: 13,
            color: fg,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
