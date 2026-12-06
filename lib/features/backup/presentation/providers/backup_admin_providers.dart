import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/backup_admin_models.dart';
import '../../data/repositories/backup_admin_repository_impl.dart';

final backupOverviewProvider = FutureProvider.autoDispose<BackupOverviewModel>((
  ref,
) async {
  final repo = ref.watch(backupAdminRepositoryProvider);
  return repo.getOverview();
});

final backupHistoryPageProvider = FutureProvider.autoDispose
    .family<BackupPageModel, BackupPageQuery>((ref, query) async {
      final repo = ref.watch(backupAdminRepositoryProvider);
      return repo.listBackups(page: query.page, size: query.size);
    });

final recentRecoveriesProvider =
    FutureProvider.autoDispose<List<RecoveryRunModel>>((ref) async {
      final repo = ref.watch(backupAdminRepositoryProvider);
      return repo.listRecentRecoveries(limit: 10);
    });
