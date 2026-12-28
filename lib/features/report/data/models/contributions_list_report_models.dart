import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

import '../../../../core/utils/formatters.dart';

import '../../../../core/l10n/app_translator.dart';

/// Bộ lọc loại đóng góp trên Báo cáo Danh sách Đóng góp (US-68).
enum ContributionReportTypeFilter {
  all(null, 'Tất cả'),
  cash('Cash', 'Tiền mặt'),
  inKind('InKind', 'Hiện vật');

  final String? queryValue;
  final String _label;
  String get label => appTr(_label);

  const ContributionReportTypeFilter(this.queryValue, this._label);

  static ContributionReportTypeFilter fromQuery(String? raw) {
    final lower = (raw ?? '').trim().toLowerCase();
    if (lower == 'cash') return ContributionReportTypeFilter.cash;
    if (lower == 'inkind') return ContributionReportTypeFilter.inKind;
    return ContributionReportTypeFilter.all;
  }
}

/// Định dạng tệp xuất cho Báo cáo Danh sách Đóng góp (US-68).
enum ContributionsExportFormat {
  xlsx('xlsx', 'xlsx', 'Excel (.xlsx)', MimeType.microsoftExcel),
  pdf('pdf', 'pdf', 'PDF (.pdf)', MimeType.pdf),
  csv('csv', 'csv', 'CSV (.csv)', MimeType.csv);

  final String queryValue;
  final String fileExtension;
  final String label;
  final MimeType mimeType;

  const ContributionsExportFormat(
    this.queryValue,
    this.fileExtension,
    this.label,
    this.mimeType,
  );
}

double _parseDouble(Object? raw) {
  if (raw == null) return 0.0;
  if (raw is num) return raw.toDouble();
  return double.tryParse(raw.toString()) ?? 0.0;
}

double? _parseNullableDouble(Object? raw) {
  if (raw == null) return null;
  if (raw is num) return raw.toDouble();
  return double.tryParse(raw.toString());
}

int _parseInt(Object? raw) {
  if (raw == null) return 0;
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  return int.tryParse(raw.toString()) ?? 0;
}

DateTime? _parseDateTime(Object? raw) {
  if (raw == null) return null;
  final str = raw.toString().trim();
  if (str.isEmpty) return null;
  return DateTime.tryParse(str)?.toLocal();
}

/// Bộ lọc được áp dụng và phản hồi lại từ API `contributions-list`.
@immutable
class ContributionsReportFiltersModel {
  static final DateFormat _apiDateFmt = DateFormat('yyyy-MM-dd');

  final String? eventId;
  final DateTime? from;
  final DateTime? to;
  final String? type;
  final String? branchId;

  const ContributionsReportFiltersModel({
    this.eventId,
    this.from,
    this.to,
    this.type,
    this.branchId,
  });

  factory ContributionsReportFiltersModel.fromJson(Map<String, dynamic> json) {
    final eventId = json['eventId']?.toString().trim();
    final type = json['type']?.toString().trim();
    final branchId = json['branchId']?.toString().trim();
    return ContributionsReportFiltersModel(
      eventId: (eventId == null || eventId.isEmpty) ? null : eventId,
      from: _parseDateTime(json['from']),
      to: _parseDateTime(json['to']),
      type: (type == null || type.isEmpty) ? null : type,
      branchId: (branchId == null || branchId.isEmpty) ? null : branchId,
    );
  }

  String? get fromQuery => from != null ? _apiDateFmt.format(from!) : null;
  String? get toQuery => to != null ? _apiDateFmt.format(to!) : null;

  ContributionReportTypeFilter get typeFilter =>
      ContributionReportTypeFilter.fromQuery(type);

  bool get hasActiveFilters =>
      (eventId != null && eventId!.isNotEmpty) ||
      from != null ||
      to != null ||
      (type != null && type!.isNotEmpty) ||
      (branchId != null && branchId!.isNotEmpty);

  Map<String, dynamic> toQueryParameters({
    int? page,
    int? size,
    String? format,
  }) {
    return {
      if (eventId != null && eventId!.trim().isNotEmpty)
        'eventId': eventId!.trim(),
      if (fromQuery != null) 'from': fromQuery,
      if (toQuery != null) 'to': toQuery,
      if (type != null && type!.trim().isNotEmpty) 'type': type!.trim(),
      if (branchId != null && branchId!.trim().isNotEmpty)
        'branchId': branchId!.trim(),
      if (page != null) 'page': page,
      if (size != null) 'size': size,
      if (format != null && format.isNotEmpty) 'format': format,
    };
  }

