import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/api_response.dart';
import '../../presentation/utils/branch_contributions_pdf_fallback.dart';
import '../models/branch_contributions_report_models.dart';

/// Remote data source gọi API Báo cáo Đóng góp theo Nhánh (US-69).
class BranchContributionsRemoteDataSource {
  final Dio _dio;

  const BranchContributionsRemoteDataSource(this._dio);

  Future<BranchContributionsReportModel> getBranchContributions({
    BranchContributionsFiltersModel filters =
        const BranchContributionsFiltersModel(),
  }) async {
    try {
      final response = await _dio.get(
        'reports/branch-contributions',
        queryParameters: filters.toQueryParameters(),
      );
      return BranchContributionsReportModel.fromJson(
        _extractMap(response.data),
      );
    } on DioException catch (e) {
      if (e.response != null) rethrow;
      return _buildOfflineDemoReport(filters: filters);
    }
  }

  Future<Uint8List> exportBranchContributions({
    BranchContributionsFiltersModel filters =
        const BranchContributionsFiltersModel(),
    String format = 'xlsx',
  }) async {
    final normalized = format.trim().toLowerCase();
    try {
      final response = await _dio.get<List<int>>(
        'reports/branch-contributions/export',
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
        return BranchContributionsPdfFallback.buildCsv(demoReport);
      }
      if (normalized == 'pdf') {
        return BranchContributionsPdfFallback.buildPdf(demoReport);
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
    throw const FormatException('Dữ liệu báo cáo theo nhánh không hợp lệ.');
  }

  BranchContributionsReportModel _buildOfflineDemoReport({
    BranchContributionsFiltersModel filters =
        const BranchContributionsFiltersModel(),
  }) {
    const branches = [
      BranchContributionRowModel(
        branchId: 'BR_T1',
        branchName: 'Chi Nhất (Ngành Trưởng)',
        parentBranchId: null,
        generationLevel: 1,
        depth: 0,
        leaf: false,
        childBranchCount: 2,
        directMemberCount: 18,
        directContributingMemberCount: 14,
        directContributionCount: 16,
        directCashAmount: 24000000,
        directInKindAmount: 6000000,
        directTotalAmount: 30000000,
        descendantsCashAmount: 19500000,
        descendantsInKindAmount: 8500000,
        descendantsTotalAmount: 28000000,
        recursiveCashAmount: 43500000,
        recursiveInKindAmount: 14500000,
        recursiveTotalAmount: 58000000,
        sharePercent: 60.42,
        rank: 1,
      ),
      BranchContributionRowModel(
        branchId: 'BR_T2_HAI',
        branchName: 'Chi Nhì (Phái Trung)',
        parentBranchId: null,
        generationLevel: 1,
        depth: 0,
        leaf: false,
        childBranchCount: 1,
        directMemberCount: 15,
        directContributingMemberCount: 11,
        directContributionCount: 12,
        directCashAmount: 20000000,
        directInKindAmount: 4000000,
        directTotalAmount: 24000000,
        descendantsCashAmount: 10000000,
        descendantsInKindAmount: 4000000,
        descendantsTotalAmount: 14000000,
        recursiveCashAmount: 30000000,
        recursiveInKindAmount: 8000000,
        recursiveTotalAmount: 38000000,
        sharePercent: 39.58,
        rank: 2,
      ),
      BranchContributionRowModel(
        branchId: 'BR_T1_PHU_A',
        branchName: 'Nhánh 1A - Phủ Đường',
        parentBranchId: 'BR_T1',
        generationLevel: 2,
        depth: 1,
        leaf: false,
        childBranchCount: 1,
        directMemberCount: 10,
        directContributingMemberCount: 8,
        directContributionCount: 9,
        directCashAmount: 11500000,
        directInKindAmount: 5500000,
        directTotalAmount: 17000000,
        descendantsCashAmount: 4500000,
        descendantsInKindAmount: 1500000,
        descendantsTotalAmount: 6000000,
        recursiveCashAmount: 16000000,
        recursiveInKindAmount: 7000000,
        recursiveTotalAmount: 23000000,
        sharePercent: 23.96,
        rank: 3,
      ),
      BranchContributionRowModel(
        branchId: 'BR_T2_CON',
        branchName: 'Nhánh 2A - Hậu Duệ',
        parentBranchId: 'BR_T2_HAI',
        generationLevel: 2,
        depth: 1,
        leaf: true,
        childBranchCount: 0,
        directMemberCount: 9,
        directContributingMemberCount: 6,
        directContributionCount: 6,
        directCashAmount: 10000000,
        directInKindAmount: 4000000,
        directTotalAmount: 14000000,
        descendantsCashAmount: 0,
        descendantsInKindAmount: 0,
        descendantsTotalAmount: 0,
        recursiveCashAmount: 10000000,
        recursiveInKindAmount: 4000000,
        recursiveTotalAmount: 14000000,
        sharePercent: 14.58,
        rank: 4,
      ),
      BranchContributionRowModel(
        branchId: 'BR_T1_PHU_B',
        branchName: 'Nhánh 1B - Chi Đông',
        parentBranchId: 'BR_T1',
        generationLevel: 2,
        depth: 1,
        leaf: true,
        childBranchCount: 0,
        directMemberCount: 6,
        directContributingMemberCount: 3,
        directContributionCount: 3,
        directCashAmount: 3500000,
        directInKindAmount: 1500000,
        directTotalAmount: 5000000,
        descendantsCashAmount: 0,
        descendantsInKindAmount: 0,
        descendantsTotalAmount: 0,
        recursiveCashAmount: 3500000,
        recursiveInKindAmount: 1500000,
        recursiveTotalAmount: 5000000,
        sharePercent: 5.21,
        rank: 6,
      ),
      BranchContributionRowModel(
        branchId: 'BR_T1_PHU_A1',
        branchName: 'Tiểu chi 1A-1',
        parentBranchId: 'BR_T1_PHU_A',
        generationLevel: 3,
        depth: 2,
        leaf: true,
        childBranchCount: 0,
        directMemberCount: 5,
        directContributingMemberCount: 4,
        directContributionCount: 4,
        directCashAmount: 4500000,
        directInKindAmount: 1500000,
        directTotalAmount: 6000000,
        descendantsCashAmount: 0,
        descendantsInKindAmount: 0,
        descendantsTotalAmount: 0,
        recursiveCashAmount: 4500000,
        recursiveInKindAmount: 1500000,
        recursiveTotalAmount: 6000000,
        sharePercent: 6.25,
        rank: 5,
      ),
    ];

    return BranchContributionsReportModel(
      generatedAt: DateTime.now(),
      filters: filters,
      summary: const BranchContributionsSummaryModel(
        branchCount: 6,
        contributingBranchCount: 6,
        clanCashAmount: 73500000,
        clanInKindAmount: 22500000,
        clanTotalAmount: 96000000,
        averagePerBranch: 16000000,
        topBranchId: 'BR_T1',
        topBranchName: 'Chi Nhất (Ngành Trưởng)',
        topBranchAmount: 58000000,
      ),
      branches: branches,
    );
  }
}
