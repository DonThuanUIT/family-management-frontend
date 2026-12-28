import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

import '../../data/models/financial_vouchers_report_models.dart';
import 'invoice_preview_dialog.dart';
import '../../../../core/theme/app_theme.dart';

import '../../../../core/l10n/app_translator.dart';

/// Bảng kê chi tiết chứng từ tài chính sự kiện (US-70):
/// - Desktop: Bảng nhiều cột (Loại, Mã phiếu, Ngày lập, Người liên quan, Số tiền, Trạng thái tất toán)
/// - Mobile: Thẻ thích ứng dùng Wrap chống tràn ngang
/// - Hỗ trợ tìm kiếm nhanh, xem hóa đơn đính kèm và phân trang
class FinancialVouchersLedgerSection extends StatelessWidget {
  final FinancialVouchersReportModel report;
  final String searchQuery;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int> onPageSizeChanged;

  const FinancialVouchersLedgerSection({
    super.key,
    required this.report,
    required this.searchQuery,
    required this.onPageChanged,
    required this.onPageSizeChanged,
  });

  List<FinancialVoucherRowModel> _filteredVouchers() {
    final keyword = searchQuery.trim().toLowerCase();
    if (keyword.isEmpty) return report.vouchers;
    return report.vouchers.where((v) {
      return v.voucherCode.toLowerCase().contains(keyword) ||
          v.relatedPersonName.toLowerCase().contains(keyword) ||
          (v.referenceLabel?.toLowerCase().contains(keyword) ?? false) ||
          (v.notes?.toLowerCase().contains(keyword) ?? false) ||
          v.statusLabel.toLowerCase().contains(keyword);
    }).toList();
  }

  static (Color bg, Color fg, Color border, IconData icon) _typeBadgeStyle(
    FinancialVoucherTypeFilter type,
  ) {
    return switch (type) {
      FinancialVoucherTypeFilter.advance => (
        AppColors.amberSoft,
        AppColors.amber,
        AppColors.gold,
        Icons.request_quote_outlined,
      ),
      FinancialVoucherTypeFilter.contribution => (
        AppColors.emeraldSoft,
        AppColors.emerald,
        AppColors.emerald,
        Icons.volunteer_activism_outlined,
      ),
      FinancialVoucherTypeFilter.settlement => (
        AppColors.dangerSoft,
        AppColors.primary,
        const Color(0xFFFCA5A5),
        Icons.receipt_long_outlined,
      ),
      FinancialVoucherTypeFilter.all => (
        const Color(0xFFF3EFE9),
        AppColors.inkSecondary,
        AppColors.borderStrong,
        Icons.description_outlined,
      ),
    };
  }

  static (Color bg, Color fg, Color border, IconData icon) _statusBadgeStyle(
    FinancialVoucherRowModel row,
  ) {
    if (row.isReturnedInKind) {
      return (
        AppColors.primarySoft,
        AppColors.primary,
        AppColors.primary,
        Icons.assignment_return_outlined,
      );
    }
    if (row.isOverdue) {
      return (
        AppColors.dangerSoft,
        AppColors.danger,
        const Color(0xFFFCA5A5),
        Icons.warning_amber_rounded,
      );
    }
    if (row.settled) {
      return (
        AppColors.emeraldSoft,
        AppColors.emerald,
        AppColors.emerald,
        Icons.check_circle_outline_rounded,
      );
    }
    return (
      AppColors.amberSoft,
      AppColors.amber,
      AppColors.gold,
      Icons.schedule_rounded,
    );
  }

