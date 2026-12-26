import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/api_response.dart';
import '../models/backup_admin_models.dart';

import '../../../../core/l10n/app_translator.dart';

/// Remote data source gọi API `/api/v1/admin/backups` (US-74).
class BackupAdminRemoteDataSource {
  final Dio _dio;

  const BackupAdminRemoteDataSource(this._dio);

  Future<BackupOverviewModel> getOverview() async {
    final response = await _dio.get('admin/backups/overview');
    return BackupOverviewModel.fromJson(_extractMap(response.data));
  }

  Future<BackupPageModel> listBackups({int page = 0, int size = 20}) async {
    final response = await _dio.get(
      'admin/backups',
      queryParameters: {'page': page, 'size': size},
    );
    return BackupPageModel.fromJson(_extractMap(response.data));
  }

  Future<BackupRunModel> createManualBackup() async {
    final response = await _dio.post('admin/backups');
    return BackupRunModel.fromJson(_extractMap(response.data));
  }

  Future<BackupDownloadResult> downloadBackup(String backupId) async {
    final response = await _dio.get<List<int>>(
      'admin/backups/$backupId/download',
      options: Options(
        responseType: ResponseType.bytes,
        headers: const {'Accept': '*/*'},
      ),
    );
    final data = response.data;
    if (data == null || data.isEmpty) {
      throw FormatException(appTr('Không nhận được nội dung tệp sao lưu.'));
    }

    final disposition = response.headers.value('content-disposition') ?? '';
    final nameMatch = RegExp(r'filename="?([^";]+)"?').firstMatch(disposition);
    final fileName = nameMatch?.group(1)?.trim() ?? 'familyfund-$backupId.ffbk';
    final sha256 = response.headers.value('x-backup-sha256');

    return BackupDownloadResult(
      bytes: Uint8List.fromList(data),
      fileName: fileName,
      sha256Digest: sha256,
    );
  }

  Future<RecoveryRunModel> restoreBackup(String backupId) async {
    final response = await _dio.post('admin/backups/$backupId/restore');
    return RecoveryRunModel.fromJson(_extractMap(response.data));
  }

  Future<RecoveryRunModel> restoreLatestBackup() async {
    final response = await _dio.post('admin/backups/restore-latest');
    return RecoveryRunModel.fromJson(_extractMap(response.data));
  }

  Future<List<RecoveryRunModel>> listRecentRecoveries({int limit = 10}) async {
    final response = await _dio.get(
      'admin/backups/recoveries',
      queryParameters: {'limit': limit},
    );
    final list = _extractList(response.data);
    return list
        .whereType<Map<String, dynamic>>()
        .map(RecoveryRunModel.fromJson)
        .toList();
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
    throw FormatException(appTr('Dữ liệu quản trị sao lưu không hợp lệ.'));
  }

  List<dynamic> _extractList(Object? body) {
    if (body is List) return body;
    if (body is Map<String, dynamic>) {
      if (body.containsKey('success')) {
        if (body['success'] == true && body['data'] is List) {
          return body['data'] as List;
        }
        throw FormatException(appTr('Máy chủ trả về dữ liệu không hợp lệ.'));
      }
      if (body['data'] is List) return body['data'] as List;
    }
    throw FormatException(appTr('Danh sách phục hồi thử không hợp lệ.'));
  }
}
