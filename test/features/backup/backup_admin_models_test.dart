import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/features/backup/data/models/backup_admin_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BackupAdminModels & RBAC Tests (US-74)', () {
    test('fromJson parses BackupOverviewModel, BackupPageModel, BackupRunModel, and RecoveryRunModel', () {
      final overview = BackupOverviewModel.fromJson({
        'encryptionConfigured': true,
        'schedulerEnabled': true,
        'schedule': '0 0 2 * * MON',
        'scheduleZone': 'Asia/Ho_Chi_Minh',
        'nextScheduledRunAt': '2026-04-27T02:00:00Z',
        'completedBackupCount': 6,
        'retentionDays': 90,
        'directory': './backups',
        'latestCompleted': {
          'backupId': 'BKP_2026_0420_01',
          'triggerType': 'SCHEDULED',
          'status': 'COMPLETED',
          'archiveFormat': 'JSON_GZ',
          'cipherAlgorithm': 'AES-256-GCM',
          'keyFingerprint': 'e3b0c44298fc1c14',
          'fileName': 'familyfund-2026-04-20.ffbk',
          'fileSizeBytes': 2097152,
          'sha256Digest': '9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08',
          'tableCount': 24,
          'rowCount': 4820,
          'ledgerEntryCount': 142,
          'ledgerClanCount': 2,
          'ledgerHeads': {'CLAN_1': 'abcd'},
          'chainValid': true,
          'durationMs': 1250,
          'requestedBy': 'cron hằng tuần',
          'startedAt': '2026-04-20T02:00:00Z',
          'downloadable': true,
        },
      });

      expect(overview.encryptionConfigured, isTrue);
      expect(overview.schedulerEnabled, isTrue);
      expect(overview.completedBackupCount, 6);
      expect(overview.retentionDays, 90);
      expect(overview.latestCompleted, isNotNull);
      expect(overview.latestCompleted!.canRehearse, isTrue);
      expect(overview.latestCompleted!.formattedFileSize, '2.00 MB');
      expect(overview.latestCompleted!.formattedDuration, '1.25 giây');
      expect(overview.latestCompleted!.shortSha256, '9f86d081…b0f00a08');

      final page = BackupPageModel.fromJson({
        'items': [
          {
            'backupId': 'BKP_02',
            'triggerType': 'MANUAL',
            'status': 'FAILED',
            'errorMessage': 'Hết dung lượng',
            'downloadable': false,
          },
          {
            'backupId': 'BKP_03',
            'triggerType': 'SCHEDULED',
            'status': 'PURGED',
            'downloadable': false,
          },
        ],
        'page': 1,
        'size': 20,
        'totalItems': 45,
        'totalPages': 3,
      });

      expect(page.items.length, 2);
      expect(page.items[0].isFailed, isTrue);
      expect(page.items[0].statusLabel, 'Thất bại');
      expect(page.items[0].canRehearse, isFalse);
      expect(page.items[1].isPurged, isTrue);
      expect(page.items[1].statusLabel, 'Đã dọn tệp');
      expect(page.hasPrevious, isTrue);
      expect(page.hasNext, isTrue);

      final recoveryFailed = RecoveryRunModel.fromJson({
        'recoveryId': 'RCV_FAIL_01',
        'backupId': 'BKP_01',
        'status': 'FAILED',
        'integrityOk': true,
        'decryptionOk': true,
        'chainValid': false,
        'tableCount': 24,
        'rowCount': 4819,
        'ledgerEntryCount': 142,
        'mismatches': ['Table events: expected 12, staged 11'],
        'durationMs': 840,
      });

      expect(recoveryFailed.isPassed, isFalse);
      expect(recoveryFailed.isFailed, isTrue);
      expect(recoveryFailed.statusLabel, 'Phát hiện sai lệch');
      expect(recoveryFailed.mismatches.length, 1);
      expect(recoveryFailed.formattedDuration, '840 ms');
    });

    test('RBAC: canManageDatabaseBackups strictly restricts to ROLE_ADMIN', () {
      const admin = DualRbacSession(
        accountId: 'A1',
        memberId: 'M1',
        fullName: 'Quản trị',
        branchName: 'Chi Gốc',
        globalRoles: {SystemRole.roleAdmin},
      );
      const clanHead = DualRbacSession(
        accountId: 'A2',
        memberId: 'M2',
        fullName: 'Trưởng Tộc',
        branchName: 'Chi Gốc',
        globalRoles: {SystemRole.roleClanHead},
      );
      const branchHead = DualRbacSession(
        accountId: 'A3',
        memberId: 'M3',
        fullName: 'Trưởng Chi',
        branchName: 'Chi 2',
        managedBranchId: 'BR_2',
        globalRoles: {SystemRole.roleBranchHead},
      );
      const member = DualRbacSession(
        accountId: 'A4',
        memberId: 'M4',
        fullName: 'Thành viên',
        branchName: 'Chi 2',
        globalRoles: {SystemRole.roleMember},
      );

      expect(admin.canManageDatabaseBackups, isTrue);
      expect(clanHead.canManageDatabaseBackups, isFalse);
      expect(branchHead.canManageDatabaseBackups, isFalse);
      expect(member.canManageDatabaseBackups, isFalse);
    });
  });
}
