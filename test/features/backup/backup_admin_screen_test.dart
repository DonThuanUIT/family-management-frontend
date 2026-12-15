import 'dart:typed_data';

import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/features/backup/data/models/backup_admin_models.dart';
import 'package:familyfund_app/features/backup/data/repositories/backup_admin_repository_impl.dart';
import 'package:familyfund_app/features/backup/domain/repositories/backup_admin_repository.dart';
import 'package:familyfund_app/features/backup/presentation/screens/backup_admin_screen.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeBackupAdminRepository implements BackupAdminRepository {
  bool encryptionConfigured = true;
  bool failRecoveries = false;
  int createManualCalls = 0;
  final List<String> downloadedIds = [];
  int restoreLatestCalls = 0;
  final List<String> restoredIds = [];
  bool calledGetOverview = false;

  BackupRunModel get _latestBackup => BackupRunModel(
    backupId: 'BKP_2026_0420_01',
    triggerType: 'SCHEDULED',
    status: 'COMPLETED',
    archiveFormat: 'JSON_GZ',
    cipherAlgorithm: 'AES-256-GCM',
    fileName: 'familyfund-2026-04-20.ffbk',
    fileSizeBytes: 2457600,
    sha256Digest:
        '9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08',
    tableCount: 24,
    rowCount: 4820,
    ledgerEntryCount: 142,
    chainValid: true,
    durationMs: 1240,
    requestedBy: 'cron hằng tuần',
    startedAt: DateTime(2026, 4, 20, 2, 0),
    downloadable: true,
  );

  @override
  Future<BackupOverviewModel> getOverview() async {
    calledGetOverview = true;
    return BackupOverviewModel(
      encryptionConfigured: encryptionConfigured,
      schedulerEnabled: true,
      schedule: '0 0 2 * * MON',
      scheduleZone: 'Asia/Ho_Chi_Minh',
      nextScheduledRunAt: DateTime(2026, 4, 27, 2, 0),
      latestCompleted: encryptionConfigured ? _latestBackup : null,
      latestRun: encryptionConfigured ? _latestBackup : null,
      completedBackupCount: encryptionConfigured ? 6 : 0,
      retentionDays: 90,
      directory: './backups',
    );
  }

  @override
  Future<BackupPageModel> listBackups({int page = 0, int size = 20}) async {
    final items = encryptionConfigured
        ? [
            _latestBackup,
            BackupRunModel(
              backupId: 'BKP_2026_0105_01',
              triggerType: 'MANUAL',
              status: 'PURGED',
              fileName: 'familyfund-2026-01-05.ffbk',
              fileSizeBytes: 1850000,
              tableCount: 22,
              rowCount: 3120,
              ledgerEntryCount: 88,
              chainValid: true,
              durationMs: 850,
              requestedBy: 'Admin',
              startedAt: DateTime(2026, 1, 5, 2, 0),
              downloadable: false,
            ),
          ]
        : const <BackupRunModel>[];
    return BackupPageModel(
      items: items,
      page: page,
      size: size,
      totalItems: items.length,
      totalPages: items.isEmpty ? 0 : 1,
    );
  }

  @override
  Future<BackupRunModel> createManualBackup() async {
    createManualCalls++;
    return BackupRunModel(
      backupId: 'BKP_2026_0421_NEW',
      triggerType: 'MANUAL',
      status: 'COMPLETED',
      fileName: 'familyfund-2026-04-21.ffbk',
      fileSizeBytes: 2500000,
      chainValid: true,
      durationMs: 900,
      startedAt: DateTime(2026, 4, 21, 10, 0),
      downloadable: true,
    );
  }

  @override
  Future<BackupDownloadResult> downloadBackup(String backupId) async {
    downloadedIds.add(backupId);
    return BackupDownloadResult(
      bytes: Uint8List.fromList([0x46, 0x46, 0x42, 0x4B]),
      fileName: 'familyfund-$backupId.ffbk',
      sha256Digest: '9f86d081',
    );
  }

  @override
  Future<RecoveryRunModel> restoreBackup(String backupId) async {
    restoredIds.add(backupId);
    return RecoveryRunModel(
      recoveryId: 'RCV_SPECIFIC_01',
      backupId: backupId,
      status: 'PASSED',
      integrityOk: true,
      decryptionOk: true,
      chainValid: true,
      tableCount: 24,
      rowCount: 4820,
      ledgerEntryCount: 142,
      durationMs: 750,
    );
  }

  @override
  Future<RecoveryRunModel> restoreLatestBackup() async {
    restoreLatestCalls++;
    return const RecoveryRunModel(
      recoveryId: 'RCV_LATEST_01',
      backupId: 'BKP_2026_0420_01',
      status: 'PASSED',
      integrityOk: true,
      decryptionOk: true,
      chainValid: true,
      tableCount: 24,
      rowCount: 4820,
      ledgerEntryCount: 142,
      durationMs: 710,
    );
  }

  @override
  Future<List<RecoveryRunModel>> listRecentRecoveries({int limit = 10}) async {
    if (failRecoveries) {
      throw Exception('Mất kết nối máy chủ');
    }
    return [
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
        startedAt: DateTime(2026, 4, 20, 9, 15),
        durationMs: 790,
      ),
    ];
  }
}

