import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/utils/formatters.dart';
import 'event_transparency_report_models.dart';

import '../../../../core/l10n/app_translator.dart';

/// Định dạng tệp xuất cho Báo cáo Chứng từ Tài chính Sự kiện (US-70).
enum FinancialVoucherExportFormat {
  xlsx('xlsx', 'xlsx', 'Excel (.xlsx)', MimeType.microsoftExcel),
  pdf('pdf', 'pdf', 'PDF (.pdf)', MimeType.pdf),
  csv('csv', 'csv', 'CSV (.csv)', MimeType.csv);

  final String queryValue;
  final String fileExtension;
  final String label;
  final MimeType mimeType;

  const FinancialVoucherExportFormat(
    this.queryValue,
    this.fileExtension,
    this.label,
    this.mimeType,
  );
}

/// Bộ lọc loại chứng từ trên Báo cáo Chứng từ Tài chính Sự kiện (US-70).
enum FinancialVoucherTypeFilter {
  all(null, 'Tất cả chứng từ', 'Tất cả'),
  advance('Advance', 'Phiếu tạm ứng', 'Tạm ứng'),
  contribution('Contribution', 'Phiếu thu công đức', 'Thu công đức'),
  settlement('Settlement', 'Phiếu chi quyết toán', 'Chi quyết toán');

  final String? queryValue;
  final String _fullLabel;
  final String _shortLabel;
  String get fullLabel => appTr(_fullLabel);
  String get shortLabel => appTr(_shortLabel);

  const FinancialVoucherTypeFilter(
    this.queryValue,
    this._fullLabel,
    this._shortLabel,
  );

  static FinancialVoucherTypeFilter fromCode(String? code) {
    final normalized = (code ?? '').trim().toLowerCase();
    for (final value in FinancialVoucherTypeFilter.values) {
      if (value.queryValue != null &&
          value.queryValue!.toLowerCase() == normalized) {
        return value;
      }
    }
    return FinancialVoucherTypeFilter.all;
  }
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

DateTime? _parseDateTime(Object? raw) {
  if (raw == null) return null;
  final str = raw.toString().trim();
  if (str.isEmpty) return null;
  return DateTime.tryParse(str)?.toLocal();
}

/// Tham số truy vấn cho `GET /api/v1/reports/financial-vouchers` (US-70).
@immutable
class FinancialVouchersQuery {
  final String eventId;
  final String? voucherType;
  final int page;
  final int size;

  const FinancialVouchersQuery({
    required this.eventId,
    this.voucherType,
    this.page = 0,
    this.size = 50,
  });

  FinancialVoucherTypeFilter get typeFilter =>
      FinancialVoucherTypeFilter.fromCode(voucherType);

  Map<String, dynamic> toQueryParameters({
    String? format,
    bool includePaging = true,
  }) {
    final trimmedType = voucherType?.trim();
    final effectiveType = (trimmedType != null && trimmedType.isNotEmpty)
        ? trimmedType
        : null;
    final trimmedFormat = format?.trim();
    final effectiveFormat = (trimmedFormat != null && trimmedFormat.isNotEmpty)
        ? trimmedFormat
        : null;
    return {
      'eventId': eventId.trim(),
      'voucherType': ?effectiveType,
      if (includePaging) ...{'page': page, 'size': size},
      'format': ?effectiveFormat,
    };
  }

  FinancialVouchersQuery copyWith({
    String? eventId,
    String? voucherType,
    bool clearVoucherType = false,
    int? page,
    int? size,
  }) {
    return FinancialVouchersQuery(
      eventId: eventId ?? this.eventId,
      voucherType: clearVoucherType ? null : (voucherType ?? this.voucherType),
      page: page ?? this.page,
      size: size ?? this.size,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is FinancialVouchersQuery &&
        other.eventId == eventId &&
        other.voucherType == voucherType &&
        other.page == page &&
        other.size == size;
  }

  @override
  int get hashCode => Object.hash(eventId, voucherType, page, size);
}

/// Thông tin tóm tắt sự kiện đính kèm ở đầu báo cáo US-70.
@immutable
class FinancialVoucherEventRefModel {
  final String eventId;
  final String eventName;
  final String? clanId;
  final String status;
  final DateTime? eventDatetime;
  final DateTime? closedAt;
  final String? location;

  const FinancialVoucherEventRefModel({
    required this.eventId,
    required this.eventName,
    this.clanId,
    required this.status,
    this.eventDatetime,
    this.closedAt,
    this.location,
  });

