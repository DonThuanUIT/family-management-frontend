import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/api_response.dart';
import '../models/event_transparency_report_models.dart';

import '../../../../core/l10n/app_translator.dart';

/// Remote data source gọi trực tiếp API Báo Cáo Thu Chi Minh Bạch (US-14).
class EventTransparencyRemoteDataSource {
  final Dio _dio;

  const EventTransparencyRemoteDataSource(this._dio);

  Future<EventTransparencyReportModel> getTransparencyReport(
    String eventId,
  ) async {
    final response = await _dio.get(
      'events/${Uri.encodeComponent(eventId)}/transparency-report',
    );
    return EventTransparencyReportModel.fromJson(_extractMap(response.data));
  }

  Future<Uint8List> exportTransparencyReport(
    String eventId, {
    String format = 'pdf',
  }) async {
    final normalized = format.trim().toLowerCase();
    final response = await _dio.get<List<int>>(
      'events/${Uri.encodeComponent(eventId)}/transparency-report/export',
      queryParameters: {'format': normalized},
      options: Options(
        responseType: ResponseType.bytes,
        headers: const {'Accept': '*/*'},
      ),
    );
    final data = response.data;
    if (data == null || data.isEmpty) {
      throw FormatException(appTr('Không nhận được dữ liệu tệp báo cáo.'));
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
    throw FormatException(appTr('Dữ liệu báo cáo minh bạch không hợp lệ.'));
  }
}
