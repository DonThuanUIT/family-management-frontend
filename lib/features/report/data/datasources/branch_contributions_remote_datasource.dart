import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/api_response.dart';
import '../models/branch_contributions_report_models.dart';

import '../../../../core/l10n/app_translator.dart';

/// Remote data source gọi API Báo cáo Đóng góp theo Nhánh (US-69).
class BranchContributionsRemoteDataSource {
  final Dio _dio;

  const BranchContributionsRemoteDataSource(this._dio);

  Future<BranchContributionsReportModel> getBranchContributions({
    BranchContributionsFiltersModel filters =
        const BranchContributionsFiltersModel(),
  }) async {
    final response = await _dio.get(
      'reports/branch-contributions',
      queryParameters: filters.toQueryParameters(),
    );
    return BranchContributionsReportModel.fromJson(_extractMap(response.data));
  }

  Future<Uint8List> exportBranchContributions({
    BranchContributionsFiltersModel filters =
        const BranchContributionsFiltersModel(),
    String format = 'xlsx',
  }) async {
    final normalized = format.trim().toLowerCase();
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
      throw FormatException(appTr('Không nhận được dữ liệu tệp xuất báo cáo.'));
    }
    return Uint8List.fromList(data);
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
    throw FormatException(appTr('Dữ liệu báo cáo theo nhánh không hợp lệ.'));
  }
}
