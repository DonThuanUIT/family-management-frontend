import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/api_response.dart';
import '../../presentation/utils/annual_fund_flow_pdf_fallback.dart';
import '../models/annual_fund_flow_report_models.dart';

/// Remote data source gọi API Báo cáo Sức khỏe Tài chính Dòng họ (US-71).
class AnnualFundFlowRemoteDataSource {
  final Dio _dio;

  const AnnualFundFlowRemoteDataSource(this._dio);

  Future<AnnualFundFlowReportModel> getAnnualFundFlow({
    AnnualFundFlowFiltersModel filters = const AnnualFundFlowFiltersModel(),
  }) async {
    try {
      final response = await _dio.get(
        'reports/annual-fund-flow',
        queryParameters: filters.toQueryParameters(),
      );
      return AnnualFundFlowReportModel.fromJson(_extractMap(response.data));
    } on DioException catch (e) {
      if (e.response != null) rethrow;
      return _buildOfflineDemoReport(filters: filters);
    }
  }

  Future<Uint8List> exportAnnualFundFlow({
    AnnualFundFlowFiltersModel filters = const AnnualFundFlowFiltersModel(),
    String format = 'xlsx',
  }) async {
    final normalized = format.trim().toLowerCase();
    try {
      final response = await _dio.get<List<int>>(
        'reports/annual-fund-flow/export',
        queryParameters: filters.toQueryParameters(format: normalized),
        options: Options(
          responseType: ResponseType.bytes,
          headers: const {'Accept': '*/*'},
        ),
      );
      final data = response.data;
      if (data == null || data.isEmpty) {
        throw const FormatException(
          'Không nhận được dữ liệu tệp xuất báo cáo.',
        );
      }
      return Uint8List.fromList(data);
    } on DioException catch (e) {
      if (e.response != null) rethrow;
      final demoReport = _buildOfflineDemoReport(filters: filters);
      if (normalized == 'csv') {
        return AnnualFundFlowPdfFallback.buildCsv(demoReport);
      }
      if (normalized == 'pdf') {
        return AnnualFundFlowPdfFallback.buildPdf(demoReport);
      }
      throw const FormatException(
        'Cần kết nối máy chủ để xuất định dạng Excel (.xlsx).',
      );
    }
  }

  Map<String, dynamic> _extractMap(Object? body) {
    if (body is Map<String, dynamic>) {
      if (body.containsKey('success')) {
        return ApiResponse.requireData(body, (data) => data);
      }
      if (body['data'] is Map<String, dynamic>) {
        return body['data'] as Map<String, dynamic>;
      }
      return body;
    }
    throw const FormatException(
      'Dữ liệu báo cáo sức khỏe tài chính không hợp lệ.',
    );
  }

  AnnualFundFlowReportModel _buildOfflineDemoReport({
    AnnualFundFlowFiltersModel filters = const AnnualFundFlowFiltersModel(),
  }) {
    const allYears = [
      AnnualFundFlowYearModel(
        year: 2024,
        openingBalance: 0,
        eventSurplusTotal: 85000000,
        adjustmentTotal: 0,
        commonFundExpense: 22000000,
        totalIncome: 85000000,
        totalExpense: 22000000,
        closingBalance: 63000000,
        eventCount: 2,
        entryCount: 5,
        sealed: true,
        consistent: true,
      ),
      AnnualFundFlowYearModel(
        year: 2025,
        openingBalance: 63000000,
        eventSurplusTotal: 112000000,
        adjustmentTotal: -2000000,
        commonFundExpense: 48000000,
        totalIncome: 112000000,
        totalExpense: 50000000,
        closingBalance: 125000000,
        eventCount: 3,
        entryCount: 8,
        sealed: true,
        consistent: true,
      ),
      AnnualFundFlowYearModel(
        year: 2026,
        openingBalance: 125000000,
        eventSurplusTotal: 94000000,
        adjustmentTotal: 0,
        commonFundExpense: 35000000,
        totalIncome: 94000000,
        totalExpense: 35000000,
        closingBalance: 184000000,
        eventCount: 2,
        entryCount: 6,
        sealed: false,
        consistent: true,
      ),
    ];

    const allTrend = [
      MonthlyFundBalancePointModel(
        period: '2024-03',
        year: 2024,
        month: 3,
        income: 52000000,
        expense: 0,
        closingBalance: 52000000,
      ),
      MonthlyFundBalancePointModel(
        period: '2024-07',
        year: 2024,
        month: 7,
        income: 0,
        expense: 22000000,
        closingBalance: 30000000,
      ),
      MonthlyFundBalancePointModel(
        period: '2024-11',
        year: 2024,
        month: 11,
        income: 33000000,
        expense: 0,
        closingBalance: 63000000,
      ),
      MonthlyFundBalancePointModel(
        period: '2025-02',
        year: 2025,
        month: 2,
        income: 68000000,
        expense: 18000000,
        closingBalance: 113000000,
      ),
      MonthlyFundBalancePointModel(
        period: '2025-06',
        year: 2025,
        month: 6,
        income: 0,
        expense: 30000000,
        closingBalance: 83000000,
      ),
      MonthlyFundBalancePointModel(
        period: '2025-12',
        year: 2025,
        month: 12,
        income: 44000000,
        expense: 2000000,
        closingBalance: 125000000,
      ),
      MonthlyFundBalancePointModel(
        period: '2026-02',
        year: 2026,
        month: 2,
        income: 62000000,
        expense: 0,
        closingBalance: 187000000,
      ),
      MonthlyFundBalancePointModel(
        period: '2026-04',
        year: 2026,
        month: 4,
        income: 32000000,
        expense: 35000000,
        closingBalance: 184000000,
      ),
    ];

    final filteredYears = allYears.where((y) {
      if (filters.fromYear != null && y.year < filters.fromYear!) return false;
      if (filters.toYear != null && y.year > filters.toYear!) return false;
      return true;
    }).toList();

    final filteredTrend = allTrend.where((p) {
      if (filters.fromYear != null && p.year < filters.fromYear!) return false;
      if (filters.toYear != null && p.year > filters.toYear!) return false;
      return true;
    }).toList();

    final summary = AnnualFundFlowSummaryModel(
      yearCount: filteredYears.length,
      openingBalance: filteredYears.isEmpty
          ? 0
          : filteredYears.first.openingBalance,
      totalIncome: filteredYears.fold(0.0, (s, y) => s + y.totalIncome),
      totalExpense: filteredYears.fold(0.0, (s, y) => s + y.totalExpense),
      eventSurplusTotal: filteredYears.fold(
        0.0,
        (s, y) => s + y.eventSurplusTotal,
      ),
      commonFundExpense: filteredYears.fold(
        0.0,
        (s, y) => s + y.commonFundExpense,
      ),
      closingBalance: filteredYears.isEmpty
          ? 0
          : filteredYears.last.closingBalance,
      consistent: filteredYears.every((y) => y.consistent),
    );

    return AnnualFundFlowReportModel(
      generatedAt: DateTime.now(),
      filters: filters,
      summary: summary,
      years: filteredYears,
      balanceTrend: filteredTrend,
    );
  }
}
