import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/models/event_transparency_report_models.dart';
import 'invoice_preview_dialog.dart';

import '../../../../core/l10n/app_translator.dart';

/// Mục 2: Chi Tiết Thực Chi Đã Tất Toán — tự động thích ứng dạng bảng (Desktop)
/// và dạng thẻ rõ ràng (Mobile), có tìm kiếm và xem ảnh hóa đơn chứng từ.
class ActualExpenseListSection extends StatefulWidget {
  final EventTransparencyReportModel report;

  const ActualExpenseListSection({super.key, required this.report});

  @override
  State<ActualExpenseListSection> createState() =>
      _ActualExpenseListSectionState();
}

class _ActualExpenseListSectionState extends State<ActualExpenseListSection> {
  final TextEditingController _searchController = TextEditingController();
  bool _expanded = true;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ActualExpenseItemModel> get _filteredExpenses {
    final items = widget.report.actualExpenses;
    final normalized = _query.trim().toLowerCase();
    if (normalized.isEmpty) return items;
    return items.where((item) {
      return item.taskName.toLowerCase().contains(normalized) ||
          item.recipientMemberName.toLowerCase().contains(normalized) ||
          item.settlementVoucherId.toLowerCase().contains(normalized) ||
          item.advanceVoucherId.toLowerCase().contains(normalized) ||
          (item.expenseNotes ?? '').toLowerCase().contains(normalized);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final filtered = _filteredExpenses;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE8DFD8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(6),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            onTap: () => setState(() => _expanded = !_expanded),
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFBEBEB),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.receipt_long_outlined,
                      size: 18,
                      color: Color(0xFF8B1E1E),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          appTr(
                            '2. Chi tiết thực chi đã hoàn tất (${report.actualExpenseCount})',
                          ),
                          style: const TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 14.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1F1610),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          appTr('Tổng thực chi đã đối soát: ') +
                              '${AppFormatters.formatVnd(report.totalActualExpense.round())}',
                          style: const TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFBA1A1A),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _expanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: const Color(0xFF6B584E),
                  ),
                ],
              ),
            ),
          ),
          if (_expanded) ...[
            const Divider(height: 1, color: Color(0xFFF0EBE6)),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (report.actualExpenses.length >= 2) ...[
                    TextField(
                      controller: _searchController,
                      onChanged: (value) => setState(() => _query = value),
                      decoration: InputDecoration(
                        hintText: appTr(
                          'Tìm theo hạng mục, người phụ trách, mã phiếu...',
                        ),
                        hintStyle: const TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 12.5,
                          color: Color(0xFF8A7A70),
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          size: 19,
                          color: Color(0xFF7A6A60),
                        ),
                        suffixIcon: _query.isNotEmpty
                            ? IconButton(
                                tooltip: appTr('Xóa tìm kiếm'),
                                icon: const Icon(Icons.close_rounded, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _query = '');
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: const Color(0xFFFAF8F5),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFFE5DDD5),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFFE5DDD5),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFF8B1E1E),
                            width: 1.3,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (report.actualExpenses.isEmpty)
                    const _EmptyExpenseState(isSearchResult: false)
                  else if (filtered.isEmpty)
                    const _EmptyExpenseState(isSearchResult: true)
                  else
                    LayoutBuilder(
                      builder: (context, constraints) {
                        if (constraints.maxWidth >= 820) {
                          return _DesktopExpenseTable(
                            items: filtered,
                            isFiltered: _query.trim().isNotEmpty,
                          );
                        }
                        return Column(
                          children: [
                            for (var i = 0; i < filtered.length; i++) ...[
                              if (i > 0) const SizedBox(height: 10),
                              _MobileExpenseCard(item: filtered[i]),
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
      ),
    );
  }
}

class _MobileExpenseCard extends StatelessWidget {
  final ActualExpenseItemModel item;

  const _MobileExpenseCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final settledText = item.settledAt != null
        ? AppFormatters.formatDate(item.settledAt!)
        : null;

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFAF8F5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEAE2DA)),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.taskName,
                      style: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 13.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1F1610),
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: const Color(0xFF86EFAC)),
                          ),
                          child: Text(
                            item.statusDisplayName,
                            style: const TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF15803D),
                            ),
                          ),
                        ),
                        if (item.settlementVoucherId.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: const Color(0xFFE0D7CE),
                              ),
                            ),
                            child: Text(
                              item.settlementVoucherId,
                              style: const TextStyle(
                                fontFamily: AppTypography.monoFamily,
                                fontSize: 10,
                                color: Color(0xFF5C4A42),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                item.formattedActualExpenseAmount,
                style: const TextStyle(
                  fontFamily: AppTypography.monoFamily,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF8B1E1E),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(
                Icons.person_outline_rounded,
                size: 14,
                color: Color(0xFF6B584E),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  appTr('Phụ trách: ${item.recipientMemberName}'),
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 12,
                    color: Color(0xFF4A3B32),
                  ),
                ),
              ),
              if (settledText != null)
                Text(
                  settledText,
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 11,
                    color: Color(0xFF7A6A60),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFEDE6DE)),
            ),
            child: Wrap(
              spacing: 12,
              runSpacing: 4,
              alignment: WrapAlignment.spaceBetween,
              children: [
                Text(
                  appTr('Tạm ứng: ${item.formattedAdvanceAmount}'),
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 11.5,
                    color: Color(0xFF5C4A42),
                  ),
                ),
                Text(
                  '${item.differenceLabel}: ${item.formattedDifferenceWithSign}',
                  style: TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: item.isAdditionalPayment
                        ? const Color(0xFFB45309)
                        : (item.isRefund
                              ? const Color(0xFF15803D)
                              : const Color(0xFF5C4A42)),
                  ),
                ),
              ],
            ),
          ),
          if (item.expenseNotes != null &&
              item.expenseNotes!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              item.expenseNotes!.trim(),
              style: const TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 11.5,
                color: Color(0xFF5C4A42),
                height: 1.4,
              ),
            ),
          ],
          if (item.hasInvoiceAttachment) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: () => InvoicePreviewDialog.show(
                  context,
                  settlementVoucherId: item.settlementVoucherId,
                  taskName: item.taskName,
                  attachmentUrls: item.invoiceAttachmentUrls,
                ),
                icon: const Icon(Icons.photo_library_outlined, size: 15),
                label: Text(
                  appTr(
                    'Xem hóa đơn chứng từ (${item.invoiceAttachmentUrls.length})',
                  ),
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF8B1E1E),
                  side: const BorderSide(color: Color(0xFFDFC8C4)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  minimumSize: const Size(0, 32),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DesktopExpenseTable extends StatelessWidget {
  final List<ActualExpenseItemModel> items;
  final bool isFiltered;

  const _DesktopExpenseTable({required this.items, required this.isFiltered});

  @override
  Widget build(BuildContext context) {
    final totalAdvance = items.fold<double>(0, (s, e) => s + e.advanceAmount);
    final totalActual = items.fold<double>(
      0,
      (s, e) => s + e.actualExpenseAmount,
    );
    final totalDiff = items.fold<double>(0, (s, e) => s + e.differenceAmount);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tableWidth = constraints.maxWidth > 860
              ? constraints.maxWidth
              : 860.0;
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: tableWidth,
              child: Table(
                columnWidths: const {
                  0: FlexColumnWidth(2.6),
                  1: FlexColumnWidth(1.5),
                  2: FlexColumnWidth(1.2),
                  3: FlexColumnWidth(1.2),
                  4: FlexColumnWidth(1.2),
                  5: FlexColumnWidth(1.3),
                  6: FlexColumnWidth(1.0),
                  7: FlexColumnWidth(1.0),
                },
                border: const TableBorder(
                  horizontalInside: BorderSide(color: Color(0xFFF0EBE6)),
                ),
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                children: [
                  TableRow(
                    decoration: const BoxDecoration(color: Color(0xFFF7F3EE)),
                    children: [
                      _headerCell(appTr('Hạng mục & Ghi chú')),
                      _headerCell(appTr('Người phụ trách')),
                      _headerCell(appTr('Mã chứng từ')),
                      _headerCell(appTr('Tạm ứng'), alignRight: true),
                      _headerCell(appTr('Thực chi'), alignRight: true),
                      _headerCell(appTr('Chênh lệch'), alignRight: true),
                      _headerCell(appTr('Tất toán')),
                      _headerCell(appTr('Hóa đơn')),
                    ],
                  ),
                  for (final item in items)
                    TableRow(
                      decoration: const BoxDecoration(color: Colors.white),
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 11,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.taskName,
                                style: const TextStyle(
                                  fontFamily: AppTypography.sans,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1F1610),
                                ),
                              ),
                              if (item.expenseNotes != null &&
                                  item.expenseNotes!.trim().isNotEmpty) ...[
                                const SizedBox(height: 3),
                                Text(
                                  item.expenseNotes!.trim(),
                                  style: const TextStyle(
                                    fontFamily: AppTypography.sans,
                                    fontSize: 11,
                                    color: Color(0xFF6B584E),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 11,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.recipientMemberName,
                                style: const TextStyle(
                                  fontFamily: AppTypography.sans,
                                  fontSize: 12,
                                  color: Color(0xFF2B1810),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDCFCE7),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  item.statusDisplayName,
                                  style: const TextStyle(
                                    fontFamily: AppTypography.sans,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF15803D),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 11,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.settlementVoucherId,
                                style: const TextStyle(
                                  fontFamily: AppTypography.monoFamily,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF2B1810),
                                ),
                              ),
                              if (item.advanceVoucherId.isNotEmpty)
                                Text(
                                  item.advanceVoucherId,
                                  style: const TextStyle(
                                    fontFamily: AppTypography.monoFamily,
                                    fontSize: 10,
                                    color: Color(0xFF8A7A70),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        _moneyCell(
                          item.formattedAdvanceAmount,
                          color: const Color(0xFF4A3B32),
                        ),
                        _moneyCell(
                          item.formattedActualExpenseAmount,
                          color: const Color(0xFF8B1E1E),
                          bold: true,
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 11,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                item.formattedDifferenceWithSign,
                                style: TextStyle(
                                  fontFamily: AppTypography.monoFamily,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: item.isAdditionalPayment
                                      ? const Color(0xFFB45309)
                                      : (item.isRefund
                                            ? const Color(0xFF15803D)
                                            : const Color(0xFF5C4A42)),
                                ),
                              ),
                              Text(
                                item.differenceLabel,
                                style: const TextStyle(
                                  fontFamily: AppTypography.sans,
                                  fontSize: 10,
                                  color: Color(0xFF7A6A60),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 11,
                          ),
                          child: Text(
                            item.settledAt != null
                                ? AppFormatters.formatDate(item.settledAt!)
                                : '—',
                            style: const TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 11.5,
                              color: Color(0xFF5C4A42),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          child: item.hasInvoiceAttachment
                              ? TextButton.icon(
                                  onPressed: () => InvoicePreviewDialog.show(
                                    context,
                                    settlementVoucherId:
                                        item.settlementVoucherId,
                                    taskName: item.taskName,
                                    attachmentUrls: item.invoiceAttachmentUrls,
                                  ),
                                  icon: const Icon(
                                    Icons.photo_library_outlined,
                                    size: 14,
                                  ),
                                  label: Text(
                                    'Xem (${item.invoiceAttachmentUrls.length})',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  style: TextButton.styleFrom(
                                    foregroundColor: const Color(0xFF8B1E1E),
                                  ),
                                )
                              : Text(
                                  appTr('Không đính kèm'),
                                  style: TextStyle(
                                    fontFamily: AppTypography.sans,
                                    fontSize: 11,
                                    color: Color(0xFF9A8B82),
                                  ),
                                ),
                        ),
                      ],
                    ),
                  TableRow(
                    decoration: const BoxDecoration(color: Color(0xFFFAF4EC)),
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                        child: Text(
                          isFiltered
                              ? appTr('TỔNG CỘNG (THEO LỌC)')
                              : appTr('TỔNG CỘNG (${items.length} KHOẢN CHI)'),
                          style: const TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox.shrink(),
                      const SizedBox.shrink(),
                      _moneyCell(
                        AppFormatters.formatVnd(totalAdvance.round()),
                        color: AppColors.ink,
                        bold: true,
                      ),
                      _moneyCell(
                        AppFormatters.formatVnd(totalActual.round()),
                        color: AppColors.primary,
                        bold: true,
                      ),
                      _moneyCell(
                        totalDiff == 0
                            ? '0 ₫'
                            : '${totalDiff > 0 ? '+' : '-'}${AppFormatters.formatVnd(totalDiff.abs().round())}',
                        color: AppColors.inkSecondary,
                        bold: true,
                      ),
                      const SizedBox.shrink(),
                      const SizedBox.shrink(),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _headerCell(String label, {bool alignRight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
      child: Text(
        label,
        textAlign: alignRight ? TextAlign.right : TextAlign.left,
        style: const TextStyle(
          fontFamily: AppTypography.sans,
          fontSize: 11.5,
          fontWeight: FontWeight.bold,
          color: Color(0xFF4A3B32),
        ),
      ),
    );
  }

  Widget _moneyCell(String value, {required Color color, bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
      child: Text(
        value,
        textAlign: TextAlign.right,
        style: TextStyle(
          fontFamily: AppTypography.monoFamily,
          fontSize: 12,
          fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _EmptyExpenseState extends StatelessWidget {
  final bool isSearchResult;

  const _EmptyExpenseState({required this.isSearchResult});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF8F5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEBE4DC)),
      ),
      child: Column(
        children: [
          Icon(
            isSearchResult
                ? Icons.search_off_rounded
                : Icons.receipt_long_outlined,
            size: 36,
            color: const Color(0xFF9A8B82),
          ),
          const SizedBox(height: 8),
          Text(
            isSearchResult
                ? appTr('Không tìm thấy khoản chi phù hợp')
                : appTr('Chưa có khoản chi nào đã tất toán'),
            style: const TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF3A2B24),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isSearchResult
                ? appTr(
                    'Thử nhập từ khóa khác về hạng mục, người phụ trách hoặc mã chứng từ.',
                  )
                : appTr(
                    'Các khoản chi sau khi được Thủ quỹ đối soát và tất toán sẽ tự động công khai tại đây.',
                  ),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 12,
              color: Color(0xFF7A6A60),
            ),
          ),
        ],
      ),
    );
  }
}