  @override
  Widget build(BuildContext context) {
    final rows = _filteredVouchers();
    final pageMeta = report.page;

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
          // Header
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
                        Icons.receipt_long_rounded,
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
                            appTr('Bảng Kê Chi Tiết Chứng Từ Tài Chính'),
                            style: TextStyle(
                              fontFamily: AppTypography.serif,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryDeep,
                            ),
                          ),
                          Text(
                            appTr(
                              'Tạm ứng, thu công đức và chi quyết toán của sự kiện (mới nhất trước)',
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
                    searchQuery.trim().isEmpty
                        ? appTr('${pageMeta.totalElements} chứng từ')
                        : appTr(
                            '${rows.length} / ${report.vouchers.length} trên trang',
                          ),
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

          if (rows.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 38, horizontal: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 40,
                    color: Color(0xFF9A8B82),
                  ),
                  SizedBox(height: 10),
                  Text(
                    appTr('Không có chứng từ nào khớp bộ lọc hiện tại'),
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
                      'Hãy thử chuyển về Tất cả chứng từ hoặc xóa từ khóa tìm kiếm.',
                    ),
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12,
                      color: AppColors.inkMuted,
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
                    return _buildDesktopTable(context, rows);
                  }
                  return Column(
                    children: [
                      for (var i = 0; i < rows.length; i++) ...[
                        if (i > 0) const SizedBox(height: 10),
                        _buildMobileCard(context, rows[i]),
                      ],
                    ],
                  );
                },
              ),
            ),

          if (pageMeta.totalElements > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: const BoxDecoration(
                color: Color(0xFFFAF8F4),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(17),
                ),
                border: Border(top: BorderSide(color: Color(0xFFE8DAC0))),
              ),
              child: Wrap(
                spacing: 12,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Trang ${pageMeta.page + 1} / '
                            '${pageMeta.totalPages == 0 ? 1 : pageMeta.totalPages} ' +
                        appTr('• Tổng ${pageMeta.totalElements} chứng từ'),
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
                                : 50,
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

  Widget _buildDesktopTable(
    BuildContext context,
    List<FinancialVoucherRowModel> rows,
  ) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE6D7BC)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Table(
        columnWidths: const {
          0: FlexColumnWidth(1.25),
          1: FlexColumnWidth(1.5),
          2: FlexColumnWidth(1.15),
          3: FlexColumnWidth(2.15),
          4: FlexColumnWidth(1.25),
          5: FlexColumnWidth(1.65),
        },
        border: const TableBorder(
          horizontalInside: BorderSide(color: Color(0xFFF2EAE0)),
        ),
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          TableRow(
            decoration: const BoxDecoration(color: Color(0xFFF6EFE3)),
            children: [
              _headerCell(appTr('Loại')),
              _headerCell(appTr('Mã Phiếu')),
              _headerCell(appTr('Ngày Lập')),
              _headerCell(appTr('Người Liên Quan & Hạng Mục')),
              _headerCell(appTr('Số Tiền'), alignRight: true),
              _headerCell(appTr('Trạng Thái Quyết Toán')),
            ],
          ),
          for (var i = 0; i < rows.length; i++)
            _buildDesktopRow(context, rows[i], isAlternate: i.isOdd),
        ],
      ),
    );
  }

  TableRow _buildDesktopRow(
    BuildContext context,
    FinancialVoucherRowModel row, {
    required bool isAlternate,
  }) {
    final typeStyle = _typeBadgeStyle(row.typeEnum);
    final statusStyle = _statusBadgeStyle(row);

    return TableRow(
      decoration: BoxDecoration(
        color: isAlternate ? const Color(0xFFFFFDF9) : Colors.white,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: Align(
            alignment: Alignment.centerLeft,
            child: _PillBadge(
              label: row.voucherTypeLabel,
              bg: typeStyle.$1,
              fg: typeStyle.$2,
              border: typeStyle.$3,
              icon: typeStyle.$4,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                row.voucherCode,
                style: const TextStyle(
                  fontFamily: AppTypography.monoFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.ink,
                ),
              ),
              if (row.paymentMethodLabel != null)
                Text(
                  row.paymentMethodLabel!,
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                row.formattedIssuedDateOnly,
                style: const TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              if (row.isOverdue)
                Text(
                  appTr('Hạn: ${row.formattedDeadline}'),
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.danger,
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
                row.relatedPersonName,
                style: const TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: AppColors.ink,
                ),
              ),
              if (row.referenceLabel != null)
                Text(
                  row.referenceLabel!,
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 11,
                    color: AppColors.inkSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              if (row.notes != null)
                Text(
                  row.notes!,
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 10.5,
                    color: AppColors.inkMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                row.formattedAmount,
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontFamily: AppTypography.monoFamily,
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  decoration: row.isReturnedInKind
                      ? TextDecoration.lineThrough
                      : null,
                  color: row.isReturnedInKind
                      ? AppColors.inkMuted
                      : AppColors.ink,
                ),
              ),
              if (row.isReturnedInKind)
                Text(
                  appTr('Không tính thu'),
                  style: TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 10,
                    color: AppColors.primary,
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: Wrap(
            spacing: 6,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _PillBadge(
                label: row.statusLabel,
                bg: statusStyle.$1,
                fg: statusStyle.$2,
                border: statusStyle.$3,
                icon: statusStyle.$4,
              ),
              if (row.hasInvoice)
                IconButton(
                  tooltip: appTr('Xem chứng từ hóa đơn'),
                  onPressed: () => InvoicePreviewDialog.show(
                    context,
                    settlementVoucherId: row.voucherId,
                    taskName: row.referenceLabel ?? row.voucherCode,
                    attachmentUrls: row.invoiceAttachments,
                  ),
                  icon: const Icon(
                    Icons.attach_file_rounded,
                    size: 17,
                    color: AppColors.primary,
                  ),
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 28,
                    minHeight: 28,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobileCard(BuildContext context, FinancialVoucherRowModel row) {
    final typeStyle = _typeBadgeStyle(row.typeEnum);
    final statusStyle = _statusBadgeStyle(row);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE6D7BC)),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 4,
              decoration: BoxDecoration(
                color: typeStyle.$2,
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(13),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _PillBadge(
                            label: row.voucherTypeLabel,
                            bg: typeStyle.$1,
                            fg: typeStyle.$2,
                            border: typeStyle.$3,
                            icon: typeStyle.$4,
                          ),
                          Text(
                            row.voucherCode,
                            style: const TextStyle(
                              fontFamily: AppTypography.monoFamily,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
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
                            row.relatedPersonName,
                            style: const TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: AppColors.ink,
                            ),
                          ),
                          Text(
                            row.formattedAmount,
                            style: TextStyle(
                              fontFamily: AppTypography.monoFamily,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              decoration: row.isReturnedInKind
                                  ? TextDecoration.lineThrough
                                  : null,
                              color: row.isReturnedInKind
                                  ? AppColors.inkMuted
                                  : AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (row.referenceLabel != null || row.notes != null) ...[
                      const SizedBox(height: 5),
                      Text(
                        [
                          if (row.referenceLabel != null) row.referenceLabel!,
                          if (row.notes != null) row.notes!,
                        ].join(' • '),
                        style: const TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 11.5,
                          color: AppColors.inkSecondary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          _PillBadge(
                            label: row.statusLabel,
                            bg: statusStyle.$1,
                            fg: statusStyle.$2,
                            border: statusStyle.$3,
                            icon: statusStyle.$4,
                          ),
                          Text(
                            appTr('Lập: ${row.formattedIssuedDateOnly}'),
                            style: const TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 11,
                              color: AppColors.inkMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (row.hasInvoice) ...[
                      const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () => InvoicePreviewDialog.show(
                            context,
                            settlementVoucherId: row.voucherId,
                            taskName: row.referenceLabel ?? row.voucherCode,
                            attachmentUrls: row.invoiceAttachments,
                          ),
                          icon: const Icon(Icons.attach_file_rounded, size: 15),
                          label: Text(
                            appTr('Xem hóa đơn'),
                            style: TextStyle(fontSize: 11.5),
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.primary,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            minimumSize: const Size(0, 28),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _headerCell(String text, {bool alignRight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Text(
        text,
        textAlign: alignRight ? TextAlign.right : TextAlign.left,
        style: const TextStyle(
          fontFamily: AppTypography.sans,
          fontSize: 11.5,
          fontWeight: FontWeight.bold,
          color: AppColors.primaryDeep,
        ),
      ),
    );
  }
}

class _PillBadge extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;
  final Color border;
  final IconData icon;

  const _PillBadge({
    required this.label,
    required this.bg,
    required this.fg,
    required this.border,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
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
          Icon(icon, size: 12.5, color: fg),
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
