import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../data/models/branch_contributions_report_models.dart';

enum _BranchTableViewMode {
  hierarchy('Phân cấp cành nhánh'),
  ranking('Bảng xếp hạng');

  final String label;
  const _BranchTableViewMode(this.label);
}

/// Bảng tổng hợp phân cấp các cành nhánh và bảng xếp hạng đóng góp (US-69).
class BranchHierarchyContributionTable extends StatefulWidget {
  final BranchContributionsReportModel report;
  final bool allowSubtreeDrillDown;
  final ValueChanged<String>? onDrillDownBranch;

  const BranchHierarchyContributionTable({
    super.key,
    required this.report,
    this.allowSubtreeDrillDown = false,
    this.onDrillDownBranch,
  });

  @override
  State<BranchHierarchyContributionTable> createState() =>
      _BranchHierarchyContributionTableState();
}

class _BranchHierarchyContributionTableState
    extends State<BranchHierarchyContributionTable> {
  _BranchTableViewMode _viewMode = _BranchTableViewMode.hierarchy;
  final Set<String> _collapsedBranchIds = {};

  List<BranchContributionRowModel> _visibleHierarchyRows(
    List<BranchContributionRowModel> ordered,
  ) {
    if (_collapsedBranchIds.isEmpty) return ordered;
    final byId = {for (final b in ordered) b.branchId: b};
    return ordered.where((row) {
      var cursor = row.parentBranchId;
      final guard = <String>{};
      while (cursor != null && guard.add(cursor)) {
        if (_collapsedBranchIds.contains(cursor)) {
          return false;
        }
        cursor = byId[cursor]?.parentBranchId;
      }
      return true;
    }).toList();
  }

  static Color _depthAccentColor(int depth) {
    return switch (depth) {
      0 => const Color(0xFF7A1518),
      1 => const Color(0xFFD4A017),
      2 => const Color(0xFF2E8B43),
      _ => const Color(0xFF0F766E),
    };
  }

  @override
  Widget build(BuildContext context) {
    final report = widget.report;
    final isHierarchy = _viewMode == _BranchTableViewMode.hierarchy;
    final orderedRows = isHierarchy
        ? _visibleHierarchyRows(report.buildHierarchyOrder())
        : report.branches;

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
              runSpacing: 8,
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
                        Icons.account_tree_rounded,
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
                            'Bảng Tổng Hợp Phân Cấp Các Cành Nhánh',
                            style: TextStyle(
                              fontFamily: 'Merriweather',
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF5D0E12),
                            ),
                          ),
                          Text(
                            'Đối chiếu số liệu trực tiếp, cộng dồn nhánh con và tỷ trọng từng chi',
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
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final mode in _BranchTableViewMode.values)
                      ChoiceChip(
                        label: Text(
                          mode.label,
                          style: TextStyle(
                            fontFamily: 'Be Vietnam Pro',
                            fontSize: 11.5,
                            fontWeight: _viewMode == mode
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: _viewMode == mode
                                ? Colors.white
                                : const Color(0xFF4A3B32),
                          ),
                        ),
                        selected: _viewMode == mode,
                        selectedColor: const Color(0xFF7A1518),
                        backgroundColor: Colors.white,
                        onSelected: (_) => setState(() => _viewMode = mode),
                      ),
                  ],
                ),
              ],
            ),
          ),

          if (report.branches.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 36, horizontal: 20),
              child: Column(
                children: [
                  Icon(
                    Icons.account_tree_outlined,
                    size: 40,
                    color: Color(0xFF9A8B82),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Chưa có dữ liệu nhánh gia đình trong phạm vi này',
                    style: TextStyle(
                      fontFamily: 'Be Vietnam Pro',
                      fontSize: 13.5,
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
                  if (constraints.maxWidth >= 920) {
                    return _buildDesktopTable(orderedRows, isHierarchy);
                  }
                  return Column(
                    children: [
                      for (var i = 0; i < orderedRows.length; i++) ...[
                        if (i > 0) const SizedBox(height: 10),
                        _buildMobileCard(orderedRows[i], isHierarchy),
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

  Widget _buildDesktopTable(
    List<BranchContributionRowModel> rows,
    bool isHierarchy,
  ) {
    final summary = widget.report.summary;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE6D7BC)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Table(
        columnWidths: const {
          0: FixedColumnWidth(64),
          1: FlexColumnWidth(2.6),
          2: FlexColumnWidth(1.0),
          3: FlexColumnWidth(1.4),
          4: FlexColumnWidth(1.4),
          5: FlexColumnWidth(1.6),
          6: FlexColumnWidth(1.2),
        },
        border: const TableBorder(
          horizontalInside: BorderSide(color: Color(0xFFF2EAE0)),
        ),
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          TableRow(
            decoration: const BoxDecoration(color: Color(0xFFF6EFE3)),
            children: [
              _headerCell('Hạng', alignCenter: true),
              _headerCell('Chi / Nhánh & Đời'),
              _headerCell('Thành Viên', alignCenter: true),
              _headerCell('Trực Tiếp', alignRight: true),
              _headerCell('Nhánh Con', alignRight: true),
              _headerCell('Tổng Đệ Quy', alignRight: true),
              _headerCell('Tỷ Trọng', alignRight: true),
            ],
          ),
          for (final row in rows) _buildDesktopRow(row, isHierarchy),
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
                  'TỔNG PHẠM VI (${summary.branchCount} NHÁNH)',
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
                  'TM: ${AppFormatters.formatVnd(summary.clanCashAmount.round())}',
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontFamily: 'JetBrains Mono',
                    fontSize: 11.5,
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
                  'HV: ${AppFormatters.formatVnd(summary.clanInKindAmount.round())}',
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontFamily: 'JetBrains Mono',
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFB36E1B),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 12,
                ),
                child: Text(
                  AppFormatters.formatVnd(summary.clanTotalAmount.round()),
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontFamily: 'JetBrains Mono',
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF7A1518),
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                child: Text(
                  '100.00%',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontFamily: 'JetBrains Mono',
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF5D0E12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  TableRow _buildDesktopRow(BranchContributionRowModel row, bool isHierarchy) {
    final indent = isHierarchy ? row.depth * 18.0 : 0.0;
    final isCollapsed = _collapsedBranchIds.contains(row.branchId);
    final accent = _depthAccentColor(row.depth);

    return TableRow(
      decoration: BoxDecoration(
        color: row.depth == 0 ? const Color(0xFFFFFDF9) : Colors.white,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
          child: Center(child: _RankBadge(rank: row.rank)),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(10 + indent, 10, 10, 10),
          child: Row(
            children: [
              if (isHierarchy && row.depth > 0) ...[
                Container(
                  width: 3,
                  height: 28,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
              if (isHierarchy && row.hasChildren)
                InkWell(
                  onTap: () {
                    setState(() {
                      if (isCollapsed) {
                        _collapsedBranchIds.remove(row.branchId);
                      } else {
                        _collapsedBranchIds.add(row.branchId);
                      }
                    });
                  },
                  borderRadius: BorderRadius.circular(6),
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Icon(
                      isCollapsed
                          ? Icons.chevron_right_rounded
                          : Icons.expand_more_rounded,
                      size: 18,
                      color: const Color(0xFF7A1518),
                    ),
                  ),
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.branchName,
                      style: TextStyle(
                        fontFamily: 'Be Vietnam Pro',
                        fontSize: row.depth == 0 ? 13 : 12.5,
                        fontWeight: row.depth == 0
                            ? FontWeight.bold
                            : FontWeight.w600,
                        color: const Color(0xFF1F1610),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Wrap(
                      spacing: 8,
                      runSpacing: 2,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (row.generationLevel != null)
                          Text(
                            'Đời ${row.generationLevel}',
                            style: const TextStyle(
                              fontFamily: 'Be Vietnam Pro',
                              fontSize: 10.5,
                              color: Color(0xFF7A6A60),
                            ),
                          ),
                        if (row.hasChildren)
                          Text(
                            '• ${row.childBranchCount} nhánh con',
                            style: const TextStyle(
                              fontFamily: 'Be Vietnam Pro',
                              fontSize: 10.5,
                              color: Color(0xFF8A520B),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              if (widget.allowSubtreeDrillDown &&
                  widget.onDrillDownBranch != null &&
                  row.hasChildren)
                IconButton(
                  tooltip: 'Xem riêng cây nhánh này',
                  icon: const Icon(
                    Icons.subdirectory_arrow_right_rounded,
                    size: 17,
                    color: Color(0xFF7A1518),
                  ),
                  onPressed: () => widget.onDrillDownBranch!(row.branchId),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
          child: Text(
            '${row.directContributingMemberCount}/${row.directMemberCount}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'JetBrains Mono',
              fontSize: 11.5,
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
                row.formattedDirectTotal,
                style: const TextStyle(
                  fontFamily: 'JetBrains Mono',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2B1810),
                ),
              ),
              Text(
                '${row.directContributionCount} phiếu',
                style: const TextStyle(
                  fontFamily: 'Be Vietnam Pro',
                  fontSize: 10,
                  color: Color(0xFF8A7A70),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: Text(
            row.descendantsTotalAmount > 0
                ? row.formattedDescendantsTotal
                : '—',
            textAlign: TextAlign.right,
            style: TextStyle(
              fontFamily: 'JetBrains Mono',
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: row.descendantsTotalAmount > 0
                  ? const Color(0xFF9C5E12)
                  : const Color(0xFF9A8B82),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                row.formattedRecursiveTotal,
                style: const TextStyle(
                  fontFamily: 'JetBrains Mono',
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF7A1518),
                ),
              ),
              Text(
                'TM ${AppFormatters.formatVnd(row.recursiveCashAmount.round())} • HV ${AppFormatters.formatVnd(row.recursiveInKindAmount.round())}',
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                row.formattedSharePercent,
                style: const TextStyle(
                  fontFamily: 'JetBrains Mono',
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF2B1810),
                ),
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: (row.sharePercent / 100).clamp(0.0, 1.0),
                  minHeight: 5,
                  backgroundColor: const Color(0xFFEDE4D4),
                  valueColor: AlwaysStoppedAnimation<Color>(accent),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobileCard(BranchContributionRowModel row, bool isHierarchy) {
    final indent = isHierarchy ? math.min(row.depth * 14.0, 28.0) : 0.0;
    final accent = _depthAccentColor(row.depth);
    final isCollapsed = _collapsedBranchIds.contains(row.branchId);

    return Container(
      margin: EdgeInsets.only(left: indent),
      decoration: BoxDecoration(
        color: row.depth == 0 ? const Color(0xFFFFFDF9) : Colors.white,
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
                color: accent,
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
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _RankBadge(rank: row.rank),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                row.branchName,
                                style: const TextStyle(
                                  fontFamily: 'Be Vietnam Pro',
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1F1610),
                                ),
                              ),
                              Text(
                                '${row.generationLevel != null ? 'Đời ${row.generationLevel} • ' : ''}'
                                '${row.directContributingMemberCount}/${row.directMemberCount} thành viên • '
                                '${row.formattedSharePercent}',
                                style: const TextStyle(
                                  fontFamily: 'Be Vietnam Pro',
                                  fontSize: 11,
                                  color: Color(0xFF6B584E),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        if (isHierarchy && row.hasChildren)
                          IconButton(
                            tooltip: isCollapsed ? 'Mở nhánh con' : 'Thu gọn',
                            onPressed: () {
                              setState(() {
                                if (isCollapsed) {
                                  _collapsedBranchIds.remove(row.branchId);
                                } else {
                                  _collapsedBranchIds.add(row.branchId);
                                }
                              });
                            },
                            icon: Icon(
                              isCollapsed
                                  ? Icons.chevron_right_rounded
                                  : Icons.expand_more_rounded,
                              size: 20,
                              color: const Color(0xFF7A1518),
                            ),
                            visualDensity: VisualDensity.compact,
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          const Text(
                            'Tổng cộng dồn nhánh:',
                            style: TextStyle(
                              fontFamily: 'Be Vietnam Pro',
                              fontSize: 11.5,
                              color: Color(0xFF5C4A42),
                            ),
                          ),
                          Text(
                            row.formattedRecursiveTotal,
                            style: const TextStyle(
                              fontFamily: 'JetBrains Mono',
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF7A1518),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAF6EE),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          Text(
                            'Trực tiếp: ${row.formattedDirectTotal}',
                            style: const TextStyle(
                              fontFamily: 'Be Vietnam Pro',
                              fontSize: 11.5,
                              color: Color(0xFF2B1810),
                            ),
                          ),
                          Text(
                            'Nhánh con: ${row.formattedDescendantsTotal}',
                            style: const TextStyle(
                              fontFamily: 'Be Vietnam Pro',
                              fontSize: 11.5,
                              color: Color(0xFF9C5E12),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (widget.allowSubtreeDrillDown &&
                        widget.onDrillDownBranch != null &&
                        row.hasChildren) ...[
                      const SizedBox(height: 6),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          onPressed: () =>
                              widget.onDrillDownBranch!(row.branchId),
                          icon: const Icon(
                            Icons.subdirectory_arrow_right_rounded,
                            size: 15,
                          ),
                          label: const Text(
                            'Xem cây nhánh này',
                            style: TextStyle(fontSize: 11.5),
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFF7A1518),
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

class _RankBadge extends StatelessWidget {
  final int rank;

  const _RankBadge({required this.rank});

  @override
  Widget build(BuildContext context) {
    final (bg, text, border) = switch (rank) {
      1 => (
        const Color(0xFFFEF0D1),
        const Color(0xFF9C5E12),
        const Color(0xFFD4A017),
      ),
      2 => (
        const Color(0xFFF1F5F9),
        const Color(0xFF475569),
        const Color(0xFFCBD5E1),
      ),
      3 => (
        const Color(0xFFFFF1E6),
        const Color(0xFF9A3412),
        const Color(0xFFFDBA74),
      ),
      _ => (
        const Color(0xFFFAF6F0),
        const Color(0xFF5C4A42),
        const Color(0xFFE5DDD5),
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: border),
      ),
      child: Text(
        '#$rank',
        style: TextStyle(
          fontFamily: 'JetBrains Mono',
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: text,
        ),
      ),
    );
  }
}
