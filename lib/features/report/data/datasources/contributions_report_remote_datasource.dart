import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/api_response.dart';
import '../../presentation/utils/contributions_report_pdf_fallback.dart';
import '../models/contributions_list_report_models.dart';

/// Remote data source gọi API Báo cáo Danh sách Đóng góp (US-68).
class ContributionsReportRemoteDataSource {
  final Dio _dio;

  const ContributionsReportRemoteDataSource(this._dio);

  Future<ContributionsListReportModel> getContributionsList({
    ContributionsReportFiltersModel filters =
        const ContributionsReportFiltersModel(),
    int page = 0,
    int size = 20,
  }) async {
    try {
      final response = await _dio.get(
        'reports/contributions-list',
        queryParameters: filters.toQueryParameters(page: page, size: size),
      );
      return ContributionsListReportModel.fromJson(_extractMap(response.data));
    } on DioException catch (e) {
      if (e.response != null) rethrow;
      return _buildOfflineDemoReport(filters: filters, page: page, size: size);
    }
  }

  Future<Uint8List> exportContributionsList({
    ContributionsReportFiltersModel filters =
        const ContributionsReportFiltersModel(),
    String format = 'xlsx',
  }) async {
    final normalized = format.trim().toLowerCase();
    try {
      final response = await _dio.get<List<int>>(
        'reports/contributions-list/export',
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
        return ContributionsReportPdfFallback.buildCsv(demoReport);
      }
      if (normalized == 'pdf') {
        return ContributionsReportPdfFallback.buildPdf(demoReport);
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
    throw const FormatException('Dữ liệu báo cáo đóng góp không hợp lệ.');
  }

  ContributionsListReportModel _buildOfflineDemoReport({
    ContributionsReportFiltersModel filters =
        const ContributionsReportFiltersModel(),
    int page = 0,
    int size = 20,
  }) {
    final sampleRows = [
      ContributionReportRowModel(
        contributionId: 'CTB_2026_001',
        contributionDate: DateTime(2026, 4, 15, 9, 20),
        eventId: filters.eventId ?? 'EVT_2026_GIOTO',
        eventName: 'Đại Lễ Giỗ Tổ Đầu Xuân Bính Ngọ 2026',
        memberId: 'MEM_001',
        memberFullName: 'Ông Nguyễn Trọng Hoàng',
        branchId: filters.branchId ?? 'BR_CHI_1',
        branchName: 'Chi 1 - Ngành Trưởng',
        contributionType: 'Cash',
        cashAmount: 10000000,
        paymentMethod: 'BankTransfer',
        receiptNumber: 'PT-20260415-001',
        totalMonetaryValue: 10000000,
      ),
      ContributionReportRowModel(
        contributionId: 'CTB_2026_002',
        contributionDate: DateTime(2026, 4, 16, 14, 10),
        eventId: filters.eventId ?? 'EVT_2026_GIOTO',
        eventName: 'Đại Lễ Giỗ Tổ Đầu Xuân Bính Ngọ 2026',
        memberId: 'MEM_002',
        memberFullName: 'Gia đình Anh Lê Hữu Tuấn',
        branchId: filters.branchId ?? 'BR_CHI_2',
        branchName: 'Chi 2 - Phái Giữa',
        contributionType: 'Cash',
        cashAmount: 5000000,
        paymentMethod: 'Cash',
        receiptNumber: 'PT-20260416-002',
        totalMonetaryValue: 5000000,
      ),
      ContributionReportRowModel(
        contributionId: 'CTB_2026_003',
        contributionDate: DateTime(2026, 4, 17, 8, 45),
        eventId: filters.eventId ?? 'EVT_2026_GIOTO',
        eventName: 'Đại Lễ Giỗ Tổ Đầu Xuân Bính Ngọ 2026',
        memberId: 'MEM_003',
        memberFullName: 'Bà Trần Thị Minh Ngọc',
        branchId: filters.branchId ?? 'BR_CHI_1',
        branchName: 'Chi 1 - Ngành Trưởng',
        contributionType: 'InKind',
        receiptNumber: 'HV-20260417-001',
        itemName: 'Bộ Lư Đồng Ngũ Sự & Nhang Trầm',
        quantity: 1,
        unit: 'bộ',
        estimatedValue: 8500000,
        convertedMonetaryValue: 8500000,
        conversionMethod: 'Invoice',
        inKindStatus: 'AddedToCommonAssets',
        totalMonetaryValue: 8500000,
      ),
      ContributionReportRowModel(
        contributionId: 'CTB_2026_004',
        contributionDate: DateTime(2026, 4, 18, 7, 15),
        eventId: filters.eventId ?? 'EVT_2026_GIOTO',
        eventName: 'Đại Lễ Giỗ Tổ Đầu Xuân Bính Ngọ 2026',
        memberId: 'MEM_004',
        memberFullName: 'Ông Phạm Văn Cường',
        branchId: filters.branchId ?? 'BR_CHI_3',
        branchName: 'Chi 3 - Hậu Duệ',
        contributionType: 'InKind',
        receiptNumber: 'HV-20260418-002',
        itemName: 'Heo quay tế tổ & Rượu nếp cái hoa vàng',
        quantity: 2,
        unit: 'mâm',
        estimatedValue: 6000000,
        convertedMonetaryValue: 6000000,
        conversionMethod: 'BtcBenchmark',
        inKindStatus: 'Consumed',
        totalMonetaryValue: 6000000,
      ),
    ];

    final filtered = sampleRows.where((r) {
      if (filters.type != null &&
          r.contributionType.toLowerCase() != filters.type!.toLowerCase()) {
        return false;
      }
      return true;
    }).toList();

    final cashRows = filtered.where((r) => r.isCash).toList();
    final inKindRows = filtered.where((r) => r.isInKind).toList();
    final cashTotal = cashRows.fold<double>(
      0,
      (s, r) => s + r.totalMonetaryValue,
    );
    final inKindTotal = inKindRows.fold<double>(
      0,
      (s, r) => s + r.totalMonetaryValue,
    );

    return ContributionsListReportModel(
      generatedAt: DateTime.now(),
      filters: filters,
      summary: ContributionsReportSummaryModel(
        contributionCount: filtered.length,
        cashCount: cashRows.length,
        inKindCount: inKindRows.length,
        cashTotal: cashTotal,
        inKindTotal: inKindTotal,
        grandTotal: cashTotal + inKindTotal,
      ),
      rows: filtered,
      page: ContributionsReportPageMetaModel(
        page: page,
        size: size,
        totalElements: filtered.length,
        totalPages: filtered.isEmpty ? 0 : 1,
      ),
    );
  }
}