class _AdminSession extends DualRbacSessionNotifier {
  @override
  DualRbacSession build() => const DualRbacSession(
    accountId: 'ACC_ADM',
    memberId: 'MEM_ADM',
    fullName: 'Quản Trị Viên',
    branchName: 'Chi Gốc',
    globalRoles: {SystemRole.roleAdmin},
  );
}

class _ClanHeadSession extends DualRbacSessionNotifier {
  @override
  DualRbacSession build() => const DualRbacSession(
    accountId: 'ACC_CH',
    memberId: 'MEM_CH',
    fullName: 'Trưởng Tộc',
    branchName: 'Chi Gốc',
    globalRoles: {SystemRole.roleClanHead},
  );
}

class _MemberSession extends DualRbacSessionNotifier {
  @override
  DualRbacSession build() => const DualRbacSession(
    accountId: 'ACC_MEM',
    memberId: 'MEM_01',
    fullName: 'Thành Viên',
    branchName: 'Chi 2',
    globalRoles: {SystemRole.roleMember},
  );
}

Future<void> _pumpBackupScreen(
  WidgetTester tester, {
  required _FakeBackupAdminRepository repo,
  required DualRbacSessionNotifier Function() sessionBuilder,
  required Size viewportSize,
  SaveBackupArchiveCallback? onSaveBackupFile,
}) async {
  tester.view.physicalSize = viewportSize;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        backupAdminRepositoryProvider.overrideWithValue(repo),
        dualRbacSessionProvider.overrideWith(sessionBuilder),
      ],
      child: MaterialApp(
        home: BackupAdminScreen(onSaveBackupFile: onSaveBackupFile),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Mobile (390x844) renders overview KPIs, backup cards, and recovery rehearsals without overflow',
    (tester) async {
      final repo = _FakeBackupAdminRepository();

      await _pumpBackupScreen(
        tester,
        repo: repo,
        sessionBuilder: _AdminSession.new,
        viewportSize: const Size(390, 844),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Quản Trị Sao Lưu & Phục Hồi'), findsOneWidget);
      expect(find.text('Mã hóa AES-256-GCM đang hoạt động'), findsOneWidget);
      expect(find.text('Tạo Sao Lưu Thủ Công'), findsOneWidget);
      expect(find.text('Phục Hồi An Toàn Gần Nhất'), findsOneWidget);
      expect(find.text('BKP_2026_0420_01'), findsOneWidget);
      expect(find.text('Nhật Ký Diễn Tập Phục Hồi An Toàn'), findsOneWidget);
    },
  );

  testWidgets(
    'Desktop (1440x900) renders Table, creates manual backup, downloads .ffbk file, and runs safe recovery rehearsal',
    (tester) async {
      final repo = _FakeBackupAdminRepository();
      final savedExtensions = <String>[];
      final savedMimeTypes = <MimeType>[];

      await _pumpBackupScreen(
        tester,
        repo: repo,
        sessionBuilder: _AdminSession.new,
        viewportSize: const Size(1440, 900),
        onSaveBackupFile: (bytes, baseName, ext, mimeType) async {
          savedExtensions.add(ext);
          savedMimeTypes.add(mimeType);
        },
      );

      expect(tester.takeException(), isNull);
      expect(find.byType(Table), findsOneWidget);

      // Tạo sao lưu thủ công
      await tester.tap(find.text('Tạo Sao Lưu Thủ Công'));
      await tester.pumpAndSettle();
      expect(repo.createManualCalls, 1);

      // Tải file backup mã hóa .ffbk
      await tester.tap(find.text('Tải tệp').first);
      await tester.pumpAndSettle();
      expect(repo.downloadedIds, ['BKP_2026_0420_01']);
      expect(savedExtensions, ['ffbk']);
      expect(savedMimeTypes, [MimeType.other]);

      // Phục hồi an toàn gần nhất qua hộp thoại xác nhận -> kết quả
      await tester.tap(find.text('Phục Hồi An Toàn Gần Nhất'));
      await tester.pumpAndSettle();
      expect(find.text('Xác Nhận Phục Hồi An Toàn'), findsOneWidget);

      await tester.tap(find.text('Chạy Phục Hồi An Toàn'));
      await tester.pumpAndSettle();
      expect(repo.restoreLatestCalls, 1);
      expect(find.text('Phục Hồi Thử Đạt Kiểm Chứng'), findsOneWidget);
    },
  );

  testWidgets(
    'Unconfigured encryption disables manual backup and restore with warning banner',
    (tester) async {
      final repo = _FakeBackupAdminRepository()..encryptionConfigured = false;

      await _pumpBackupScreen(
        tester,
        repo: repo,
        sessionBuilder: _AdminSession.new,
        viewportSize: const Size(1024, 800),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Chưa cấu hình khóa mã hóa sao lưu'), findsOneWidget);

      await tester.tap(find.text('Tạo Sao Lưu Thủ Công'));
      await tester.pumpAndSettle();
      expect(repo.createManualCalls, 0);
    },
  );

  testWidgets(
    'RBAC: ROLE_CLAN_HEAD is denied backup administration and sees restricted card',
    (tester) async {
      final repo = _FakeBackupAdminRepository();

      await _pumpBackupScreen(
        tester,
        repo: repo,
        sessionBuilder: _ClanHeadSession.new,
        viewportSize: const Size(390, 844),
      );

      expect(tester.takeException(), isNull);
      expect(
        find.text('Phạm Vi Dành Riêng Cho Quản Trị Viên Hệ Thống'),
        findsOneWidget,
      );
      expect(find.text('Tạo Sao Lưu Thủ Công'), findsNothing);
      expect(repo.calledGetOverview, isFalse);
    },
  );

  testWidgets(
    'RBAC: ROLE_MEMBER is denied backup administration without calling repository',
    (tester) async {
      final repo = _FakeBackupAdminRepository();

      await _pumpBackupScreen(
        tester,
        repo: repo,
        sessionBuilder: _MemberSession.new,
        viewportSize: const Size(390, 844),
      );

      expect(tester.takeException(), isNull);
      expect(
        find.text('Phạm Vi Dành Riêng Cho Quản Trị Viên Hệ Thống'),
        findsOneWidget,
      );
      expect(repo.calledGetOverview, isFalse);
    },
  );

  testWidgets(
    'shows honest error panel with retry button when recentRecoveriesProvider fails',
    (tester) async {
      final repo = _FakeBackupAdminRepository()..failRecoveries = true;

      await _pumpBackupScreen(
        tester,
        repo: repo,
        sessionBuilder: _AdminSession.new,
        viewportSize: const Size(1280, 900),
      );

      expect(tester.takeException(), isNull);
      expect(find.text('Không thể tải lịch sử phục hồi thử'), findsOneWidget);
      expect(find.text('Mất kết nối máy chủ'), findsOneWidget);
      expect(find.text('Thử lại'), findsOneWidget);
    },
  );
}