  ContributionsReportFiltersModel copyWith({
    String? eventId,
    bool clearEventId = false,
    DateTime? from,
    bool clearFrom = false,
    DateTime? to,
    bool clearTo = false,
    String? type,
    bool clearType = false,
    String? branchId,
    bool clearBranchId = false,
  }) {
    return ContributionsReportFiltersModel(
      eventId: clearEventId ? null : (eventId ?? this.eventId),
      from: clearFrom ? null : (from ?? this.from),
      to: clearTo ? null : (to ?? this.to),
      type: clearType ? null : (type ?? this.type),
      branchId: clearBranchId ? null : (branchId ?? this.branchId),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ContributionsReportFiltersModel &&
        other.eventId == eventId &&
        other.fromQuery == fromQuery &&
        other.toQuery == toQuery &&
        other.type == type &&
        other.branchId == branchId;
  }

  @override
  int get hashCode => Object.hash(eventId, fromQuery, toQuery, type, branchId);
}

/// Tổng hợp số liệu trên toàn bộ tập đóng góp khớp bộ lọc.
@immutable
class ContributionsReportSummaryModel {
  final int contributionCount;
  final int cashCount;
  final int inKindCount;
  final double cashTotal;
  final double inKindTotal;
  final double grandTotal;

  const ContributionsReportSummaryModel({
    required this.contributionCount,
    required this.cashCount,
    required this.inKindCount,
    required this.cashTotal,
    required this.inKindTotal,
    required this.grandTotal,
  });

  factory ContributionsReportSummaryModel.fromJson(Map<String, dynamic> json) {
    return ContributionsReportSummaryModel(
      contributionCount: _parseInt(json['contributionCount']),
      cashCount: _parseInt(json['cashCount']),
      inKindCount: _parseInt(json['inKindCount']),
      cashTotal: _parseDouble(json['cashTotal']),
      inKindTotal: _parseDouble(json['inKindTotal']),
      grandTotal: _parseDouble(json['grandTotal']),
    );
  }
}

/// Metadata phân trang từ Backend.
@immutable
class ContributionsReportPageMetaModel {
  final int page;
  final int size;
  final int totalElements;
  final int totalPages;

  const ContributionsReportPageMetaModel({
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
  });

  factory ContributionsReportPageMetaModel.fromJson(Map<String, dynamic> json) {
    return ContributionsReportPageMetaModel(
      page: _parseInt(json['page']),
      size: _parseInt(json['size']) <= 0 ? 20 : _parseInt(json['size']),
      totalElements: _parseInt(json['totalElements']),
      totalPages: _parseInt(json['totalPages']),
    );
  }

  bool get hasPrevious => page > 0;
  bool get hasNext => totalPages > 0 && page + 1 < totalPages;
  int get displayPage => totalPages == 0 ? 0 : page + 1;
}

/// Một dòng đóng góp (Tiền mặt hoặc Hiện vật) trong Bảng kê công đức.
@immutable
class ContributionReportRowModel {
  final String contributionId;
  final DateTime? contributionDate;
  final String eventId;
  final String eventName;
  final String memberId;
  final String memberFullName;
  final String branchId;
  final String branchName;
  final String contributionType; // 'Cash' | 'InKind'
  final double? cashAmount;
  final String? paymentMethod; // 'Cash' | 'BankTransfer'
  final String? receiptNumber;
  final String? itemName;
  final double? quantity;
  final String? unit;
  final double? estimatedValue;
  final double? convertedMonetaryValue;
  final String? conversionMethod; // 'BtcBenchmark' | 'Invoice' | 'Agreement'
  final String?
  inKindStatus; // 'Pending' | 'Consumed' | 'Returned' | 'AddedToCommonAssets'
  final double totalMonetaryValue;

  const ContributionReportRowModel({
    required this.contributionId,
    this.contributionDate,
    required this.eventId,
    required this.eventName,
    required this.memberId,
    required this.memberFullName,
    required this.branchId,
    required this.branchName,
    required this.contributionType,
    this.cashAmount,
    this.paymentMethod,
    this.receiptNumber,
    this.itemName,
    this.quantity,
    this.unit,
    this.estimatedValue,
    this.convertedMonetaryValue,
    this.conversionMethod,
    this.inKindStatus,
    required this.totalMonetaryValue,
  });

