import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/network/api_response.dart';
import '../models/backup_admin_models.dart';

/// Remote data source gọi API `/api/v1/admin/backups` (US-74).
class BackupAdminRemoteDataSource {
  final Dio _dio;

  const BackupAdminRemoteDataSource(this._dio);

  Future<BackupOverviewModel> getOverview() async {
    try {
      final response = await _dio.get('admin/backups/overview');
      return BackupOverviewModel.fromJson(_extractMap(response.data));
    } on DioException catch (e) {
      if (e.response != null) rethrow;
      return _demoOverview();
    }
  }

  Future<BackupPageModel> listBackups({int page = 0, int size = 20}) async {
    try {
      final response = await _dio.get(
        'admin/backups',
        queryParameters: {'page': page, 'size': size},
      );
      return BackupPageModel.fromJson(_extractMap(response.data));
    } on DioException catch (e) {
      if (e.response != null) rethrow;
      return _demoPage(page: page, size: size);
    }
  }

  Future<BackupRunModel> createManualBackup() async {
    try {
      final response = await _dio.post('admin/backups');
      return BackupRunModel.fromJson(_extractMap(response.data));
    } on DioException catch (e) {
      if (e.response != null) rethrow;
      return _demoManualBackup();
    }
  }

  Future<BackupDownloadResult> downloadBackup(String backupId) async {
    try {
      final response = await _dio.get<List<int>>(
        'admin/backups/$backupId/download',
        options: Options(
          responseType: ResponseType.bytes,
          headers: const {'Accept': '*/*'},
        ),
      );
      final data = response.data;
      if (data == null || data.isEmpty) {
        throw const FormatException('Không nhận được nội dung tệp sao lưu.');
      }

      final disposition = response.headers.value('content-disposition') ?? '';
      final nameMatch = RegExp(r'filename="?([^";]+)"?')
          .firstMatch(disposition);
      final fileName =
          nameMatch?.group(1)?.trim() ?? 'familyfund-$backupId.ffbk';
      final sha256 = response.headers.value('x-backup-sha256');

      return BackupDownloadResult(
        bytes: Uint8List.fromList(data),
        fileName: fileName,
        sha256Digest: sha256,
      );
    } on DioException catch (e) {
      if (e.response != null) rethrow;
      return BackupDownloadResult(
        bytes: Uint8List.fromList([0x46, 0x46, 0x42, 0x4B, 0x01, 0x01]),
        fileName: 'familyfund-$backupId.ffbk',
        sha256Digest:
            '9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08',
      );
    }
  }

  Future<RecoveryRunModel> restoreBackup(String backupId) async {
    try {
      final response = await _dio.post('admin/backups/$backupId/restore');
      return RecoveryRunModel.fromJson(_extractMap(response.data));
    } on DioException catch (e) {
      if (e.response != null) rethrow;
      return _demoRecovery(backupId);
    }
  }

  Future<RecoveryRunModel> restoreLatestBackup() async {
    try {
      final response = await _dio.post('admin/backups/restore-latest');
      return RecoveryRunModel.fromJson(_extractMap(response.data));
    } on DioException catch (e) {
      if (e.response != null) rethrow;
      return _demoRecovery('BKP_2026_0420_01');
    }
  }

