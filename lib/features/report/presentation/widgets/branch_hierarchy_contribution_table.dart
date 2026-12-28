import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/models/branch_contributions_report_models.dart';

import '../../../../core/l10n/app_translator.dart';

enum _BranchTableViewMode {
  hierarchy('Phân cấp cành nhánh'),
  ranking('Bảng xếp hạng');

  final String _label;
  String get label => appTr(_label);
  const _BranchTableViewMode(this._label);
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
      0 => AppColors.primary,
      1 => AppColors.gold,
      2 => AppColors.emerald,
      _ => AppColors.tealLedger,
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
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.account_tree_rounded,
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
                            appTr('Bảng Tổng Hợp Phân Cấp Các Cành Nhánh'),
                            style: TextStyle(
                              fontFamily: AppTypography.serif,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryDeep,
                            ),
                          ),
                          Text(
                            appTr(
                              'Đối chiếu số liệu trực tiếp, cộng dồn nhánh con và tỷ trọng từng chi',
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
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final mode in _BranchTableViewMode.values)
                      ChoiceChip(
                        label: Text(
                          mode.label,
                          style: TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 11.5,
                            fontWeight: _viewMode == mode
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: _viewMode == mode
                                ? Colors.white
                                : AppColors.inkSecondary,
                          ),
                        ),
                        selected: _viewMode == mode,
                        selectedColor: AppColors.primary,
                        backgroundColor: Colors.white,
                        onSelected: (_) => setState(() => _viewMode = mode),
                      ),
                  ],
                ),
              ],
            ),
          ),

          if (report.branches.isEmpty)
            Padding(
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
                    appTr('Chưa có dữ liệu nhánh gia đình trong phạm vi này'),
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 13.5,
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
              _headerCell(appTr('Hạng'), alignCenter: true),
              _headerCell(appTr('Chi / Nhánh & Đời')),
              _headerCell(appTr('Thành Viên'), alignCenter: true),
              _headerCell(appTr('Trực Tiếp'), alignRight: true),
              _headerCell(appTr('Nhánh Con'), alignRight: true),
              _headerCell(appTr('Tổng Cả Nhánh'), alignRight: true),
              _headerCell(appTr('Tỷ Trọng'), alignRight: true),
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
                  appTr('TỔNG PHẠM VI (${summary.branchCount} NHÁNH)'),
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
                  'TM: ${AppFormatters.formatVnd(summary.clanCashAmount.round())}',
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontFamily: AppTypography.monoFamily,
                    fontSize: 11.5,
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
                  'HV: ${AppFormatters.formatVnd(summary.clanInKindAmount.round())}',
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontFamily: AppTypography.monoFamily,
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.amber,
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
                    fontFamily: AppTypography.monoFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                child: Text(
                  '100.00%',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontFamily: AppTypography.monoFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryDeep,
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
                      color: AppColors.primary,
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
                        fontFamily: AppTypography.sans,
                        fontSize: row.depth == 0 ? 13 : 12.5,
                        fontWeight: row.depth == 0
                            ? FontWeight.bold
                            : FontWeight.w600,
                        color: AppColors.ink,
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
                            appTr('Đời ${row.generationLevel}'),
                            style: const TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 10.5,
                              color: AppColors.inkMuted,
                            ),
                          ),
                        if (row.hasChildren)
                          Text(
                            appTr('• ${row.childBranchCount} nhánh con'),
                            style: const TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 10.5,
                              color: AppColors.goldText,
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
                  tooltip: appTr('Xem riêng cây nhánh này'),
                  icon: const Icon(
                    Icons.subdirectory_arrow_right_rounded,
                    size: 17,
                    color: AppColors.primary,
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
              fontFamily: AppTypography.monoFamily,
              fontSize: 11.5,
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
                row.formattedDirectTotal,
                style: const TextStyle(
                  fontFamily: AppTypography.monoFamily,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              Text(
                appTr('${row.directContributionCount} phiếu'),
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
            row.descendantsTotalAmount > 0
                ? row.formattedDescendantsTotal
                : '—',
            textAlign: TextAlign.right,
            style: TextStyle(
              fontFamily: AppTypography.monoFamily,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: row.descendantsTotalAmount > 0
                  ? AppColors.amber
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
                  fontFamily: AppTypography.monoFamily,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.primary,
                ),
              ),
              Text(
                'TM ${AppFormatters.formatVnd(row.recursiveCashAmount.round())} • HV ${AppFormatters.formatVnd(row.recursiveInKindAmount.round())}',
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                row.formattedSharePercent,
                style: const TextStyle(
                  fontFamily: AppTypography.monoFamily,
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: AppColors.ink,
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
                                  fontFamily: AppTypography.sans,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.ink,
                                ),
                              ),
                              Text(
                                appTr(
                                      '${row.generationLevel != null ? 'Đời ${row.generationLevel} • ' : ''}',
                                    ) +
                                    appTr(
                                      '${row.directContributingMemberCount}/${row.directMemberCount} thành viên • ',
                                    ) +
                                    '${row.formattedSharePercent}',
                                style: const TextStyle(
                                  fontFamily: AppTypography.sans,
                                  fontSize: 11,
                                  color: AppColors.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        if (isHierarchy && row.hasChildren)
                          IconButton(
                            tooltip: isCollapsed
                                ? appTr('Mở nhánh con')
                                : appTr('Thu gọn'),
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
                              color: AppColors.primary,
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
                          Text(
                            appTr('Tổng cộng dồn nhánh:'),
                            style: TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 11.5,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                          Text(
                            row.formattedRecursiveTotal,
                            style: const TextStyle(
                              fontFamily: AppTypography.monoFamily,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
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
                            appTr('Trực tiếp: ${row.formattedDirectTotal}'),
                            style: const TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 11.5,
                              color: AppColors.ink,
                            ),
                          ),
                          Text(
                            appTr(
                              'Nhánh con: ${row.formattedDescendantsTotal}',
                            ),
                            style: const TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 11.5,
                              color: AppColors.amber,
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
                          label: Text(
                            appTr('Xem cây nhánh này'),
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

class _RankBadge extends StatelessWidget {
  final int rank;

  const _RankBadge({required this.rank});

  @override
  Widget build(BuildContext context) {
    final (bg, text, border) = switch (rank) {
      1 => (const Color(0xFFFEF0D1), AppColors.amber, AppColors.gold),
      2 => (
        AppColors.surfaceSubtle,
        AppColors.inkSecondary,
        AppColors.borderStrong,
      ),
      3 => (AppColors.amberSoft, AppColors.amber, AppColors.gold),
      _ => (const Color(0xFFFAF6F0), AppColors.inkSecondary, AppColors.border),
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
          fontFamily: AppTypography.monoFamily,
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: text,
        ),
      ),
    );
  }
}