  factory FinancialVoucherEventRefModel.fromJson(Map<String, dynamic> json) {
    final rawClan = json['clanId']?.toString().trim();
    final rawLoc = json['location']?.toString().trim();
    return FinancialVoucherEventRefModel(
      eventId: json['eventId']?.toString() ?? '',
      eventName: json['eventName']?.toString() ?? appTr('Sự kiện dòng họ'),
      clanId: (rawClan == null || rawClan.isEmpty) ? null : rawClan,
      status: json['status']?.toString() ?? 'Ongoing',
      eventDatetime: _parseDateTime(json['eventDatetime']),
      closedAt: _parseDateTime(json['closedAt']),
      location: (rawLoc == null || rawLoc.isEmpty) ? null : rawLoc,
    );
  }

  bool get isClosed => status.trim().toLowerCase() == 'closed';
}

/// Thống kê gom nhóm theo từng loại chứng từ (`summary.byType`).
@immutable
class FinancialVoucherTypeTotalModel {
  final String voucherType;
  final int count;
  final double totalAmount;
  final int settledCount;

  const FinancialVoucherTypeTotalModel({
    required this.voucherType,
    required this.count,
    required this.totalAmount,
    required this.settledCount,
  });

  factory FinancialVoucherTypeTotalModel.fromJson(Map<String, dynamic> json) {
    return FinancialVoucherTypeTotalModel(
      voucherType: json['voucherType']?.toString() ?? '',
      count: _parseInt(json['count']),
      totalAmount: _parseDouble(json['totalAmount']),
      settledCount: _parseInt(json['settledCount']),
    );
  }

  FinancialVoucherTypeFilter get typeEnum =>
      FinancialVoucherTypeFilter.fromCode(voucherType);

  String get formattedTotalAmount =>
      AppFormatters.formatVnd(totalAmount.round());
}

/// Phần tổng hợp cân đối thu — chi và bảng kê theo loại (`summary` trong US-70).
@immutable
class FinancialVouchersSummaryModel {
  final double totalIncome;
  final double cashIncome;
  final double inKindIncome;
  final double totalExpense;
  final double pendingExpense;
  final double balance;
  final String balanceStatus;
  final bool balanced;
  final int voucherCount;
  final int advanceCount;
  final int contributionCount;
  final int settlementCount;
  final List<FinancialVoucherTypeTotalModel> byType;

  const FinancialVouchersSummaryModel({
    required this.totalIncome,
    required this.cashIncome,
    required this.inKindIncome,
    required this.totalExpense,
    required this.pendingExpense,
    required this.balance,
    required this.balanceStatus,
    required this.balanced,
    required this.voucherCount,
    required this.advanceCount,
    required this.contributionCount,
    required this.settlementCount,
    required this.byType,
  });

  factory FinancialVouchersSummaryModel.fromJson(Map<String, dynamic> json) {
    final rawByType = json['byType'];
    return FinancialVouchersSummaryModel(
      totalIncome: _parseDouble(json['totalIncome']),
      cashIncome: _parseDouble(json['cashIncome']),
      inKindIncome: _parseDouble(json['inKindIncome']),
      totalExpense: _parseDouble(json['totalExpense']),
      pendingExpense: _parseDouble(json['pendingExpense']),
      balance: _parseDouble(json['balance']),
      balanceStatus: json['balanceStatus']?.toString() ?? 'BALANCED',
      balanced: json['balanced'] == true,
      voucherCount: _parseInt(json['voucherCount']),
      advanceCount: _parseInt(json['advanceCount']),
      contributionCount: _parseInt(json['contributionCount']),
      settlementCount: _parseInt(json['settlementCount']),
      byType: rawByType is List
          ? rawByType
                .whereType<Map<String, dynamic>>()
                .map(FinancialVoucherTypeTotalModel.fromJson)
                .toList()
          : const <FinancialVoucherTypeTotalModel>[],
    );
  }

  TransparencyBalanceStatus get statusEnum =>
      TransparencyBalanceStatus.fromCode(balanceStatus);

  int get settledVoucherCount =>
      byType.fold<int>(0, (sum, item) => sum + item.settledCount);

