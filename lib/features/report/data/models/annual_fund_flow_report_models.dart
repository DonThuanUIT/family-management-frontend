import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/utils/formatters.dart';

import '../../../../core/l10n/app_translator.dart';

/// Định dạng tệp xuất cho Báo cáo Sức khỏe Tài chính Dòng họ (US-71).
enum AnnualFundFlowExportFormat {
  xlsx('xlsx', 'xlsx', 'Excel (.xlsx)', MimeType.microsoftExcel),
  pdf('pdf', 'pdf', 'PDF (.pdf)', MimeType.pdf),
  csv('csv', 'csv', 'CSV (.csv)', MimeType.csv);

  final String queryValue;
  final String fileExtension;
  final String label;
  final MimeType mimeType;

  const AnnualFundFlowExportFormat(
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

/// Bộ lọc khoảng năm tài chính cho Báo cáo Sức khỏe Tài chính Dòng họ (US-71).
@immutable
class AnnualFundFlowFiltersModel {
  final int? fromYear;
  final int? toYear;

  const AnnualFundFlowFiltersModel({this.fromYear, this.toYear});

  factory AnnualFundFlowFiltersModel.fromJson(Map<String, dynamic> json) {
    return AnnualFundFlowFiltersModel(
      fromYear: _parseNullableInt(json['fromYear']),
      toYear: _parseNullableInt(json['toYear']),
    );
  }

  bool get hasActiveFilters => fromYear != null || toYear != null;

  bool get isValidRange {
    if (fromYear != null && (fromYear! < 1900 || fromYear! > 2100)) {
      return false;
    }
    if (toYear != null && (toYear! < 1900 || toYear! > 2100)) {
      return false;
    }
    if (fromYear != null && toYear != null && fromYear! > toYear!) {
      return false;
    }
    return true;
  }

  Map<String, dynamic> toQueryParameters({String? format}) {
    final trimmedFormat = format?.trim();
    final effectiveFormat = (trimmedFormat != null && trimmedFormat.isNotEmpty)
        ? trimmedFormat
        : null;
    return {
      'fromYear': ?fromYear,
      'toYear': ?toYear,
      'format': ?effectiveFormat,
    };
  }

  AnnualFundFlowFiltersModel copyWith({
    int? fromYear,
    bool clearFromYear = false,
    int? toYear,
    bool clearToYear = false,
  }) {
    return AnnualFundFlowFiltersModel(
      fromYear: clearFromYear ? null : (fromYear ?? this.fromYear),
      toYear: clearToYear ? null : (toYear ?? this.toYear),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AnnualFundFlowFiltersModel &&
        other.fromYear == fromYear &&
        other.toYear == toYear;
  }

  @override
  int get hashCode => Object.hash(fromYear, toYear);
}

/// Tổng hợp toàn khoảng năm trên Sổ cái bất biến (US-71).
@immutable
class AnnualFundFlowSummaryModel {
  final int yearCount;
  final double openingBalance;
  final double totalIncome;
  final double totalExpense;
  final double eventSurplusTotal;
  final double commonFundExpense;
  final double closingBalance;
  final bool consistent;

  const AnnualFundFlowSummaryModel({
    required this.yearCount,
    required this.openingBalance,
    required this.totalIncome,
    required this.totalExpense,
    required this.eventSurplusTotal,
    required this.commonFundExpense,
    required this.closingBalance,
    required this.consistent,
  });

  factory AnnualFundFlowSummaryModel.fromJson(Map<String, dynamic> json) {
    return AnnualFundFlowSummaryModel(
      yearCount: _parseInt(json['yearCount']),
      openingBalance: _parseDouble(json['openingBalance']),
      totalIncome: _parseDouble(json['totalIncome']),
      totalExpense: _parseDouble(json['totalExpense']),
      eventSurplusTotal: _parseDouble(json['eventSurplusTotal']),
      commonFundExpense: _parseDouble(json['commonFundExpense']),
      closingBalance: _parseDouble(json['closingBalance']),
      consistent: json['consistent'] != false,
    );
  }

  double get netChange => closingBalance - openingBalance;

  String get formattedOpeningBalance =>
      AppFormatters.formatVnd(openingBalance.round());
  String get formattedTotalIncome =>
      AppFormatters.formatVnd(totalIncome.round());
  String get formattedTotalExpense =>
      AppFormatters.formatVnd(totalExpense.round());
  String get formattedEventSurplusTotal =>
      AppFormatters.formatVnd(eventSurplusTotal.round());
  String get formattedCommonFundExpense =>
      AppFormatters.formatVnd(commonFundExpense.round());
  String get formattedClosingBalance =>
      AppFormatters.formatVnd(closingBalance.round());
  String get formattedNetChange {
    final rounded = netChange.round();
    final prefix = rounded > 0 ? '+' : '';
    return '$prefix${AppFormatters.formatVnd(rounded)}';
  }
}

/// Một năm tài chính trong Bảng cân đối nhiều năm (US-71).
@immutable
class AnnualFundFlowYearModel {
  final int year;
  final double openingBalance;
  final double eventSurplusTotal;
  final double adjustmentTotal;
  final double commonFundExpense;
  final double totalIncome;
  final double totalExpense;
  final double closingBalance;
  final int eventCount;
  final int entryCount;
  final bool sealed;
  final bool consistent;

  const AnnualFundFlowYearModel({
    required this.year,
    required this.openingBalance,
    required this.eventSurplusTotal,
    required this.adjustmentTotal,
    required this.commonFundExpense,
    required this.totalIncome,
    required this.totalExpense,
    required this.closingBalance,
    required this.eventCount,
    required this.entryCount,
    required this.sealed,
    required this.consistent,
  });

  factory AnnualFundFlowYearModel.fromJson(Map<String, dynamic> json) {
    return AnnualFundFlowYearModel(
      year: _parseInt(json['year']),
      openingBalance: _parseDouble(json['openingBalance']),
      eventSurplusTotal: _parseDouble(json['eventSurplusTotal']),
      adjustmentTotal: _parseDouble(json['adjustmentTotal']),
      commonFundExpense: _parseDouble(json['commonFundExpense']),
      totalIncome: _parseDouble(json['totalIncome']),
      totalExpense: _parseDouble(json['totalExpense']),
      closingBalance: _parseDouble(json['closingBalance']),
      eventCount: _parseInt(json['eventCount']),
      entryCount: _parseInt(json['entryCount']),
      sealed: json['sealed'] == true,
      consistent: json['consistent'] != false,
    );
  }

  double get expectedClosingBalance =>
      openingBalance + totalIncome - totalExpense;
  double get reconciliationDiff => closingBalance - expectedClosingBalance;

  String get formattedOpeningBalance =>
      AppFormatters.formatVnd(openingBalance.round());
  String get formattedEventSurplusTotal {
    final rounded = eventSurplusTotal.round();
    final prefix = rounded > 0 ? '+' : '';
    return '$prefix${AppFormatters.formatVnd(rounded)}';
  }

  String get formattedAdjustmentTotal {
    final rounded = adjustmentTotal.round();
    final prefix = rounded > 0 ? '+' : '';
    return '$prefix${AppFormatters.formatVnd(rounded)}';
  }

  String get formattedCommonFundExpense =>
      AppFormatters.formatVnd(commonFundExpense.round());
  String get formattedTotalIncome =>
      AppFormatters.formatVnd(totalIncome.round());
  String get formattedTotalExpense =>
      AppFormatters.formatVnd(totalExpense.round());
  String get formattedClosingBalance =>
      AppFormatters.formatVnd(closingBalance.round());
}

/// Một điểm tháng trên biểu đồ đường biến động số dư Quỹ chung (US-71).
@immutable
class MonthlyFundBalancePointModel {
  final String period;
  final int year;
  final int month;
  final double income;
  final double expense;
  final double closingBalance;

  const MonthlyFundBalancePointModel({
    required this.period,
    required this.year,
    required this.month,
    required this.income,
    required this.expense,
    required this.closingBalance,
  });

  factory MonthlyFundBalancePointModel.fromJson(Map<String, dynamic> json) {
    return MonthlyFundBalancePointModel(
      period: json['period']?.toString() ?? '',
      year: _parseInt(json['year']),
      month: _parseInt(json['month']),
      income: _parseDouble(json['income']),
      expense: _parseDouble(json['expense']),
      closingBalance: _parseDouble(json['closingBalance']),
    );
  }

  String get shortPeriodLabel {
    final mm = month.toString().padLeft(2, '0');
    final yy = (year % 100).toString().padLeft(2, '0');
    return '$mm/$yy';
  }

  String get displayMonthYear =>
      appTr('Tháng ${month.toString().padLeft(2, '0')}/$year');
  String get formattedIncome => AppFormatters.formatVnd(income.round());
  String get formattedExpense => AppFormatters.formatVnd(expense.round());
  String get formattedClosingBalance =>
      AppFormatters.formatVnd(closingBalance.round());
}

/// Kết quả hoàn chỉnh từ `GET /api/v1/reports/annual-fund-flow` (US-71).
@immutable
class AnnualFundFlowReportModel {
  final DateTime? generatedAt;
  final AnnualFundFlowFiltersModel filters;
  final AnnualFundFlowSummaryModel summary;
  final List<AnnualFundFlowYearModel> years;
  final List<MonthlyFundBalancePointModel> balanceTrend;

  const AnnualFundFlowReportModel({
    this.generatedAt,
    required this.filters,
    required this.summary,
    required this.years,
    required this.balanceTrend,
  });

  factory AnnualFundFlowReportModel.fromJson(Map<String, dynamic> json) {
    final filtersMap = json['filters'] is Map<String, dynamic>
        ? json['filters'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final summaryMap = json['summary'] is Map<String, dynamic>
        ? json['summary'] as Map<String, dynamic>
        : const <String, dynamic>{};
    final rawYears = json['years'];
    final rawTrend = json['balanceTrend'];

    return AnnualFundFlowReportModel(
      generatedAt: _parseDateTime(json['generatedAt']),
      filters: AnnualFundFlowFiltersModel.fromJson(filtersMap),
      summary: AnnualFundFlowSummaryModel.fromJson(summaryMap),
      years: rawYears is List
          ? rawYears
                .whereType<Map<String, dynamic>>()
                .map(AnnualFundFlowYearModel.fromJson)
                .toList()
          : const <AnnualFundFlowYearModel>[],
      balanceTrend: rawTrend is List
          ? rawTrend
                .whereType<Map<String, dynamic>>()
                .map(MonthlyFundBalancePointModel.fromJson)
                .toList()
          : const <MonthlyFundBalancePointModel>[],
    );
  }

  List<AnnualFundFlowYearModel> get inconsistentYears =>
      years.where((y) => !y.consistent).toList();
}
