import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/models/contributions_list_report_models.dart';
import '../../../../core/theme/app_theme.dart';

import '../../../../core/l10n/app_translator.dart';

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
        AppColors.emeraldSoft,
        AppColors.emerald,
        AppColors.emerald,
      ),
      'consumed' => (AppColors.goldSoft, AppColors.goldText, AppColors.gold),
      'returned' => (
        AppColors.primarySoft,
        AppColors.primary,
        AppColors.primary,
      ),
      _ => (AppColors.amberSoft, AppColors.amber, AppColors.gold),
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
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.auto_stories_outlined,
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
                            appTr('Bảng Kê Công Đức Trang Trọng'),
                            style: TextStyle(
                              fontFamily: AppTypography.serif,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryDeep,
                            ),
                          ),
                          Text(
                            appTr(
                              'Ghi danh minh bạch từng khoản tiền mặt và hiện vật đóng góp',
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
                if (report.generatedAt != null)
                  Text(
                    appTr(
                      'Tổng hợp: ${AppFormatters.formatDateTime(report.generatedAt!)}',
                    ),
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 11,
                      color: AppColors.inkMuted,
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
                color: AppColors.canvas,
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
                    'Trang ${pageMeta.displayPage}/${pageMeta.totalPages == 0 ? 1 : pageMeta.totalPages} ' +
                        appTr(
                          '• Tổng ${pageMeta.totalElements} phiếu đóng góp',
                        ),
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkSecondary,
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
                          Text(
                            appTr('Số dòng:'),
                            style: TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 11.5,
                              color: AppColors.inkMuted,
                            ),
                          ),
                          const SizedBox(width: 6),
                          DropdownButton<int>(
                            menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
                            borderRadius: AppTheme.dropdownBorderRadius,
                            dropdownColor: AppColors.surface,
                            style: AppTheme.dropdownTextStyle,
                            icon: AppTheme.dropdownIcon,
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
                        label: Text(appTr('Trước')),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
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
                          foregroundColor: AppColors.primary,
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
              _headerCell(appTr('Người Đóng góp & Chi')),
              _headerCell(appTr('Sự Kiện & Thời Gian')),
              _headerCell(appTr('Tiền Mặt')),
              _headerCell(appTr('Hiện Vật & Tình Trạng')),
              _headerCell(appTr('Số Biên Lai')),
              _headerCell(appTr('Tổng Tiền'), alignRight: true),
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
                  appTr('TỔNG HỢP (${summary.contributionCount} PHIẾU)'),
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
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
                    fontFamily: AppTypography.monoFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.emerald,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 12,
                ),
                child: Text(
                  appTr(
                    'Quy đổi: ${AppFormatters.formatVnd(summary.inKindTotal.round())}',
                  ),
                  style: const TextStyle(
                    fontFamily: AppTypography.monoFamily,
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.amber,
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
                    fontFamily: AppTypography.monoFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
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
              fontFamily: AppTypography.monoFamily,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.inkMuted,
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
                  fontFamily: AppTypography.sans,
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                row.branchName,
                style: const TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 11,
                  color: AppColors.inkMuted,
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
                  fontFamily: AppTypography.sans,
                  fontSize: 12,
                  color: AppColors.ink,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (row.contributionDate != null) ...[
                const SizedBox(height: 2),
                Text(
                  AppFormatters.formatDateTime(row.contributionDate!),
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 10.5,
                    color: AppColors.inkMuted,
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
                        fontFamily: AppTypography.monoFamily,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.emerald,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      row.paymentMethodDisplayName,
                      style: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 10.5,
                        color: AppColors.inkMuted,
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
                      appTr(
                        '${row.itemName ?? 'Hiện vật'} (${row.formattedQuantityUnit})',
                      ),
                      style: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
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
                              fontFamily: AppTypography.sans,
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
                              fontFamily: AppTypography.sans,
                              fontSize: 10.5,
                              color: AppColors.inkMuted,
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
              fontFamily: AppTypography.monoFamily,
              fontSize: 11,
              color: AppColors.inkSecondary,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: Text(
            row.formattedTotalMonetaryValue,
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontFamily: AppTypography.monoFamily,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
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
          fontFamily: AppTypography.sans,
          fontSize: 11.5,
          fontWeight: FontWeight.bold,
          color: AppColors.inkSecondary,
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
                    fontFamily: AppTypography.sans,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: row.isCash ? AppColors.emerald : AppColors.amber,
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
                        fontFamily: AppTypography.sans,
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      row.branchName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 11.5,
                        color: AppColors.inkMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 130),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    row.formattedTotalMonetaryValue,
                    maxLines: 1,
                    style: const TextStyle(
                      fontFamily: AppTypography.monoFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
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
                            ? AppColors.emeraldSoft
                            : const Color(0xFFFEF0D1),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        row.contributionTypeDisplayName,
                        style: TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: row.isCash
                              ? AppColors.emerald
                              : AppColors.amber,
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
                            fontFamily: AppTypography.sans,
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
                          fontFamily: AppTypography.monoFamily,
                          fontSize: 10.5,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  row.isCash
                      ? '${row.paymentMethodDisplayName} • ${AppFormatters.formatVnd((row.cashAmount ?? row.totalMonetaryValue).round())}'
                      : appTr(
                          '${row.itemName ?? 'Hiện vật'} (${row.formattedQuantityUnit}) • Quy đổi ${AppFormatters.formatVnd((row.convertedMonetaryValue ?? row.totalMonetaryValue).round())}',
                        ),
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 12,
                    color: AppColors.ink,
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
                  fontFamily: AppTypography.sans,
                  fontSize: 11,
                  color: AppColors.inkMuted,
                ),
              ),
              if (row.contributionDate != null)
                Text(
                  AppFormatters.formatDateTime(row.contributionDate!),
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 11,
                    color: AppColors.inkMuted,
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
      children: [
        Icon(
          Icons.volunteer_activism_outlined,
          size: 40,
          color: Color(0xFF9A8B82),
        ),
        SizedBox(height: 10),
        Text(
          appTr('Chưa có khoản đóng góp nào phù hợp bộ lọc'),
          style: TextStyle(
            fontFamily: AppTypography.sans,
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: AppColors.ink,
          ),
          textAlign: TextAlign.center,
        ),
        SizedBox(height: 4),
        Text(
          appTr(
            'Hãy thử mở rộng khoảng ngày hoặc bỏ bớt điều kiện lọc để xem toàn bộ công đức.',
          ),
          style: TextStyle(
            fontFamily: AppTypography.sans,
            fontSize: 12,
            color: AppColors.inkMuted,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