  String get formattedTotalIncome =>
      AppFormatters.formatVnd(totalIncome.round());
  String get formattedCashIncome => AppFormatters.formatVnd(cashIncome.round());
  String get formattedInKindIncome =>
      AppFormatters.formatVnd(inKindIncome.round());
  String get formattedTotalExpense =>
      AppFormatters.formatVnd(totalExpense.round());
  String get formattedPendingExpense =>
      AppFormatters.formatVnd(pendingExpense.round());
  String get formattedBalance => AppFormatters.formatVnd(balance.round());
}

/// Một dòng chứng từ trong bảng kê chứng từ tài chính sự kiện (US-70).
@immutable
class FinancialVoucherRowModel {
  final String voucherType;
  final String voucherId;
  final String voucherCode;
  final DateTime? issuedAt;
  final String? relatedPersonId;
  final String relatedPersonName;
  final double amount;
  final String status;
  final bool settled;
  final String? referenceLabel;
  final String? paymentMethod;
  final String? notes;
  final String? invoiceUrl;
  final DateTime? settlementDeadline;

  const FinancialVoucherRowModel({
    required this.voucherType,
    required this.voucherId,
    required this.voucherCode,
    this.issuedAt,
    this.relatedPersonId,
    required this.relatedPersonName,
    required this.amount,
    required this.status,
    required this.settled,
    this.referenceLabel,
    this.paymentMethod,
    this.notes,
    this.invoiceUrl,
    this.settlementDeadline,
  });

  factory FinancialVoucherRowModel.fromJson(Map<String, dynamic> json) {
    final personId = json['relatedPersonId']?.toString().trim();
    final refLabel = json['referenceLabel']?.toString().trim();
    final payMethod = json['paymentMethod']?.toString().trim();
    final rawNotes = json['notes']?.toString().trim();
    final rawInvoice = json['invoiceUrl']?.toString().trim();

    return FinancialVoucherRowModel(
      voucherType: json['voucherType']?.toString() ?? '',
      voucherId: json['voucherId']?.toString() ?? '',
      voucherCode:
          json['voucherCode']?.toString() ??
          json['voucherId']?.toString() ??
          '',
      issuedAt: _parseDateTime(json['issuedAt']),
      relatedPersonId: (personId == null || personId.isEmpty) ? null : personId,
      relatedPersonName:
          json['relatedPersonName']?.toString().trim().isNotEmpty == true
          ? json['relatedPersonName'].toString().trim()
          : appTr('Thành viên gia tộc'),
      amount: _parseDouble(json['amount']),
      status: json['status']?.toString() ?? '',
      settled: json['settled'] == true,
      referenceLabel: (refLabel == null || refLabel.isEmpty) ? null : refLabel,
      paymentMethod: (payMethod == null || payMethod.isEmpty)
          ? null
          : payMethod,
      notes: (rawNotes == null || rawNotes.isEmpty) ? null : rawNotes,
      invoiceUrl: (rawInvoice == null || rawInvoice.isEmpty)
          ? null
          : rawInvoice,
      settlementDeadline: _parseDateTime(json['settlementDeadline']),
    );
  }

  FinancialVoucherTypeFilter get typeEnum =>
      FinancialVoucherTypeFilter.fromCode(voucherType);

  String get voucherTypeLabel {
    return switch (typeEnum) {
      FinancialVoucherTypeFilter.advance => appTr('Tạm ứng'),
      FinancialVoucherTypeFilter.contribution => appTr('Thu công đức'),
      FinancialVoucherTypeFilter.settlement => appTr('Chi quyết toán'),
      FinancialVoucherTypeFilter.all => voucherType,
    };
  }

  bool get isReturnedInKind =>
      typeEnum == FinancialVoucherTypeFilter.contribution &&
      status.trim().toLowerCase() == 'returned';

  bool get isOverdue =>
      typeEnum == FinancialVoucherTypeFilter.advance &&
      status.trim().toLowerCase() == 'overdue';

