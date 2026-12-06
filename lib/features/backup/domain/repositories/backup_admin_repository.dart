import '../../data/models/backup_admin_models.dart';

/// Hợp đồng truy vấn và thao tác Sao lưu & Phục hồi CSDL cho Admin (US-74).
abstract class BackupAdminRepository {
  Future<BackupOverviewModel> getOverview();

  Future<BackupPageModel> listBackups({int page = 0, int size = 20});

  Future<BackupRunModel> createManualBackup();

  Future<BackupDownloadResult> downloadBackup(String backupId);

  Future<RecoveryRunModel> restoreBackup(String backupId);

  Future<RecoveryRunModel> restoreLatestBackup();

  Future<List<RecoveryRunModel>> listRecentRecoveries({int limit = 10});
}
