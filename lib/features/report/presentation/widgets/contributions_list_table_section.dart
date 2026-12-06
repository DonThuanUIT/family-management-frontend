import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../data/models/contributions_list_report_models.dart';

/// Bảng kê công đức trang trọng thích ứng Desktop (Bảng nhiều cột) & Mobile (Thẻ),
/// kèm điều khiển phân trang.
class ContributionsListTableSection extends StatelessWidget {
  final ContributionsListReportModel report;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int> onPageSizeChanged;

  const ContributionsListTableSection({
    super.key,
    required this.report,
    required this.onPageChanged,
    required this.onPageSizeChanged,
  });

  static (Color bg, Color text, Color border) _inKindBadgeStyle(
    String? rawStatus,
  ) {
    final lower = (rawStatus ?? '').trim().toLowerCase();
    return switch (lower) {
      'addedtocommonassets' => (
        const Color(0xFFDCFCE7),
        const Color(0xFF15803D),
        const Color(0xFF86EFAC),
      ),
      'consumed' => (
        const Color(0xFFE0F2FE),
        const Color(0xFF0369A1),
        const Color(0xFF7DD3FC),
      ),
      'returned' => (
        const Color(0xFFFFE4E6),
        const Color(0xFFBE123C),
        const Color(0xFFFDA4AF),
      ),
      _ => (
        const Color(0xFFFEF3C7),
        const Color(0xFFB45309),
        const Color(0xFFFCD34D),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final rows = report.rows;
    final pageMeta = report.page;
    final startIndex = pageMeta.page * pageMeta.size;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE6D7BC), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(8),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header trang trọng viền vàng đồng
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
                        Icons.auto_stories_outlined,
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
                            'Bảng Kê Công Đức Trang Trọng',
                            style: TextStyle(
                              fontFamily: 'Merriweather',
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF5D0E12),
                            ),
                          ),
                          Text(
                            'Ghi danh minh bạch từng khoản tiền mặt và hiện vật dâng cúng',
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
                if (report.generatedAt != null)
                  Text(
                    'Tổng hợp: ${AppFormatters.formatDateTime(report.generatedAt!)}',
                    style: const TextStyle(
                      fontFamily: 'Be Vietnam Pro',
                      fontSize: 11,
                      color: Color(0xFF7A6A60),
                    ),
                  ),
              ],
            ),
          ),

          if (rows.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: _EmptyReportState(),
            )
          else
            Padding(
              padding: const EdgeInsets.all(16),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth >= 920) {
                    return _DesktopCeremonialTable(
                      rows: rows,
                      startIndex: startIndex,
                      summary: report.summary,
                    );
                  }
                  return Column(
                    children: [
                      for (var i = 0; i < rows.length; i++) ...[
                        if (i > 0) const SizedBox(height: 10),
                        _MobileContributionCard(
                          index: startIndex + i + 1,
                          row: rows[i],
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),

          // Thanh phân trang dưới chân bảng
          if (pageMeta.totalElements > 0 || rows.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                color: Color(0xFFFAF8F5),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(17),
                ),
                border: Border(top: BorderSide(color: Color(0xFFEFE9E2))),
              ),
              child: Wrap(
                spacing: 12,
                runSpacing: 10,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Trang ${pageMeta.displayPage}/${pageMeta.totalPages == 0 ? 1 : pageMeta.totalPages} '
                    '• Tổng ${pageMeta.totalElements} phiếu đóng góp',
                    style: const TextStyle(
                      fontFamily: 'Be Vietnam Pro',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF4A3B32),
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Số dòng:',
                            style: TextStyle(
                              fontFamily: 'Be Vietnam Pro',
                              fontSize: 11.5,
                              color: Color(0xFF6B584E),
                            ),
                          ),
                          const SizedBox(width: 6),
                          DropdownButton<int>(
                            value: [20, 50, 100, 200].contains(pageMeta.size)
                                ? pageMeta.size
                                : 20,
                            underline: const SizedBox.shrink(),
                            isDense: true,
                            items: const [20, 50, 100, 200]
                                .map(
                                  (v) => DropdownMenuItem(
                                    value: v,
                                    child: Text(
                                      '$v',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v != null && v != pageMeta.size) {
                                onPageSizeChanged(v);
                              }
                            },
                          ),
                        ],
                      ),
                      OutlinedButton.icon(
                        onPressed: pageMeta.hasPrevious
                            ? () => onPageChanged(pageMeta.page - 1)
                            : null,
                        icon: const Icon(Icons.chevron_left_rounded, size: 18),
                        label: const Text('Trước'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF7A1518),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          minimumSize: const Size(0, 34),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: pageMeta.hasNext
                            ? () => onPageChanged(pageMeta.page + 1)
                            : null,
                        icon: const Icon(Icons.chevron_right_rounded, size: 18),
                        label: const Text('Sau'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF7A1518),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          minimumSize: const Size(0, 34),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _DesktopCeremonialTable extends StatelessWidget {
  final List<ContributionReportRowModel> rows;
  final int startIndex;
  final ContributionsReportSummaryModel summary;

  const _DesktopCeremonialTable({
    required this.rows,
    required this.startIndex,
    required this.summary,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE6D7BC)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Table(
        columnWidths: const {
          0: FixedColumnWidth(48),
          1: FlexColumnWidth(2.0),
          2: FlexColumnWidth(1.8),
          3: FlexColumnWidth(1.5),
          4: FlexColumnWidth(2.1),
          5: FlexColumnWidth(1.3),
          6: FlexColumnWidth(1.4),
        },
        border: const TableBorder(
          horizontalInside: BorderSide(color: Color(0xFFF2EAE0)),
        ),
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          TableRow(
            decoration: const BoxDecoration(color: Color(0xFFF6EFE3)),
            children: [
              _headerCell('STT', alignCenter: true),
              _headerCell('Người Dâng Cúng & Chi'),
              _headerCell('Sự Kiện & Thời Gian'),
              _headerCell('Tiền Mặt'),
              _headerCell('Hiện Vật & Tình Trạng'),
              _headerCell('Số Biên Lai'),
              _headerCell('Tổng Tiền', alignRight: true),
            ],
          ),
          for (var i = 0; i < rows.length; i++)
            _buildRow(startIndex + i + 1, rows[i]),
          TableRow(
            decoration: const BoxDecoration(color: Color(0xFFFCF6EA)),
            children: [
              const SizedBox.shrink(),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 12,
                ),
                child: Text(
                  'TỔNG HỢP (${summary.contributionCount} PHIẾU)',
                  style: const TextStyle(
                    fontFamily: 'Be Vietnam Pro',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF7A1518),
                  ),
                ),
              ),
              const SizedBox.shrink(),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 12,
                ),
                child: Text(
                  AppFormatters.formatVnd(summary.cashTotal.round()),
                  style: const TextStyle(
                    fontFamily: 'JetBrains Mono',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2E8B43),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 12,
                ),
                child: Text(
                  'Quy đổi: ${AppFormatters.formatVnd(summary.inKindTotal.round())}',
                  style: const TextStyle(
                    fontFamily: 'JetBrains Mono',
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFB36E1B),
                  ),
                ),
              ),
              const SizedBox.shrink(),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 12,
                ),
                child: Text(
                  AppFormatters.formatVnd(summary.grandTotal.round()),
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontFamily: 'JetBrains Mono',
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF7A1518),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  TableRow _buildRow(int index, ContributionReportRowModel row) {
    final statusStyle = ContributionsListTableSection._inKindBadgeStyle(
      row.inKindStatus,
    );

    return TableRow(
      decoration: BoxDecoration(
        color: index.isEven ? const Color(0xFFFFFDF9) : Colors.white,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
          child: Text(
            '$index',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'JetBrains Mono',
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF6B584E),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                row.memberFullName,
                style: const TextStyle(
                  fontFamily: 'Be Vietnam Pro',
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F1610),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                row.branchName,
                style: const TextStyle(
                  fontFamily: 'Be Vietnam Pro',
                  fontSize: 11,
                  color: Color(0xFF6B584E),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                row.eventName,
                style: const TextStyle(
                  fontFamily: 'Be Vietnam Pro',
                  fontSize: 12,
                  color: Color(0xFF2B1810),
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (row.contributionDate != null) ...[
                const SizedBox(height: 2),
                Text(
                  AppFormatters.formatDateTime(row.contributionDate!),
                  style: const TextStyle(
                    fontFamily: 'Be Vietnam Pro',
                    fontSize: 10.5,
                    color: Color(0xFF8A7A70),
                  ),
                ),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: row.isCash
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppFormatters.formatVnd(
                        (row.cashAmount ?? row.totalMonetaryValue).round(),
                      ),
                      style: const TextStyle(
                        fontFamily: 'JetBrains Mono',
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2E8B43),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      row.paymentMethodDisplayName,
                      style: const TextStyle(
                        fontFamily: 'Be Vietnam Pro',
                        fontSize: 10.5,
                        color: Color(0xFF6B584E),
                      ),
                    ),
                  ],
                )
              : const Text('—', style: TextStyle(color: Color(0xFF9A8B82))),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: row.isInKind
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${row.itemName ?? 'Hiện vật'} (${row.formattedQuantityUnit})',
                      style: const TextStyle(
                        fontFamily: 'Be Vietnam Pro',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2B1810),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: statusStyle.$1,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: statusStyle.$3),
                          ),
                          child: Text(
                            row.inKindStatusDisplayName,
                            style: TextStyle(
                              fontFamily: 'Be Vietnam Pro',
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: statusStyle.$2,
                            ),
                          ),
                        ),
                        if (row.conversionMethodDisplayName.isNotEmpty)
                          Text(
                            row.conversionMethodDisplayName,
                            style: const TextStyle(
                              fontFamily: 'Be Vietnam Pro',
                              fontSize: 10.5,
                              color: Color(0xFF7A6A60),
                            ),
                          ),
                      ],
                    ),
                  ],
                )
              : const Text('—', style: TextStyle(color: Color(0xFF9A8B82))),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: Text(
            row.receiptNumber ?? '—',
            style: const TextStyle(
              fontFamily: 'JetBrains Mono',
              fontSize: 11,
              color: Color(0xFF4A3B32),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: Text(
            row.formattedTotalMonetaryValue,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontFamily: 'JetBrains Mono',
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF7A1518),
            ),
          ),
        ),
      ],
    );
  }

  Widget _headerCell(
    String text, {
    bool alignRight = false,
    bool alignCenter = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
      child: Text(
        text,
        textAlign: alignCenter
            ? TextAlign.center
            : (alignRight ? TextAlign.right : TextAlign.left),
        style: const TextStyle(
          fontFamily: 'Be Vietnam Pro',
          fontSize: 11.5,
          fontWeight: FontWeight.bold,
          color: Color(0xFF4A3B32),
        ),
      ),
    );
  }
}

