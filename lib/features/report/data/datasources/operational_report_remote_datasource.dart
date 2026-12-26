import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/api_response.dart';
import '../models/operational_report_models.dart';

import '../../../../core/l10n/app_translator.dart';

class OperationalReportRemoteDataSource {
  final Dio dio;
  const OperationalReportRemoteDataSource(this.dio);
  Future<GenealogyReportModel> genealogy(ReportQuery q) async {
    final response = await dio.get(
      'reports/${q.kind}',
      queryParameters: reportParameters(q),
    );
    return ApiResponse.requireData(
      response.data,
      GenealogyReportModel.fromJson,
    );
  }

  Future<TaskProgressReportModel> tasks(ReportQuery q) async {
    final response = await dio.get(
      'reports/task-progress',
      queryParameters: reportParameters(q),
    );
    return ApiResponse.requireData(
      response.data,
      TaskProgressReportModel.fromJson,
    );
  }

  Future<Uint8List> export(ReportQuery q, String format) async {
    final response = await dio.get<List<int>>(
      'reports/${q.kind}/export',
      queryParameters: {...reportParameters(q), 'format': format},
      options: Options(responseType: ResponseType.bytes),
    );
    if (response.data == null || response.data!.isEmpty) {
      throw FormatException(appTr('Máy chủ trả về tệp rỗng.'));
    }
    return Uint8List.fromList(response.data!);
  }
}