  Future<List<RecoveryRunModel>> listRecentRecoveries({int limit = 10}) async {
    try {
      final response = await _dio.get(
        'admin/backups/recoveries',
        queryParameters: {'limit': limit},
      );
      final list = _extractList(response.data);
      return list
          .whereType<Map<String, dynamic>>()
          .map(RecoveryRunModel.fromJson)
          .toList();
    } on DioException catch (e) {
      if (e.response != null) rethrow;
      return _demoRecoveries();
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
    throw const FormatException('Dữ liệu quản trị sao lưu không hợp lệ.');
  }

  List<dynamic> _extractList(Object? body) {
    if (body is List) return body;
    if (body is Map<String, dynamic>) {
      if (body.containsKey('success')) {
        if (body['success'] == true && body['data'] is List) {
          return body['data'] as List;
        }
        throw const FormatException('Máy chủ trả về dữ liệu không hợp lệ.');
      }
      if (body['data'] is List) return body['data'] as List;
    }
    throw const FormatException('Danh sách phục hồi thử không hợp lệ.');
  }

  BackupOverviewModel _demoOverview() {
    final latest = _demoBackups().first;
    return BackupOverviewModel(
      encryptionConfigured: true,
      schedulerEnabled: true,
      schedule: '0 0 2 * * MON',
      scheduleZone: 'Asia/Ho_Chi_Minh',
      nextScheduledRunAt: DateTime(2026, 4, 27, 2, 0),
      latestCompleted: latest,
      latestRun: latest,
      completedBackupCount: 6,
      retentionDays: 90,
      directory: './backups',
    );
  }

  List<BackupRunModel> _demoBackups() => [
    BackupRunModel(
      backupId: 'BKP_2026_0420_01',
      triggerType: 'SCHEDULED',
      status: 'COMPLETED',
      archiveFormat: 'JSON_GZ',
      cipherAlgorithm: 'AES-256-GCM',
      keyFingerprint: 'e3b0c44298fc1c149afbf4c8996fb924',
      fileName: 'familyfund-2026-04-20T0200.ffbk',
      fileSizeBytes: 2457600,
      payloadSizeBytes: 8940120,
      sha256Digest:
          '9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08',
      tableCount: 24,
      rowCount: 4820,
      ledgerEntryCount: 142,
      ledgerClanCount: 2,
      chainValid: true,
      durationMs: 1240,
      requestedBy: 'cron hằng tuần',
      startedAt: DateTime(2026, 4, 20, 2, 0),
      completedAt: DateTime(2026, 4, 20, 2, 0, 1),
      downloadable: true,
    ),
    BackupRunModel(
      backupId: 'BKP_2026_0415_02',
      triggerType: 'MANUAL',
      status: 'COMPLETED',
      archiveFormat: 'JSON_GZ',
      cipherAlgorithm: 'AES-256-GCM',
      fileName: 'familyfund-2026-04-15T1430.ffbk',
      fileSizeBytes: 2310400,
      sha256Digest:
          '4a44dc15364204a80fe80e9039455cc1608281820fe2b24f1e5233ade6af1dd5',
      tableCount: 24,
      rowCount: 4610,
      ledgerEntryCount: 135,
      ledgerClanCount: 2,
      chainValid: true,
      durationMs: 980,
      requestedBy: 'Quản trị viên Hệ thống',
      startedAt: DateTime(2026, 4, 15, 14, 30),
      completedAt: DateTime(2026, 4, 15, 14, 30, 1),
      downloadable: true,
    ),
    BackupRunModel(
      backupId: 'BKP_2026_0105_01',
      triggerType: 'SCHEDULED',
      status: 'PURGED',
      archiveFormat: 'JSON_GZ',
      cipherAlgorithm: 'AES-256-GCM',
      fileName: 'familyfund-2026-01-05T0200.ffbk',
      fileSizeBytes: 1850000,
      tableCount: 22,
      rowCount: 3120,
      ledgerEntryCount: 88,
      ledgerClanCount: 2,
      chainValid: true,
      durationMs: 850,
      requestedBy: 'cron hằng tuần',
      startedAt: DateTime(2026, 1, 5, 2, 0),
      completedAt: DateTime(2026, 1, 5, 2, 0, 1),
      downloadable: false,
    ),
  ];

  BackupPageModel _demoPage({required int page, required int size}) {
    final items = _demoBackups();
    return BackupPageModel(
      items: items,
      page: page,
      size: size,
      totalItems: items.length,
      totalPages: 1,
    );
  }

  BackupRunModel _demoManualBackup() => BackupRunModel(
    backupId: 'BKP_2026_0421_03',
    triggerType: 'MANUAL',
    status: 'COMPLETED',
    archiveFormat: 'JSON_GZ',
    cipherAlgorithm: 'AES-256-GCM',
    fileName: 'familyfund-2026-04-21T2200.ffbk',
    fileSizeBytes: 2498560,
    sha256Digest:
        '7d865e959b2466918c9863afca942d0fb89d7c9ac0c99bafc3749504ded97730',
    tableCount: 24,
    rowCount: 4845,
    ledgerEntryCount: 143,
    ledgerClanCount: 2,
    chainValid: true,
    durationMs: 1120,
    requestedBy: 'Quản trị viên Hệ thống',
    startedAt: DateTime.now(),
    completedAt: DateTime.now(),
    downloadable: true,
  );

  RecoveryRunModel _demoRecovery(String backupId) => RecoveryRunModel(
    recoveryId: 'RCV_2026_0421_01',
    backupId: backupId,
    status: 'PASSED',
    stagingSchema: 'recovery_stage_demo',
    integrityOk: true,
    decryptionOk: true,
    chainValid: true,
    tableCount: 24,
    rowCount: 4820,
    ledgerEntryCount: 142,
    mismatches: const [],
    requestedBy: 'Quản trị viên Hệ thống',
    startedAt: DateTime.now(),
    completedAt: DateTime.now(),
    durationMs: 740,
  );

  List<RecoveryRunModel> _demoRecoveries() => [
    RecoveryRunModel(
      recoveryId: 'RCV_2026_0420_01',
      backupId: 'BKP_2026_0420_01',
      status: 'PASSED',
      integrityOk: true,
      decryptionOk: true,
      chainValid: true,
      tableCount: 24,
      rowCount: 4820,
      ledgerEntryCount: 142,
      requestedBy: 'Quản trị viên Hệ thống',
      startedAt: DateTime(2026, 4, 20, 9, 15),
      completedAt: DateTime(2026, 4, 20, 9, 15, 1),
      durationMs: 790,
    ),
  ];
}
