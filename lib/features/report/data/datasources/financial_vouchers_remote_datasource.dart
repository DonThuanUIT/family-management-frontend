import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/api_response.dart';
import '../models/financial_vouchers_report_models.dart';

import '../../../../core/l10n/app_translator.dart';

/// Remote data source gọi API Báo cáo Chứng từ Tài chính Sự kiện (US-70).
class FinancialVouchersRemoteDataSource {
  final Dio _dio;

  const FinancialVouchersRemoteDataSource(this._dio);

  Future<FinancialVouchersReportModel> getFinancialVouchers({
    required FinancialVouchersQuery query,
  }) async {
    final response = await _dio.get(
      'reports/financial-vouchers',
      queryParameters: query.toQueryParameters(),
    );
    return FinancialVouchersReportModel.fromJson(_extractMap(response.data));
  }

  Future<Uint8List> exportFinancialVouchers({
    required FinancialVouchersQuery query,
    String format = 'xlsx',
  }) async {
    final normalized = format.trim().toLowerCase();
    final response = await _dio.get<List<int>>(
      'reports/financial-vouchers/export',
      queryParameters: query.toQueryParameters(
        format: normalized,
        includePaging: false,
      ),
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
      appTr('Dữ liệu báo cáo chứng từ tài chính không hợp lệ.'),
    );
  }
}
