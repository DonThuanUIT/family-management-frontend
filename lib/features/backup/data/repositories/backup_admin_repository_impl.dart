import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../domain/repositories/backup_admin_repository.dart';
import '../datasources/backup_admin_remote_datasource.dart';
import '../models/backup_admin_models.dart';

class BackupAdminRepositoryImpl implements BackupAdminRepository {
  final BackupAdminRemoteDataSource _remoteDataSource;

  const BackupAdminRepositoryImpl(this._remoteDataSource);

  @override
  Future<BackupOverviewModel> getOverview() => _remoteDataSource.getOverview();

  @override
  Future<BackupPageModel> listBackups({int page = 0, int size = 20}) {
    return _remoteDataSource.listBackups(page: page, size: size);
  }

  @override
  Future<BackupRunModel> createManualBackup() =>
      _remoteDataSource.createManualBackup();

  @override
  Future<BackupDownloadResult> downloadBackup(String backupId) =>
      _remoteDataSource.downloadBackup(backupId);

  @override
  Future<RecoveryRunModel> restoreBackup(String backupId) =>
      _remoteDataSource.restoreBackup(backupId);

  @override
  Future<RecoveryRunModel> restoreLatestBackup() =>
      _remoteDataSource.restoreLatestBackup();

  @override
  Future<List<RecoveryRunModel>> listRecentRecoveries({int limit = 10}) =>
      _remoteDataSource.listRecentRecoveries(limit: limit);
}

final backupAdminRemoteDataSourceProvider =
    Provider<BackupAdminRemoteDataSource>((ref) {
      return BackupAdminRemoteDataSource(ref.watch(dioClientProvider));
    });

final backupAdminRepositoryProvider = Provider<BackupAdminRepository>((ref) {
  return BackupAdminRepositoryImpl(
    ref.watch(backupAdminRemoteDataSourceProvider),
  );
});
