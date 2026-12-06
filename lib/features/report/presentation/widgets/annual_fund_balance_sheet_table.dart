import 'package:flutter/material.dart';

import '../../data/models/annual_fund_flow_report_models.dart';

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
                        color: const Color(0xFF7A1518),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.account_balance_rounded,
                        size: 18,
                        color: Color(0xFFF5D061),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Bảng Cân Đối Tài Chính Nhiều Năm',
                            style: TextStyle(
                              fontFamily: 'Merriweather',
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF5D0E12),
                            ),
                          ),
                          Text(
                            'Số dư đầu kỳ, thặng dư sự kiện kết chuyển, chi việc lớn và số dư cuối kỳ từng năm',
                            style: TextStyle(
                              fontFamily: 'Be Vietnam Pro',
                              fontSize: 11.5,
                              color: Color(0xFF6B584E),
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
                    '${years.length} năm tài chính',
                    style: const TextStyle(
                      fontFamily: 'Be Vietnam Pro',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF7A1518),
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (years.isEmpty)
            const Padding(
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
                    'Chưa phát sinh bút toán trên Sổ cái trong khoảng năm này',
                    style: TextStyle(
                      fontFamily: 'Be Vietnam Pro',
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2B1810),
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
              _headerCell('Năm Tài Chính'),
              _headerCell('Đầu Kỳ', alignRight: true),
              _headerCell('Thặng Dư Sự Kiện', alignRight: true),
              _headerCell('Tổng Thu Quỹ', alignRight: true),
              _headerCell('Chi Việc Lớn', alignRight: true),
              _headerCell('Số Dư Cuối Kỳ', alignRight: true),
              _headerCell('Khớp Sổ Cái', alignCenter: true),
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
                  'TỔNG HỢP (${s.yearCount} NĂM)',
                  style: const TextStyle(
                    fontFamily: 'Be Vietnam Pro',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF7A1518),
                  ),
                ),
              ),
              _footerMoneyCell(s.formattedOpeningBalance),
              _footerMoneyCell(
                s.formattedEventSurplusTotal,
                color: const Color(0xFF1F6E33),
              ),
              _footerMoneyCell(
                s.formattedTotalIncome,
                color: const Color(0xFF1F6E33),
              ),
              _footerMoneyCell(
                s.formattedCommonFundExpense,
                color: const Color(0xFF9C5E12),
              ),
              _footerMoneyCell(
                s.formattedClosingBalance,
                color: const Color(0xFF7A1518),
                fontSize: 13,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 12,
                ),
                child: Center(
                  child: _StatusBadge(
                    label: s.consistent ? 'Khớp 100%' : 'Có chênh lệch',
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
                    'Năm ${row.year}',
                    style: const TextStyle(
                      fontFamily: 'Be Vietnam Pro',
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1F1610),
                    ),
                  ),
                  if (row.sealed)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0F2FE),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFF7DD3FC)),
                      ),
                      child: const Text(
                        'Đã chốt sổ',
                        style: TextStyle(
                          fontFamily: 'Be Vietnam Pro',
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0369A1),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                '${row.entryCount} bút toán • ${row.eventCount} sự kiện',
                style: const TextStyle(
                  fontFamily: 'Be Vietnam Pro',
                  fontSize: 10.5,
                  color: Color(0xFF7A6A60),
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
              fontFamily: 'JetBrains Mono',
              fontSize: 12,
              color: Color(0xFF4A3B32),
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
                  fontFamily: 'JetBrains Mono',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: row.eventSurplusTotal >= 0
                      ? const Color(0xFF1F6E33)
                      : const Color(0xFFBA1A1A),
                ),
              ),
              if (row.adjustmentTotal != 0)
                Text(
                  'Đ/C: ${row.formattedAdjustmentTotal}',
                  style: const TextStyle(
                    fontFamily: 'Be Vietnam Pro',
                    fontSize: 10,
                    color: Color(0xFF6B584E),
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
              fontFamily: 'JetBrains Mono',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1F6E33),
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
                  fontFamily: 'JetBrains Mono',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF9C5E12),
                ),
              ),
              if ((row.totalExpense - row.commonFundExpense).abs() >= 1)
                Text(
                  'Tổng chi: ${row.formattedTotalExpense}',
                  style: const TextStyle(
                    fontFamily: 'Be Vietnam Pro',
                    fontSize: 10,
                    color: Color(0xFF7A6A60),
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
              fontFamily: 'JetBrains Mono',
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: Color(0xFF7A1518),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
          child: Center(
            child: _StatusBadge(
              label: row.consistent ? 'Khớp sổ cái' : 'Lệch sổ cái',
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
                    'Năm ${row.year}',
                    style: const TextStyle(
                      fontFamily: 'Merriweather',
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF5D0E12),
                    ),
                  ),
                  if (row.sealed)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE0F2FE),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFF7DD3FC)),
                      ),
                      child: const Text(
                        'Đã chốt sổ',
                        style: TextStyle(
                          fontFamily: 'Be Vietnam Pro',
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0369A1),
                        ),
                      ),
                    ),
                ],
              ),
              _StatusBadge(
                label: row.consistent ? 'Khớp sổ cái' : 'Lệch sổ cái',
                isOk: row.consistent,
              ),
            ],
          ),
          const SizedBox(height: 8),
          _MobileRowItem(
            'Số dư cuối kỳ:',
            row.formattedClosingBalance,
            bold: true,
          ),
          const SizedBox(height: 4),
          _MobileRowItem('Số dư đầu kỳ:', row.formattedOpeningBalance),
          const SizedBox(height: 4),
          _MobileRowItem('Tổng thu quỹ:', row.formattedTotalIncome),
          const SizedBox(height: 4),
          _MobileRowItem('Thặng dư SK:', row.formattedEventSurplusTotal),
          const SizedBox(height: 4),
          _MobileRowItem('Chi việc lớn:', row.formattedCommonFundExpense),
          const SizedBox(height: 6),
          Text(
            '${row.entryCount} bút toán sổ cái • ${row.eventCount} sự kiện kết chuyển',
            style: const TextStyle(
              fontFamily: 'Be Vietnam Pro',
              fontSize: 11,
              color: Color(0xFF6B584E),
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
          fontFamily: 'Be Vietnam Pro',
          fontSize: 11.5,
          fontWeight: FontWeight.bold,
          color: Color(0xFF5D0E12),
        ),
      ),
    );
  }

  Widget _footerMoneyCell(
    String value, {
    Color color = const Color(0xFF2B1810),
    double fontSize = 12,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Text(
        value,
        textAlign: TextAlign.right,
        style: TextStyle(
          fontFamily: 'JetBrains Mono',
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
              fontFamily: 'Be Vietnam Pro',
              fontSize: 12,
              color: Color(0xFF5C4A42),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'JetBrains Mono',
              fontSize: bold ? 14 : 12,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              color: bold ? const Color(0xFF7A1518) : const Color(0xFF1F1610),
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
    final bg = isOk ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2);
    final fg = isOk ? const Color(0xFF15803D) : const Color(0xFFBA1A1A);
    final border = isOk ? const Color(0xFF86EFAC) : const Color(0xFFFCA5A5);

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
                fontFamily: 'Be Vietnam Pro',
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