  List<String> get invoiceAttachments {
    final raw = invoiceUrl?.trim();
    if (raw == null || raw.isEmpty) return const [];
    return raw
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  bool get hasInvoice => invoiceAttachments.isNotEmpty;

  String get statusLabel {
    final lower = status.trim().toLowerCase();
    return switch (typeEnum) {
      FinancialVoucherTypeFilter.advance => switch (lower) {
        'pendingsettlement' => appTr('Chờ quyết toán'),
        'overdue' => appTr('Quá hạn quyết toán'),
        'valid' || 'settled' => appTr('Đã hoàn tất'),
        'chodoisoat' || 'pendingreview' => appTr('Chờ đối soát chi'),
        'needsexplanation' => appTr('Cần giải trình'),
        _ => settled ? appTr('Đã hoàn tất') : appTr('Đang xử lý'),
      },
      FinancialVoucherTypeFilter.contribution => switch (lower) {
        'received' => appTr('Đã thu công đức'),
        'pending' => appTr('Chờ phân loại hiện vật'),
        'consumed' => appTr('Đã dùng tại sự kiện'),
        'addedtocommonassets' => appTr('Nhập tài sản chung'),
        'returned' => appTr('Đã trả lại (không tính thu)'),
        _ => settled ? appTr('Đã ghi sổ') : status,
      },
      FinancialVoucherTypeFilter.settlement => switch (lower) {
        'valid' || 'settled' => appTr('Đã hoàn tất hợp lệ'),
        'chodoisoat' || 'pendingreview' => appTr('Chờ đối soát'),
        'needsexplanation' => appTr('Cần giải trình'),
        'rejected' => appTr('Từ chối quyết toán'),
        _ => settled ? appTr('Đã hoàn tất') : status,
      },
      FinancialVoucherTypeFilter.all => status,
    };
  }

  String? get paymentMethodLabel {
    final method = paymentMethod?.trim().toLowerCase();
    if (method == null || method.isEmpty) return null;
    if (method == 'cash') return appTr('Tiền mặt');
    if (method == 'banktransfer') return appTr('Chuyển khoản');
    return paymentMethod;
  }

  String get formattedAmount => AppFormatters.formatVnd(amount.round());

  String get formattedIssuedAt => issuedAt != null
      ? AppFormatters.formatDateTime(issuedAt!.toLocal())
      : '—';

  String get formattedIssuedDateOnly =>
      issuedAt != null ? AppFormatters.formatDate(issuedAt!.toLocal()) : '—';

  String get formattedDeadline => settlementDeadline != null
      ? AppFormatters.formatDate(settlementDeadline!.toLocal())
      : '—';
}

/// Thông tin phân trang cho bảng kê chứng từ (US-70).
@immutable
class FinancialVouchersPageMetaModel {
  final int page;
  final int size;
  final int totalElements;
  final int totalPages;

  const FinancialVouchersPageMetaModel({
    required this.page,
    required this.size,
    required this.totalElements,
    required this.totalPages,
  });

  factory FinancialVouchersPageMetaModel.fromJson(Map<String, dynamic> json) {
    return FinancialVouchersPageMetaModel(
      page: _parseInt(json['page']),
      size: _parseInt(json['size'], fallback: 50),
      totalElements: _parseInt(json['totalElements']),
      totalPages: _parseInt(json['totalPages']),
    );
  }

  bool get hasPrevious => page > 0;
  bool get hasNext => page + 1 < totalPages;
}

/// Kết quả hoàn chỉnh từ `GET /api/v1/reports/financial-vouchers` (US-70).
@immutable
class FinancialVouchersReportModel {
  final DateTime? generatedAt;
  final FinancialVoucherEventRefModel event;
  final String? voucherTypeFilter;
  final FinancialVouchersSummaryModel summary;
  final List<FinancialVoucherRowModel> vouchers;
  final FinancialVouchersPageMetaModel page;

  const FinancialVouchersReportModel({
    this.generatedAt,
    required this.event,
    this.voucherTypeFilter,
    required this.summary,
    required this.vouchers,
    required this.page,
  });

  factory FinancialVouchersReportModel.fromJson(Map<String, dynamic> json) {
    final eventMap = json['event'] is Map<String, dynamic>
        ? json['event'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final filtersMap = json['filters'] is Map<String, dynamic>
        ? json['filters'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final summaryMap = json['summary'] is Map<String, dynamic>
        ? json['summary'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final pageMap = json['page'] is Map<String, dynamic>
        ? json['page'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final rawVouchers = json['vouchers'];
    final rawType = filtersMap['voucherType']?.toString().trim();

    return FinancialVouchersReportModel(
      generatedAt: _parseDateTime(json['generatedAt']),
      event: FinancialVoucherEventRefModel.fromJson(eventMap),
      voucherTypeFilter: (rawType == null || rawType.isEmpty) ? null : rawType,
      summary: FinancialVouchersSummaryModel.fromJson(summaryMap),
      vouchers: rawVouchers is List
          ? rawVouchers
                .whereType<Map<String, dynamic>>()
                .map(FinancialVoucherRowModel.fromJson)
                .toList()
          : const <FinancialVoucherRowModel>[],
      page: FinancialVouchersPageMetaModel.fromJson(pageMap),
    );
  }
}
