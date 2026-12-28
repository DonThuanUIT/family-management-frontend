import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/utils/formatters.dart';

import '../../../../core/l10n/app_translator.dart';

/// Định dạng tệp xuất cho Báo cáo Đóng góp theo Nhánh Gia đình (US-69).
enum BranchReportExportFormat {
  xlsx('xlsx', 'xlsx', 'Excel (.xlsx)', MimeType.microsoftExcel),
  pdf('pdf', 'pdf', 'PDF (.pdf)', MimeType.pdf),
  csv('csv', 'csv', 'CSV (.csv)', MimeType.csv);

  final String queryValue;
  final String fileExtension;
  final String label;
  final MimeType mimeType;

  const BranchReportExportFormat(
    this.queryValue,
    this.fileExtension,
    this.label,
    this.mimeType,
  );
}

/// Chế độ phân rã dữ liệu trên biểu đồ cột so sánh giữa các chi.
enum BranchChartMetricMode {
  directVsDescendants('Trực tiếp & Nhánh con'),
  cashVsInKind('Tiền mặt & Hiện vật');

  final String _label;
  String get label => appTr(_label);
  const BranchChartMetricMode(this._label);
}

/// Chế độ phạm vi hiển thị cột trên biểu đồ để tránh cộng trùng cha - con.
enum BranchChartScopeMode {
  topLevelOnly('Các chi gốc phạm vi'),
  allBranches('Tất cả cành nhánh');

  final String _label;
  String get label => appTr(_label);
  const BranchChartScopeMode(this._label);
}

double _parseDouble(Object? raw) {
  if (raw == null) return 0.0;
  if (raw is num) return raw.toDouble();
  return double.tryParse(raw.toString()) ?? 0.0;
}

int _parseInt(Object? raw, {int fallback = 0}) {
  if (raw == null) return fallback;
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  return int.tryParse(raw.toString()) ?? fallback;
}

int? _parseNullableInt(Object? raw) {
  if (raw == null) return null;
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  return int.tryParse(raw.toString());
}

DateTime? _parseDateTime(Object? raw) {
  if (raw == null) return null;
  final str = raw.toString().trim();
  if (str.isEmpty) return null;
  return DateTime.tryParse(str)?.toLocal();
}

/// Bộ lọc áp dụng trên Báo cáo Đóng góp theo Nhánh (US-69).
@immutable
class BranchContributionsFiltersModel {
  final String? eventId;
  final String? eventName;
  final int? year;
  final String? branchId;
  final bool scopedToOwner;

  const BranchContributionsFiltersModel({
    this.eventId,
    this.eventName,
    this.year,
    this.branchId,
    this.scopedToOwner = false,
  });

  factory BranchContributionsFiltersModel.fromJson(Map<String, dynamic> json) {
    final rawEventId = json['eventId']?.toString().trim();
    final rawEventName = json['eventName']?.toString().trim();
    final rawBranchId = json['branchId']?.toString().trim();
    return BranchContributionsFiltersModel(
      eventId: (rawEventId == null || rawEventId.isEmpty) ? null : rawEventId,
      eventName: (rawEventName == null || rawEventName.isEmpty)
          ? null
          : rawEventName,
      year: _parseNullableInt(json['year']),
      branchId: (rawBranchId == null || rawBranchId.isEmpty)
          ? null
          : rawBranchId,
      scopedToOwner: json['scopedToOwner'] == true,
    );
  }

  bool get hasActiveFilters =>
      (eventId != null && eventId!.isNotEmpty) ||
      year != null ||
      (branchId != null && branchId!.isNotEmpty);

  Map<String, dynamic> toQueryParameters({String? format}) {
    final trimmedEvent = eventId?.trim();
    final trimmedBranch = branchId?.trim();
    return {
      if (trimmedEvent != null && trimmedEvent.isNotEmpty)
        'eventId': trimmedEvent,
      'year': ?year,
      if (trimmedBranch != null && trimmedBranch.isNotEmpty)
        'branchId': trimmedBranch,
      if (format != null && format.isNotEmpty) 'format': format,
    };
  }

