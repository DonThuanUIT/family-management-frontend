import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/utils/formatters.dart';

import '../../../../core/l10n/app_translator.dart';

/// Trạng thái cân đối thu - chi trong Báo cáo minh bạch sự kiện (US-14).
enum TransparencyBalanceStatus {
  surplus('SURPLUS', 'Tiền còn dư'),
  deficit('DEFICIT', 'Thâm hụt'),
  balanced('BALANCED', 'Cân bằng');

  final String code;
  final String _displayName;
  String get displayName => appTr(_displayName);

  const TransparencyBalanceStatus(this.code, this._displayName);

  static TransparencyBalanceStatus fromCode(String? code) {
    final normalized = (code ?? '').trim().toUpperCase();
    for (final status in TransparencyBalanceStatus.values) {
      if (status.code == normalized) return status;
    }
    return TransparencyBalanceStatus.balanced;
  }
}

/// Định dạng tệp hỗ trợ tải về cho Báo cáo thu chi minh bạch (US-14).
enum TransparencyExportFormat {
  pdf('pdf', 'pdf', 'PDF (.pdf)', MimeType.pdf),
  xlsx('xlsx', 'xlsx', 'Excel (.xlsx)', MimeType.microsoftExcel),
  csv('csv', 'csv', 'CSV (.csv)', MimeType.csv);

  final String queryValue;
  final String fileExtension;
  final String label;
  final MimeType mimeType;

