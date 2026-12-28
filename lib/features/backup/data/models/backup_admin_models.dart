import 'package:flutter/foundation.dart';

import '../../../../core/utils/formatters.dart';

import '../../../../core/l10n/app_translator.dart';

int _parseInt(Object? raw, {int fallback = 0}) {
  if (raw == null) return fallback;
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  return int.tryParse(raw.toString()) ?? fallback;
}

int? _parseNullableInt(Object? raw) {
  if (raw == null) return null;
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  return int.tryParse(raw.toString());
}

bool? _parseNullableBool(Object? raw) {
  if (raw == null) return null;
  if (raw is bool) return raw;
  final s = raw.toString().trim().toLowerCase();
  if (s == 'true') return true;
  if (s == 'false') return false;
  return null;
}

DateTime? _parseDateTime(Object? raw) {
  if (raw == null) return null;
  final s = raw.toString().trim();
  if (s.isEmpty) return null;
  return DateTime.tryParse(s)?.toLocal();
}

String _formatBytes(int? bytes) {
  if (bytes == null || bytes < 0) return '—';
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  if (bytes < 1024 * 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }
  return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
}

String _formatDuration(int? ms) {
  if (ms == null || ms < 0) return '—';
  if (ms < 1000) return '$ms ms';
  return appTr('${(ms / 1000).toStringAsFixed(2)} giây');
}

String _shortHash(String? hash) {
  final raw = hash?.trim();
  if (raw == null || raw.isEmpty) return '—';
  if (raw.length <= 16) return raw;
  return '${raw.substring(0, 8)}…${raw.substring(raw.length - 8)}';
}

/// Tham số phân trang cho lịch sử sao lưu (`GET /api/v1/admin/backups`).
@immutable
class BackupPageQuery {
  final int page;
  final int size;

  const BackupPageQuery({this.page = 0, this.size = 20});

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is BackupPageQuery && other.page == page && other.size == size;
  }

  @override
  int get hashCode => Object.hash(page, size);
}

/// Kết quả tải tệp sao lưu mã hóa `.ffbk` (AES-256-GCM).
@immutable
class BackupDownloadResult {
  final Uint8List bytes;
  final String fileName;
  final String? sha256Digest;

  const BackupDownloadResult({
    required this.bytes,
    required this.fileName,
    this.sha256Digest,
  });
}

/// Một bản ghi sao lưu trong lịch sử sao lưu hệ thống (US-74).
@immutable
class BackupRunModel {
  final String backupId;
  final String triggerType;
  final String status;
  final String? archiveFormat;
  final String? cipherAlgorithm;
  final String? keyFingerprint;
  final String? fileName;
  final int? fileSizeBytes;
  final int? payloadSizeBytes;
  final String? payloadSha256;
  final String? sha256Digest;
  final int? tableCount;
  final int? rowCount;
  final int? ledgerEntryCount;
  final int? ledgerClanCount;
  final Map<String, String> ledgerHeads;
  final bool? chainValid;
  final int? durationMs;
  final String? requestedBy;
  final String? errorMessage;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final bool downloadable;

  const BackupRunModel({
    required this.backupId,
    required this.triggerType,
    required this.status,
    this.archiveFormat,
    this.cipherAlgorithm,
    this.keyFingerprint,
    this.fileName,
    this.fileSizeBytes,
    this.payloadSizeBytes,
    this.payloadSha256,
    this.sha256Digest,
    this.tableCount,
    this.rowCount,
    this.ledgerEntryCount,
    this.ledgerClanCount,
    this.ledgerHeads = const {},
    this.chainValid,
    this.durationMs,
    this.requestedBy,
    this.errorMessage,
    this.startedAt,
    this.completedAt,
    this.downloadable = false,
  });

