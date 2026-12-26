import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/api_response.dart';
import '../models/annual_fund_flow_report_models.dart';

import '../../../../core/l10n/app_translator.dart';

/// Remote data source gọi API Báo cáo Sức khỏe Tài chính Dòng họ (US-71).
class AnnualFundFlowRemoteDataSource {
  final Dio _dio;

  const AnnualFundFlowRemoteDataSource(this._dio);

  Future<AnnualFundFlowReportModel> getAnnualFundFlow({
    AnnualFundFlowFiltersModel filters = const AnnualFundFlowFiltersModel(),
  }) async {
    final response = await _dio.get(
      'reports/annual-fund-flow',
      queryParameters: filters.toQueryParameters(),
    );
    return AnnualFundFlowReportModel.fromJson(_extractMap(response.data));
  }

  Future<Uint8List> exportAnnualFundFlow({
    AnnualFundFlowFiltersModel filters = const AnnualFundFlowFiltersModel(),
    String format = 'xlsx',
  }) async {
    final normalized = format.trim().toLowerCase();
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
    throw FormatException(
      appTr('Dữ liệu báo cáo sức khỏe tài chính không hợp lệ.'),
    );
  }
}