  BranchContributionsFiltersModel copyWith({
    String? eventId,
    bool clearEventId = false,
    String? eventName,
    bool clearEventName = false,
    int? year,
    bool clearYear = false,
    String? branchId,
    bool clearBranchId = false,
    bool? scopedToOwner,
  }) {
    return BranchContributionsFiltersModel(
      eventId: clearEventId ? null : (eventId ?? this.eventId),
      eventName: clearEventName ? null : (eventName ?? this.eventName),
      year: clearYear ? null : (year ?? this.year),
      branchId: clearBranchId ? null : (branchId ?? this.branchId),
      scopedToOwner: scopedToOwner ?? this.scopedToOwner,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BranchContributionsFiltersModel &&
        other.eventId == eventId &&
        other.year == year &&
        other.branchId == branchId;
  }

  @override
  int get hashCode => Object.hash(eventId, year, branchId);
}

/// Tổng hợp số liệu toàn phạm vi báo cáo theo nhánh (US-69).
@immutable
class BranchContributionsSummaryModel {
  final int branchCount;
  final int contributingBranchCount;
  final double clanCashAmount;
  final double clanInKindAmount;
  final double clanTotalAmount;
  final double averagePerBranch;
  final String? topBranchId;
  final String? topBranchName;
  final double topBranchAmount;

  const BranchContributionsSummaryModel({
    required this.branchCount,
    required this.contributingBranchCount,
    required this.clanCashAmount,
    required this.clanInKindAmount,
    required this.clanTotalAmount,
    required this.averagePerBranch,
    this.topBranchId,
    this.topBranchName,
    required this.topBranchAmount,
  });

  factory BranchContributionsSummaryModel.fromJson(Map<String, dynamic> json) {
    final topId = json['topBranchId']?.toString().trim();
    final topName = json['topBranchName']?.toString().trim();
    return BranchContributionsSummaryModel(
      branchCount: _parseInt(json['branchCount']),
      contributingBranchCount: _parseInt(json['contributingBranchCount']),
      clanCashAmount: _parseDouble(json['clanCashAmount']),
      clanInKindAmount: _parseDouble(json['clanInKindAmount']),
      clanTotalAmount: _parseDouble(json['clanTotalAmount']),
      averagePerBranch: _parseDouble(json['averagePerBranch']),
      topBranchId: (topId == null || topId.isEmpty) ? null : topId,
      topBranchName: (topName == null || topName.isEmpty) ? null : topName,
      topBranchAmount: _parseDouble(json['topBranchAmount']),
    );
  }

  double get participationRate {
    if (branchCount <= 0) return 0.0;
    return (contributingBranchCount / branchCount).clamp(0.0, 1.0);
  }
}

/// Dữ liệu từng chi/nhánh trong Báo cáo Đóng góp theo Nhánh (US-69).
@immutable
class BranchContributionRowModel {
  final String branchId;
  final String branchName;
  final String? parentBranchId;
  final int? generationLevel;
  final int depth;
  final bool leaf;
  final int childBranchCount;
  final int directMemberCount;
  final int directContributingMemberCount;
  final int directContributionCount;
  final double directCashAmount;
  final double directInKindAmount;
  final double directTotalAmount;
  final double descendantsCashAmount;
  final double descendantsInKindAmount;
  final double descendantsTotalAmount;
  final double recursiveCashAmount;
  final double recursiveInKindAmount;
  final double recursiveTotalAmount;
  final double sharePercent;
  final int rank;

  const BranchContributionRowModel({
    required this.branchId,
    required this.branchName,
    this.parentBranchId,
    this.generationLevel,
    required this.depth,
    required this.leaf,
    required this.childBranchCount,
    required this.directMemberCount,
    required this.directContributingMemberCount,
    required this.directContributionCount,
    required this.directCashAmount,
    required this.directInKindAmount,
    required this.directTotalAmount,
    required this.descendantsCashAmount,
    required this.descendantsInKindAmount,
    required this.descendantsTotalAmount,
    required this.recursiveCashAmount,
    required this.recursiveInKindAmount,
    required this.recursiveTotalAmount,
    required this.sharePercent,
    required this.rank,
  });

  factory BranchContributionRowModel.fromJson(Map<String, dynamic> json) {
    final parentId = json['parentBranchId']?.toString().trim();
    return BranchContributionRowModel(
      branchId: json['branchId']?.toString() ?? '',
      branchName: json['branchName']?.toString() ?? appTr('Chi nhánh gia tộc'),
      parentBranchId: (parentId == null || parentId.isEmpty) ? null : parentId,
      generationLevel: _parseNullableInt(json['generationLevel']),
      depth: _parseInt(json['depth']),
      leaf: json['leaf'] == true,
      childBranchCount: _parseInt(json['childBranchCount']),
      directMemberCount: _parseInt(json['directMemberCount']),
      directContributingMemberCount: _parseInt(
        json['directContributingMemberCount'],
      ),
      directContributionCount: _parseInt(json['directContributionCount']),
      directCashAmount: _parseDouble(json['directCashAmount']),
      directInKindAmount: _parseDouble(json['directInKindAmount']),
      directTotalAmount: _parseDouble(json['directTotalAmount']),
      descendantsCashAmount: _parseDouble(json['descendantsCashAmount']),
      descendantsInKindAmount: _parseDouble(json['descendantsInKindAmount']),
      descendantsTotalAmount: _parseDouble(json['descendantsTotalAmount']),
      recursiveCashAmount: _parseDouble(json['recursiveCashAmount']),
      recursiveInKindAmount: _parseDouble(json['recursiveInKindAmount']),
      recursiveTotalAmount: _parseDouble(json['recursiveTotalAmount']),
      sharePercent: _parseDouble(json['sharePercent']),
      rank: _parseInt(json['rank'], fallback: 1),
    );
  }