  factory ContributionReportRowModel.fromJson(Map<String, dynamic> json) {
    return ContributionReportRowModel(
      contributionId: json['contributionId']?.toString() ?? '',
      contributionDate: _parseDateTime(json['contributionDate']),
      eventId: json['eventId']?.toString() ?? '',
      eventName: json['eventName']?.toString() ?? appTr('Sự kiện dòng họ'),
      memberId: json['memberId']?.toString() ?? '',
      memberFullName:
          json['memberFullName']?.toString() ?? appTr('Thành viên dòng họ'),
      branchId: json['branchId']?.toString() ?? '',
      branchName: json['branchName']?.toString() ?? appTr('Chưa xác định chi'),
      contributionType: json['contributionType']?.toString() ?? 'Cash',
      cashAmount: _parseNullableDouble(json['cashAmount']),
      paymentMethod: json['paymentMethod']?.toString(),
      receiptNumber: json['receiptNumber']?.toString(),
      itemName: json['itemName']?.toString(),
      quantity: _parseNullableDouble(json['quantity']),
      unit: json['unit']?.toString(),
      estimatedValue: _parseNullableDouble(json['estimatedValue']),
      convertedMonetaryValue: _parseNullableDouble(
        json['convertedMonetaryValue'],
      ),
      conversionMethod: json['conversionMethod']?.toString(),
      inKindStatus: json['inKindStatus']?.toString(),
      totalMonetaryValue: _parseDouble(json['totalMonetaryValue']),
    );
  }

  bool get isCash => contributionType.trim().toLowerCase() == 'cash';
  bool get isInKind => !isCash;

  String get contributionTypeDisplayName =>
      isCash ? appTr('Tiền mặt') : appTr('Hiện vật');

  String get paymentMethodDisplayName {
    final normalized = (paymentMethod ?? '').trim().toLowerCase();
    return switch (normalized) {
      'cash' => appTr('Tiền mặt trực tiếp'),
      'banktransfer' => appTr('Chuyển khoản ngân hàng'),
      _ => paymentMethod ?? '',
    };
  }

  String get conversionMethodDisplayName {
    final normalized = (conversionMethod ?? '').trim().toLowerCase();
    return switch (normalized) {
      'btcbenchmark' => appTr('Định giá BTC'),
      'invoice' => appTr('Theo hóa đơn'),
      'agreement' => appTr('Theo thỏa thuận'),
      _ => conversionMethod ?? '',
    };
  }

  String get inKindStatusDisplayName {
    final normalized = (inKindStatus ?? '').trim().toLowerCase();
    return switch (normalized) {
      'pending' => appTr('Chờ xử lý'),
      'consumed' => appTr('Đã dùng cho lễ'),
      'returned' => appTr('Đã trả lại'),
      'addedtocommonassets' => appTr('Nhập tài sản chung'),
      _ => inKindStatus ?? appTr('Chờ xử lý'),
    };
  }

  String get formattedQuantityUnit {
    if (quantity == null) return unit ?? '';
    final qtyText = quantity! == quantity!.roundToDouble()
        ? quantity!.round().toString()
        : quantity!.toStringAsFixed(1);
    return unit != null && unit!.trim().isNotEmpty
        ? '$qtyText ${unit!}'
        : qtyText;
  }

  String get formattedTotalMonetaryValue =>
      AppFormatters.formatVnd(totalMonetaryValue.round());
}

/// Dữ liệu toàn trang Báo cáo Danh sách Đóng góp (`GET /api/v1/reports/contributions-list`).
@immutable
class ContributionsListReportModel {
  final DateTime? generatedAt;
  final ContributionsReportFiltersModel filters;
  final ContributionsReportSummaryModel summary;
  final List<ContributionReportRowModel> rows;
  final ContributionsReportPageMetaModel page;

  const ContributionsListReportModel({
    this.generatedAt,
    required this.filters,
    required this.summary,
    required this.rows,
    required this.page,
  });

  factory ContributionsListReportModel.fromJson(Map<String, dynamic> json) {
    final filtersMap = json['filters'] is Map<String, dynamic>
        ? json['filters'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final summaryMap = json['summary'] is Map<String, dynamic>
        ? json['summary'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final pageMap = json['page'] is Map<String, dynamic>
        ? json['page'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final rawRows = json['rows'];

    return ContributionsListReportModel(
      generatedAt: _parseDateTime(json['generatedAt']),
      filters: ContributionsReportFiltersModel.fromJson(filtersMap),
      summary: ContributionsReportSummaryModel.fromJson(summaryMap),
      rows: rawRows is List
          ? rawRows
                .whereType<Map<String, dynamic>>()
                .map(ContributionReportRowModel.fromJson)
                .toList()
          : const <ContributionReportRowModel>[],
      page: ContributionsReportPageMetaModel.fromJson(pageMap),
    );
  }
}
