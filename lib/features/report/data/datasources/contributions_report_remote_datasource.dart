import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/api_response.dart';
import '../models/contributions_list_report_models.dart';

import '../../../../core/l10n/app_translator.dart';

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
    final response = await _dio.get(
      'reports/contributions-list',
      queryParameters: filters.toQueryParameters(page: page, size: size),
    );
    return ContributionsListReportModel.fromJson(_extractMap(response.data));
  }

  Future<Uint8List> exportContributionsList({
    ContributionsReportFiltersModel filters =
        const ContributionsReportFiltersModel(),
    String format = 'xlsx',
  }) async {
    final normalized = format.trim().toLowerCase();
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
    throw FormatException(appTr('Dữ liệu báo cáo đóng góp không hợp lệ.'));
  }
}