class _MobileContributionCard extends StatelessWidget {
  final int index;
  final ContributionReportRowModel row;

  const _MobileContributionCard({required this.index, required this.row});

  @override
  Widget build(BuildContext context) {
    final statusStyle = ContributionsListTableSection._inKindBadgeStyle(
      row.inKindStatus,
    );
    final initial = row.memberFullName.trim().isEmpty
        ? '?'
        : row.memberFullName
              .trim()
              .split(' ')
              .last
              .characters
              .first
              .toUpperCase();

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFFFDF9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE7DAC2)),
      ),
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: row.isCash
                    ? const Color(0xFFEAF7EE)
                    : const Color(0xFFFEF0D1),
                child: Text(
                  initial,
                  style: TextStyle(
                    fontFamily: 'Be Vietnam Pro',
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: row.isCash
                        ? const Color(0xFF2E8B43)
                        : const Color(0xFF9C5E12),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '#$index • ${row.memberFullName}',
                      style: const TextStyle(
                        fontFamily: 'Be Vietnam Pro',
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1F1610),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      row.branchName,
                      style: const TextStyle(
                        fontFamily: 'Be Vietnam Pro',
                        fontSize: 11.5,
                        color: Color(0xFF6B584E),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                row.formattedTotalMonetaryValue,
                style: const TextStyle(
                  fontFamily: 'JetBrains Mono',
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF7A1518),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFFAF6EE),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFECE2D0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: row.isCash
                            ? const Color(0xFFDCFCE7)
                            : const Color(0xFFFEF0D1),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        row.contributionTypeDisplayName,
                        style: TextStyle(
                          fontFamily: 'Be Vietnam Pro',
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: row.isCash
                              ? const Color(0xFF15803D)
                              : const Color(0xFF9C5E12),
                        ),
                      ),
                    ),
                    if (row.isInKind)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: statusStyle.$1,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: statusStyle.$3),
                        ),
                        child: Text(
                          row.inKindStatusDisplayName,
                          style: TextStyle(
                            fontFamily: 'Be Vietnam Pro',
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: statusStyle.$2,
                          ),
                        ),
                      ),
                    if (row.receiptNumber != null &&
                        row.receiptNumber!.isNotEmpty)
                      Text(
                        row.receiptNumber!,
                        style: const TextStyle(
                          fontFamily: 'JetBrains Mono',
                          fontSize: 10.5,
                          color: Color(0xFF5C4A42),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  row.isCash
                      ? '${row.paymentMethodDisplayName} • ${AppFormatters.formatVnd((row.cashAmount ?? row.totalMonetaryValue).round())}'
                      : '${row.itemName ?? 'Hiện vật'} (${row.formattedQuantityUnit}) • Quy đổi ${AppFormatters.formatVnd((row.convertedMonetaryValue ?? row.totalMonetaryValue).round())}',
                  style: const TextStyle(
                    fontFamily: 'Be Vietnam Pro',
                    fontSize: 12,
                    color: Color(0xFF2B1810),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Text(
                row.eventName,
                style: const TextStyle(
                  fontFamily: 'Be Vietnam Pro',
                  fontSize: 11,
                  color: Color(0xFF6B584E),
                ),
              ),
              if (row.contributionDate != null)
                Text(
                  AppFormatters.formatDateTime(row.contributionDate!),
                  style: const TextStyle(
                    fontFamily: 'Be Vietnam Pro',
                    fontSize: 11,
                    color: Color(0xFF8A7A70),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyReportState extends StatelessWidget {
  const _EmptyReportState();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: const [
        Icon(
          Icons.volunteer_activism_outlined,
          size: 40,
          color: Color(0xFF9A8B82),
        ),
        SizedBox(height: 10),
        Text(
          'Chưa có khoản đóng góp nào phù hợp bộ lọc',
          style: TextStyle(
            fontFamily: 'Be Vietnam Pro',
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Color(0xFF2B1810),
          ),
          textAlign: TextAlign.center,
        ),
        SizedBox(height: 4),
        Text(
          'Hãy thử mở rộng khoảng ngày hoặc bỏ bớt điều kiện lọc để xem toàn bộ công đức.',
          style: TextStyle(
            fontFamily: 'Be Vietnam Pro',
            fontSize: 12,
            color: Color(0xFF7A6A60),
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