  bool get hasChildren => !leaf || childBranchCount > 0;

  String get formattedRecursiveTotal =>
      AppFormatters.formatVnd(recursiveTotalAmount.round());

  String get formattedDirectTotal =>
      AppFormatters.formatVnd(directTotalAmount.round());

  String get formattedDescendantsTotal =>
      AppFormatters.formatVnd(descendantsTotalAmount.round());

  String get formattedSharePercent => '${sharePercent.toStringAsFixed(2)}%';
}

/// Kết quả hoàn chỉnh từ `GET /api/v1/reports/branch-contributions` (US-69).
@immutable
class BranchContributionsReportModel {
  final DateTime? generatedAt;
  final BranchContributionsFiltersModel filters;
  final BranchContributionsSummaryModel summary;
  final List<BranchContributionRowModel> branches;

  const BranchContributionsReportModel({
    this.generatedAt,
    required this.filters,
    required this.summary,
    required this.branches,
  });

  factory BranchContributionsReportModel.fromJson(Map<String, dynamic> json) {
    final filtersMap = json['filters'] is Map<String, dynamic>
        ? json['filters'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final summaryMap = json['summary'] is Map<String, dynamic>
        ? json['summary'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final rawBranches = json['branches'];

    return BranchContributionsReportModel(
      generatedAt: _parseDateTime(json['generatedAt']),
      filters: BranchContributionsFiltersModel.fromJson(filtersMap),
      summary: BranchContributionsSummaryModel.fromJson(summaryMap),
      branches: rawBranches is List
          ? rawBranches
                .whereType<Map<String, dynamic>>()
                .map(BranchContributionRowModel.fromJson)
                .toList()
          : const <BranchContributionRowModel>[],
    );
  }

  /// Trả về các nhánh cấp cao nhất trong phạm vi đang xem (`depth == 0` hoặc
  /// không có nhánh cha trong kết quả), sắp xếp giảm dần theo tổng đệ quy.
  List<BranchContributionRowModel> get topLevelBranches {
    if (branches.isEmpty) return const [];
    final ids = {for (final b in branches) b.branchId};
    final roots = branches
        .where(
          (b) =>
              b.depth == 0 ||
              b.parentBranchId == null ||
              !ids.contains(b.parentBranchId),
        )
        .toList();
    roots.sort((a, b) => _compareRows(a, b));
    return roots;
  }

  /// Có từ 2 tầng cành nhánh trở lên hay không.
  bool get hasMultiLevelHierarchy => branches.any((b) => b.depth > 0);

  /// Sắp xếp lại danh sách nhánh theo thứ tự cây phân cấp cha -> con -> cháu (DFS),
  /// đồng thời sắp anh em cùng cấp theo tổng đệ quy giảm dần.
  List<BranchContributionRowModel> buildHierarchyOrder() {
    if (branches.isEmpty) return const [];
    final byId = {for (final b in branches) b.branchId: b};
    final childrenByParent = <String, List<BranchContributionRowModel>>{};
    final roots = <BranchContributionRowModel>[];

    for (final row in branches) {
      final parentId = row.parentBranchId;
      if (parentId != null && byId.containsKey(parentId)) {
        childrenByParent.putIfAbsent(parentId, () => []).add(row);
      } else {
        roots.add(row);
      }
    }

    roots.sort(_compareRows);
    for (final children in childrenByParent.values) {
      children.sort(_compareRows);
    }

    final result = <BranchContributionRowModel>[];
    final visited = <String>{};

    void visit(BranchContributionRowModel node) {
      if (!visited.add(node.branchId)) return;
      result.add(node);
      final children = childrenByParent[node.branchId];
      if (children != null) {
        for (final child in children) {
          visit(child);
        }
      }
    }

    for (final root in roots) {
      visit(root);
    }
    for (final row in branches) {
      visit(row);
    }
    return result;
  }

  static int _compareRows(
    BranchContributionRowModel a,
    BranchContributionRowModel b,
  ) {
    final byAmount = b.recursiveTotalAmount.compareTo(a.recursiveTotalAmount);
    if (byAmount != 0) return byAmount;
    final byRank = a.rank.compareTo(b.rank);
    if (byRank != 0) return byRank;
    return a.branchName.compareTo(b.branchName);
  }
}
