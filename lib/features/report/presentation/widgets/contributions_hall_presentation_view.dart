import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/models/contributions_list_report_models.dart';

import '../../../../core/l10n/app_translator.dart';

/// Chế độ Trình Chiếu Tại Từ Đường ("BẢNG VÀNG CÔNG ĐỨC") — US-68.
/// Thiết kế trang trọng khung đỏ sơn mài viền vàng hoàng kim, chữ lớn dễ đọc từ xa
/// trên TV / máy chiếu hoặc khi in dán bảng tin.
class ContributionsHallPresentationView extends StatefulWidget {
  final ContributionsListReportModel report;
  final String eventTitle;
  final ValueChanged<int> onPageChanged;
  final VoidCallback onPrintPdf;
  final VoidCallback onExitPresentation;

  const ContributionsHallPresentationView({
    super.key,
    required this.report,
    required this.eventTitle,
    required this.onPageChanged,
    required this.onPrintPdf,
    required this.onExitPresentation,
  });

  @override
  State<ContributionsHallPresentationView> createState() =>
      _ContributionsHallPresentationViewState();
}

class _ContributionsHallPresentationViewState
    extends State<ContributionsHallPresentationView> {
  bool _autoAdvance = false;
  Timer? _autoTimer;

  @override
  void dispose() {
    _autoTimer?.cancel();
    super.dispose();
  }

  void _toggleAutoAdvance() {
    setState(() {
      _autoAdvance = !_autoAdvance;
      _autoTimer?.cancel();
      if (_autoAdvance && widget.report.page.totalPages > 1) {
        _autoTimer = Timer.periodic(const Duration(seconds: 8), (_) {
          if (!mounted) return;
          final meta = widget.report.page;
          if (meta.totalPages <= 1) return;
          final nextPage = (meta.page + 1) % meta.totalPages;
          widget.onPageChanged(nextPage);
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final pageMeta = report.page;
    final startIndex = pageMeta.page * pageMeta.size;

    final isNarrow = MediaQuery.sizeOf(context).width < 600;

    return Container(
      color: AppColors.primaryDeep,
      padding: EdgeInsets.all(isNarrow ? 10 : 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFFFFFDF7),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.gold, width: 3),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(80),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            padding: EdgeInsets.all(isNarrow ? 12 : 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Tiêu đề Bảng Vàng Công Đức
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.primary, Color(0xFF9A2326)],
                    ),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.gold, width: 1.5),
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final isWide = constraints.maxWidth >= 700;
                      final titleColumn = Column(
                        crossAxisAlignment: isWide
                            ? CrossAxisAlignment.start
                            : CrossAxisAlignment.center,
                        children: [
                          Text(
                            appTr('BẢNG VÀNG CÔNG ĐỨC'),
                            style: TextStyle(
                              fontFamily: AppTypography.serif,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.1,
                              color: AppColors.goldBright,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.eventTitle,
                            style: const TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      );

                      final totalBadge = Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withAlpha(45),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.goldBright),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              appTr('TỔNG CÔNG ĐỨC'),
                              style: TextStyle(
                                fontFamily: AppTypography.sans,
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.8,
                                color: AppColors.goldBright,
                              ),
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                AppFormatters.formatVnd(
                                  report.summary.grandTotal.round(),
                                ),
                                maxLines: 1,
                                style: const TextStyle(
                                  fontFamily: AppTypography.monoFamily,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            Text(
                              appTr(
                                '${report.summary.contributionCount} lượt đóng góp',
                              ),
                              style: TextStyle(
                                fontFamily: AppTypography.sans,
                                fontSize: 11,
                                color: Colors.white.withAlpha(220),
                              ),
                            ),
                          ],
                        ),
                      );

                      if (isWide) {
                        return Row(
                          children: [
                            Expanded(child: titleColumn),
                            const SizedBox(width: 16),
                            totalBadge,
                          ],
                        );
                      }
                      return Column(
                        children: [
                          titleColumn,
                          const SizedBox(height: 12),
                          totalBadge,
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),

                // Nội dung vinh danh
                Expanded(
                  child: report.rows.isEmpty
                      ? Center(
                          child: Text(
                            appTr('Chưa có dữ liệu công đức để trình chiếu.'),
                            style: TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 16,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        )
                      : SingleChildScrollView(
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              if (constraints.maxWidth >= 720) {
                                return _buildHonorTable(
                                  report.rows,
                                  startIndex,
                                );
                              }
                              return Column(
                                children: [
                                  for (
                                    var i = 0;
                                    i < report.rows.length;
                                    i++
                                  ) ...[
                                    if (i > 0) const SizedBox(height: 8),
                                    _buildCompactHonorCard(
                                      startIndex + i + 1,
                                      report.rows[i],
                                    ),
                                  ],
                                ],
                              );
                            },
                          ),
                        ),
                ),
                const SizedBox(height: 14),

                // Thanh điều khiển trình chiếu
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFBF5E8),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE6D5AD)),
                  ),
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            'Trang ${pageMeta.displayPage}/${pageMeta.totalPages == 0 ? 1 : pageMeta.totalPages}',
                            style: const TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryDeep,
                            ),
                          ),
                          IconButton(
                            tooltip: appTr('Trang trước'),
                            onPressed: pageMeta.hasPrevious
                                ? () => widget.onPageChanged(pageMeta.page - 1)
                                : null,
                            icon: const Icon(Icons.arrow_back_ios_new_rounded),
                            iconSize: 16,
                          ),
                          IconButton(
                            tooltip: 'Trang sau',
                            onPressed: pageMeta.hasNext
                                ? () => widget.onPageChanged(pageMeta.page + 1)
                                : null,
                            icon: const Icon(Icons.arrow_forward_ios_rounded),
                            iconSize: 16,
                          ),
                          if (pageMeta.totalPages > 1)
                            FilterChip(
                              label: Text(
                                _autoAdvance
                                    ? appTr('Đang tự động chuyển trang')
                                    : appTr('Tự động chuyển trang'),
                                style: const TextStyle(fontSize: 11.5),
                              ),
                              selected: _autoAdvance,
                              selectedColor: AppColors.goldBright,
                              onSelected: (_) => _toggleAutoAdvance(),
                            ),
                        ],
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          OutlinedButton.icon(
                            onPressed: widget.onPrintPdf,
                            icon: const Icon(Icons.print_outlined, size: 17),
                            label: Text(appTr('In Bảng Tin')),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              side: const BorderSide(color: AppColors.primary),
                            ),
                          ),
                          FilledButton.icon(
                            onPressed: widget.onExitPresentation,
                            icon: const Icon(Icons.fullscreen_exit, size: 17),
                            label: Text(appTr('Thoát Trình Chiếu')),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHonorTable(List<ContributionReportRowModel> rows, int startIdx) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE4D0A0), width: 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Table(
        columnWidths: const {
          0: FixedColumnWidth(56),
          1: FlexColumnWidth(2.2),
          2: FlexColumnWidth(1.5),
          3: FlexColumnWidth(2.4),
          4: FlexColumnWidth(1.5),
        },
        border: const TableBorder(
          horizontalInside: BorderSide(color: Color(0xFFF2E7CF)),
        ),
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          TableRow(
            decoration: const BoxDecoration(color: Color(0xFFF9F0DC)),
            children: [
              _honorHeader('STT', alignCenter: true),
              _honorHeader(appTr('Quý Danh Người Đóng góp')),
              _honorHeader(appTr('Chi / Nhánh')),
              _honorHeader(appTr('Nội Dung Công Đức')),
              _honorHeader(appTr('Giá Trị Ghi Sổ'), alignRight: true),
            ],
          ),
          for (var i = 0; i < rows.length; i++)
            TableRow(
              decoration: BoxDecoration(
                color: i.isOdd ? const Color(0xFFFFFBF2) : Colors.white,
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 14,
                  ),
                  child: Text(
                    '${startIdx + i + 1}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: AppTypography.monoFamily,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 14,
                  ),
                  child: Text(
                    rows[i].memberFullName,
                    style: const TextStyle(
                      fontFamily: AppTypography.serif,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 14,
                  ),
                  child: Text(
                    rows[i].branchName,
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 13.5,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 14,
                  ),
                  child: Text(
                    rows[i].isCash
                        ? appTr(
                            'Công đức tiền mặt (${rows[i].paymentMethodDisplayName})',
                          )
                        : appTr(
                            '${rows[i].itemName ?? 'Hiện vật'} (${rows[i].formattedQuantityUnit})',
                          ),
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 13.5,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 14,
                  ),
                  child: Text(
                    rows[i].formattedTotalMonetaryValue,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontFamily: AppTypography.monoFamily,
                      fontSize: 15,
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

  Widget _buildCompactHonorCard(int index, ContributionReportRowModel row) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE4D0A0)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$index. ${row.memberFullName}',
                  style: const TextStyle(
                    fontFamily: AppTypography.serif,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  appTr(
                    '${row.branchName} • ${row.isCash ? row.paymentMethodDisplayName : '${row.itemName ?? 'Hiện vật'} (${row.formattedQuantityUnit})'}',
                  ),
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 12,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            row.formattedTotalMonetaryValue,
            style: const TextStyle(
              fontFamily: AppTypography.monoFamily,
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _honorHeader(
    String text, {
    bool alignRight = false,
    bool alignCenter = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Text(
        text,
        textAlign: alignCenter
            ? TextAlign.center
            : (alignRight ? TextAlign.right : TextAlign.left),
        style: const TextStyle(
          fontFamily: AppTypography.sans,
          fontSize: 12.5,
          fontWeight: FontWeight.bold,
          color: AppColors.primaryDeep,
        ),
      ),
    );
  }
}