  const TransparencyExportFormat(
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

bool _parseBool(Object? raw, {bool fallback = false}) {
  if (raw is bool) return raw;
  if (raw is String) {
    final lower = raw.trim().toLowerCase();
    if (lower == 'true') return true;
    if (lower == 'false') return false;
  }
  return fallback;
}

/// Chi tiết từng khoản chi thực tế đã xác thực / tất toán trong Báo cáo minh bạch.
@immutable
class ActualExpenseItemModel {
  final String settlementVoucherId;
  final String advanceVoucherId;
  final String taskId;
  final String taskName;
  final String recipientMemberId;
  final String recipientMemberName;
  final double advanceAmount;
  final double actualExpenseAmount;
  final double differenceAmount;
  final String status;
  final String? expenseNotes;
  final String? invoiceAttachmentUrl;
  final DateTime? settledAt;

  const ActualExpenseItemModel({
    required this.settlementVoucherId,
    required this.advanceVoucherId,
    required this.taskId,
    required this.taskName,
    required this.recipientMemberId,
    required this.recipientMemberName,
    required this.advanceAmount,
    required this.actualExpenseAmount,
    required this.differenceAmount,
    required this.status,
    this.expenseNotes,
    this.invoiceAttachmentUrl,
    this.settledAt,
  });

  factory ActualExpenseItemModel.fromJson(Map<String, dynamic> json) {
    return ActualExpenseItemModel(
      settlementVoucherId: json['settlementVoucherId']?.toString() ?? '',
      advanceVoucherId: json['advanceVoucherId']?.toString() ?? '',
      taskId: json['taskId']?.toString() ?? '',
      taskName: json['taskName']?.toString() ?? appTr('Hạng mục công việc'),
      recipientMemberId: json['recipientMemberId']?.toString() ?? '',
      recipientMemberName:
          json['recipientMemberName']?.toString() ??
          appTr('Thành viên dòng họ'),
      advanceAmount: _parseDouble(json['advanceAmount']),
      actualExpenseAmount: _parseDouble(json['actualExpenseAmount']),
      differenceAmount: _parseDouble(json['differenceAmount']),
      status: json['status']?.toString() ?? 'Settled',
      expenseNotes: json['expenseNotes']?.toString(),
      invoiceAttachmentUrl: json['invoiceAttachmentUrl']?.toString(),
      settledAt: _parseDateTime(json['settledAt']),
    );
  }

  Map<String, dynamic> toJson() => {
    'settlementVoucherId': settlementVoucherId,
    'advanceVoucherId': advanceVoucherId,
    'taskId': taskId,
    'taskName': taskName,
    'recipientMemberId': recipientMemberId,
    'recipientMemberName': recipientMemberName,
    'advanceAmount': advanceAmount,
    'actualExpenseAmount': actualExpenseAmount,
    'differenceAmount': differenceAmount,
    'status': status,
    'expenseNotes': expenseNotes,
    'invoiceAttachmentUrl': invoiceAttachmentUrl,
    'settledAt': settledAt?.toIso8601String(),
  };

  /// Nhãn tiếng Việt chuẩn hóa cho trạng thái chứng từ quyết toán.
  String get statusDisplayName {
    final normalized = status.trim().toLowerCase();
    return switch (normalized) {
      'settled' || 'datattoan' || 'da_tat_toan' => appTr('Đã hoàn tất'),
      'valid' || 'hople' || 'hop_le' => appTr('Hợp lệ'),
      _ => status.isEmpty ? appTr('Đã đối soát') : status,
    };
  }

  /// Danh sách đường dẫn / mã lưu trữ hóa đơn chứng từ (tách theo dấu phẩy/chấm phẩy/xuống dòng).
  List<String> get invoiceAttachmentUrls {
    final raw = invoiceAttachmentUrl;
    if (raw == null || raw.trim().isEmpty) return const [];
    return raw
        .split(RegExp(r'[,;\n]'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  bool get hasInvoiceAttachment => invoiceAttachmentUrls.isNotEmpty;

  /// Theo Backend: differenceAmount = actualExpenseAmount - advanceAmount.
  /// - > 0: Thực chi vượt tạm ứng (Chi bổ sung).
  /// - < 0: Thực chi ít hơn tạm ứng (Hoàn thừa quỹ).
  bool get isAdditionalPayment => differenceAmount > 0;
  bool get isRefund => differenceAmount < 0;
  bool get isExactMatch => differenceAmount == 0;

  String get formattedAdvanceAmount =>
      AppFormatters.formatVnd(advanceAmount.round());

  String get formattedActualExpenseAmount =>
      AppFormatters.formatVnd(actualExpenseAmount.round());

  String get formattedDifferenceWithSign {
    if (differenceAmount == 0) return '0 ₫';
    final prefix = differenceAmount > 0 ? '+' : '-';
    return '$prefix${AppFormatters.formatVnd(differenceAmount.abs().round())}';
  }

  String get differenceLabel {
    if (isAdditionalPayment) return appTr('Chi bổ sung');
    if (isRefund) return appTr('Hoàn thừa quỹ');
    return appTr('Khớp tạm ứng');
  }
}

/// Model dữ liệu Báo Cáo Thu Chi Minh Bạch Sau Sự Kiện (Read-Only - US-14).
@immutable
class EventTransparencyReportModel {
  final String eventId;
  final String eventName;
  final String clanId;
  final String eventStatus;
  final DateTime? eventDatetime;
  final String? location;
  final double estimatedBudget;
  final DateTime? closedAt;
  final bool readOnly;
  final bool isEventClosed;
  final double totalCashContribution;
  final double cashDirectAmount;
  final double bankTransferAmount;
  final int cashContributionCount;
  final double totalInKindConvertedValue;
  final int inKindContributionCount;
  final double totalRevenueValue;
  final double totalActualExpense;
  final int actualExpenseCount;
  final double pendingExpenseAmount;
  final int pendingExpenseCount;
  final double surplusOrDeficit;
  final TransparencyBalanceStatus balanceStatus;
  final double totalSurplusOrDeficit;
  final TransparencyBalanceStatus totalBalanceStatus;
  final bool isSurplus;
  final bool isDeficit;
  final List<ActualExpenseItemModel> actualExpenses;
  final DateTime? generatedAt;

  const EventTransparencyReportModel({
    required this.eventId,
    required this.eventName,
    required this.clanId,
    required this.eventStatus,
    this.eventDatetime,
    this.location,
    required this.estimatedBudget,
    this.closedAt,
    this.readOnly = true,
    required this.isEventClosed,
    required this.totalCashContribution,
    required this.cashDirectAmount,
    required this.bankTransferAmount,
    required this.cashContributionCount,
    required this.totalInKindConvertedValue,
    required this.inKindContributionCount,
    required this.totalRevenueValue,
    required this.totalActualExpense,
    required this.actualExpenseCount,
    required this.pendingExpenseAmount,
    required this.pendingExpenseCount,
    required this.surplusOrDeficit,
    required this.balanceStatus,
    required this.totalSurplusOrDeficit,
    required this.totalBalanceStatus,
    required this.isSurplus,
    required this.isDeficit,
    required this.actualExpenses,
    this.generatedAt,
  });

  factory EventTransparencyReportModel.fromJson(Map<String, dynamic> json) {
    final rawStatus = json['eventStatus']?.toString() ?? '';
    final isClosedParsed = _parseBool(
      json['isEventClosed'] ?? json['eventClosed'],
      fallback: rawStatus.toLowerCase() == 'closed',
    );
    final balance = TransparencyBalanceStatus.fromCode(
      json['balanceStatus']?.toString(),
    );
    final totalBalance = TransparencyBalanceStatus.fromCode(
      json['totalBalanceStatus']?.toString(),
    );
    final rawExpenses = json['actualExpenses'];
    final expenses = rawExpenses is List
        ? rawExpenses
              .whereType<Map<String, dynamic>>()
              .map(ActualExpenseItemModel.fromJson)
              .toList()
        : const <ActualExpenseItemModel>[];

    return EventTransparencyReportModel(
      eventId: json['eventId']?.toString() ?? '',
      eventName: json['eventName']?.toString() ?? appTr('Sự kiện dòng họ'),
      clanId: json['clanId']?.toString() ?? '',
      eventStatus: rawStatus,
      eventDatetime: _parseDateTime(json['eventDatetime']),
      location: json['location']?.toString(),
      estimatedBudget: _parseDouble(json['estimatedBudget']),
      closedAt: _parseDateTime(json['closedAt']),
      readOnly: _parseBool(json['readOnly'], fallback: true),
      isEventClosed: isClosedParsed,
      totalCashContribution: _parseDouble(json['totalCashContribution']),
      cashDirectAmount: _parseDouble(json['cashDirectAmount']),
      bankTransferAmount: _parseDouble(json['bankTransferAmount']),
      cashContributionCount: _parseInt(json['cashContributionCount']),
      totalInKindConvertedValue: _parseDouble(
        json['totalInKindConvertedValue'],
      ),
      inKindContributionCount: _parseInt(json['inKindContributionCount']),
      totalRevenueValue: _parseDouble(json['totalRevenueValue']),
      totalActualExpense: _parseDouble(json['totalActualExpense']),
      actualExpenseCount: _parseInt(json['actualExpenseCount']),
      pendingExpenseAmount: _parseDouble(json['pendingExpenseAmount']),
      pendingExpenseCount: _parseInt(json['pendingExpenseCount']),
      surplusOrDeficit: _parseDouble(json['surplusOrDeficit']),
      balanceStatus: balance,
      totalSurplusOrDeficit: _parseDouble(json['totalSurplusOrDeficit']),
      totalBalanceStatus: totalBalance,
      isSurplus: _parseBool(
        json['isSurplus'] ?? json['surplus'],
        fallback: balance == TransparencyBalanceStatus.surplus,
      ),
      isDeficit: _parseBool(
        json['isDeficit'] ?? json['deficit'],
        fallback: balance == TransparencyBalanceStatus.deficit,
      ),
      actualExpenses: expenses,
      generatedAt: _parseDateTime(json['generatedAt']),
    );
  }

  /// Tỷ lệ thu tiền mặt trực tiếp trên tổng thu tiền mặt (0.0 .. 1.0).
  double get cashDirectRatio {
    if (totalCashContribution <= 0) return 0.0;
    return (cashDirectAmount / totalCashContribution).clamp(0.0, 1.0);
  }

  /// Tỷ lệ thu chuyển khoản trên tổng thu tiền mặt (0.0 .. 1.0).
  double get bankTransferRatio {
    if (totalCashContribution <= 0) return 0.0;
    return (bankTransferAmount / totalCashContribution).clamp(0.0, 1.0);
  }

  bool get hasInKindRevenue =>
      totalInKindConvertedValue > 0 || inKindContributionCount > 0;

  bool get hasPendingExpenses =>
      pendingExpenseCount > 0 || pendingExpenseAmount > 0;

  double get totalAdvanceAmount =>
      actualExpenses.fold<double>(0.0, (sum, item) => sum + item.advanceAmount);

  double get totalDifferenceAmount => actualExpenses.fold<double>(
    0.0,
    (sum, item) => sum + item.differenceAmount,
  );

  String get eventStatusDisplayName {
    return switch (eventStatus.trim().toLowerCase()) {
      'draft' => appTr('Bản nháp'),
      'registrationopen' => appTr('Đang mở đăng ký'),
      'registrationclosed' => appTr('Đã chốt danh sách'),
      'ongoing' => appTr('Đang diễn ra'),
      'ended' => appTr('Đã kết thúc'),
      'closed' => appTr('Đã khóa sổ minh bạch'),
      _ => eventStatus.isEmpty ? appTr('Đang cập nhật') : eventStatus,
    };
  }

  String formatSignedCurrency(double amount) {
    if (amount == 0) return '0 ₫';
    final sign = amount > 0 ? '+' : '-';
    return '$sign${AppFormatters.formatVnd(amount.abs().round())}';
  }
}