  factory BackupRunModel.fromJson(Map<String, dynamic> json) {
    final rawHeads = json['ledgerHeads'];
    final heads = <String, String>{};
    if (rawHeads is Map) {
      rawHeads.forEach((k, v) {
        if (k != null && v != null) {
          heads[k.toString()] = v.toString();
        }
      });
    }

    return BackupRunModel(
      backupId: json['backupId']?.toString() ?? '',
      triggerType: json['triggerType']?.toString() ?? 'MANUAL',
      status: json['status']?.toString() ?? 'RUNNING',
      archiveFormat: json['archiveFormat']?.toString(),
      cipherAlgorithm: json['cipherAlgorithm']?.toString(),
      keyFingerprint: json['keyFingerprint']?.toString(),
      fileName: json['fileName']?.toString(),
      fileSizeBytes: _parseNullableInt(json['fileSizeBytes']),
      payloadSizeBytes: _parseNullableInt(json['payloadSizeBytes']),
      payloadSha256: json['payloadSha256']?.toString(),
      sha256Digest: json['sha256Digest']?.toString(),
      tableCount: _parseNullableInt(json['tableCount']),
      rowCount: _parseNullableInt(json['rowCount']),
      ledgerEntryCount: _parseNullableInt(json['ledgerEntryCount']),
      ledgerClanCount: _parseNullableInt(json['ledgerClanCount']),
      ledgerHeads: heads,
      chainValid: _parseNullableBool(json['chainValid']),
      durationMs: _parseNullableInt(json['durationMs']),
      requestedBy: json['requestedBy']?.toString(),
      errorMessage: json['errorMessage']?.toString(),
      startedAt: _parseDateTime(json['startedAt']),
      completedAt: _parseDateTime(json['completedAt']),
      downloadable: json['downloadable'] == true,
    );
  }

  bool get isCompleted => status.trim().toUpperCase() == 'COMPLETED';
  bool get isFailed => status.trim().toUpperCase() == 'FAILED';
  bool get isPurged => status.trim().toUpperCase() == 'PURGED';
  bool get isRunning => status.trim().toUpperCase() == 'RUNNING';
  bool get canRehearse => isCompleted && downloadable;

  String get triggerTypeLabel => triggerType.trim().toUpperCase() == 'SCHEDULED'
      ? appTr('Định kỳ tự động')
      : appTr('Tạo thủ công');

  String get statusLabel {
    return switch (status.trim().toUpperCase()) {
      'COMPLETED' => appTr('Hoàn tất'),
      'RUNNING' => appTr('Đang chạy'),
      'FAILED' => appTr('Thất bại'),
      'PURGED' => appTr('Đã dọn tệp'),
      _ => status,
    };
  }

  String get formattedFileSize => _formatBytes(fileSizeBytes);
  String get formattedDuration => _formatDuration(durationMs);
  String get shortSha256 => _shortHash(sha256Digest);
  String get formattedStartedAt => startedAt != null
      ? AppFormatters.formatDateTime(startedAt!.toLocal())
      : '—';
}

/// Thông tin tổng quan sao lưu hệ thống (`GET /api/v1/admin/backups/overview`).
@immutable
class BackupOverviewModel {
  final bool encryptionConfigured;
  final bool schedulerEnabled;
  final String? schedule;
  final String? scheduleZone;
  final DateTime? nextScheduledRunAt;
  final BackupRunModel? latestCompleted;
  final BackupRunModel? latestRun;
  final int completedBackupCount;
  final int retentionDays;
  final String? directory;

  const BackupOverviewModel({
    required this.encryptionConfigured,
    required this.schedulerEnabled,
    this.schedule,
    this.scheduleZone,
    this.nextScheduledRunAt,
    this.latestCompleted,
    this.latestRun,
    required this.completedBackupCount,
    required this.retentionDays,
    this.directory,
  });

  factory BackupOverviewModel.fromJson(Map<String, dynamic> json) {
    final latestCompletedJson = json['latestCompleted'];
    final latestRunJson = json['latestRun'];
    return BackupOverviewModel(
      encryptionConfigured: json['encryptionConfigured'] == true,
      schedulerEnabled: json['schedulerEnabled'] == true,
      schedule: json['schedule']?.toString(),
      scheduleZone: json['scheduleZone']?.toString(),
      nextScheduledRunAt: _parseDateTime(json['nextScheduledRunAt']),
      latestCompleted: latestCompletedJson is Map<String, dynamic>
          ? BackupRunModel.fromJson(latestCompletedJson)
          : null,
      latestRun: latestRunJson is Map<String, dynamic>
          ? BackupRunModel.fromJson(latestRunJson)
          : null,
      completedBackupCount: _parseInt(json['completedBackupCount']),
      retentionDays: _parseInt(json['retentionDays'], fallback: 90),
      directory: json['directory']?.toString(),
    );
  }

  String get formattedNextScheduledAt => nextScheduledRunAt != null
      ? AppFormatters.formatDateTime(nextScheduledRunAt!.toLocal())
      : appTr('Chưa lên lịch');
}

/// Trang lịch sử sao lưu (`GET /api/v1/admin/backups?page=&size=`).
@immutable
class BackupPageModel {
  final List<BackupRunModel> items;
  final int page;
  final int size;
  final int totalItems;
  final int totalPages;

  const BackupPageModel({
    required this.items,
    required this.page,
    required this.size,
    required this.totalItems,
    required this.totalPages,
  });

  factory BackupPageModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    return BackupPageModel(
      items: rawItems is List
          ? rawItems
                .whereType<Map<String, dynamic>>()
                .map(BackupRunModel.fromJson)
                .toList()
          : const <BackupRunModel>[],
      page: _parseInt(json['page']),
      size: _parseInt(json['size'], fallback: 20),
      totalItems: _parseInt(json['totalItems']),
      totalPages: _parseInt(json['totalPages']),
    );
  }

  bool get hasPrevious => page > 0;
  bool get hasNext => page + 1 < totalPages;
}

/// Kết quả một lần phục hồi thử an toàn trong schema tạm (`RecoveryRunResponse`).
@immutable
class RecoveryRunModel {
  final String recoveryId;
  final String backupId;
  final String status;
  final String? stagingSchema;
  final bool? integrityOk;
  final bool? decryptionOk;
  final bool? chainValid;
  final int? tableCount;
  final int? rowCount;
  final int? ledgerEntryCount;
  final List<String> mismatches;
  final String? errorMessage;
  final String? requestedBy;
  final DateTime? startedAt;
  final DateTime? completedAt;
  final int? durationMs;

  const RecoveryRunModel({
    required this.recoveryId,
    required this.backupId,
    required this.status,
    this.stagingSchema,
    this.integrityOk,
    this.decryptionOk,
    this.chainValid,
    this.tableCount,
    this.rowCount,
    this.ledgerEntryCount,
    this.mismatches = const [],
    this.errorMessage,
    this.requestedBy,
    this.startedAt,
    this.completedAt,
    this.durationMs,
  });

  factory RecoveryRunModel.fromJson(Map<String, dynamic> json) {
    final rawMismatches = json['mismatches'];
    return RecoveryRunModel(
      recoveryId: json['recoveryId']?.toString() ?? '',
      backupId: json['backupId']?.toString() ?? '',
      status: json['status']?.toString() ?? 'FAILED',
      stagingSchema: json['stagingSchema']?.toString(),
      integrityOk: _parseNullableBool(json['integrityOk']),
      decryptionOk: _parseNullableBool(json['decryptionOk']),
      chainValid: _parseNullableBool(json['chainValid']),
      tableCount: _parseNullableInt(json['tableCount']),
      rowCount: _parseNullableInt(json['rowCount']),
      ledgerEntryCount: _parseNullableInt(json['ledgerEntryCount']),
      mismatches: rawMismatches is List
          ? rawMismatches.map((e) => e.toString()).toList()
          : const <String>[],
      errorMessage: json['errorMessage']?.toString(),
      requestedBy: json['requestedBy']?.toString(),
      startedAt: _parseDateTime(json['startedAt']),
      completedAt: _parseDateTime(json['completedAt']),
      durationMs: _parseNullableInt(json['durationMs']),
    );
  }

  bool get isPassed => status.trim().toUpperCase() == 'PASSED';
  bool get isFailed => status.trim().toUpperCase() == 'FAILED';

  String get statusLabel {
    return switch (status.trim().toUpperCase()) {
      'PASSED' => appTr('Đạt kiểm chứng'),
      'FAILED' => appTr('Phát hiện sai lệch'),
      'RUNNING' => appTr('Đang chạy thử'),
      _ => status,
    };
  }

  String get formattedDuration => _formatDuration(durationMs);
  String get formattedStartedAt => startedAt != null
      ? AppFormatters.formatDateTime(startedAt!.toLocal())
      : '—';
}
