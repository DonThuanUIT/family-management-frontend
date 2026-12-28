import 'dart:typed_data';

import 'package:file_saver/file_saver.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/security/rbac_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/error_message_box.dart';
import '../../../../core/widgets/heritage_shell_scope.dart';
import '../../data/models/backup_admin_models.dart';
import '../../data/repositories/backup_admin_repository_impl.dart';
import '../providers/backup_admin_providers.dart';
import '../widgets/backup_history_section.dart';
import '../widgets/backup_overview_header_card.dart';
import '../widgets/recovery_history_section.dart';
import '../widgets/recovery_rehearsal_dialogs.dart';

import '../../../../core/l10n/app_translator.dart';

typedef SaveBackupArchiveCallback = Future<void> Function(
  Uint8List bytes,
  String baseName,
  String ext,
  MimeType mimeType,
);

/// Màn hình Quản Trị Sao Lưu & Phục Hồi CSDL dành riêng cho Admin (US-74).
class BackupAdminScreen extends ConsumerStatefulWidget {
  final SaveBackupArchiveCallback? onSaveBackupFile;

  const BackupAdminScreen({super.key, this.onSaveBackupFile});

  @override
  ConsumerState<BackupAdminScreen> createState() => _BackupAdminScreenState();
}

class _BackupAdminScreenState extends ConsumerState<BackupAdminScreen> {
  int _page = 0;
  static const int _pageSize = 20;
  String? _activeAction;

  bool get _isBusy => _activeAction != null;

  void _refreshAll() {
    ref.invalidate(backupOverviewProvider);
    ref.invalidate(
      backupHistoryPageProvider(BackupPageQuery(page: _page, size: _pageSize)),
    );
    ref.invalidate(recentRecoveriesProvider);
  }

  Future<void> _handleCreateManualBackup() async {
    if (_isBusy) return;
    setState(() => _activeAction = 'create');
    BackupRunModel? created;
    Object? failure;
    try {
      final repo = ref.read(backupAdminRepositoryProvider);
      created = await repo.createManualBackup();
      _refreshAll();
    } catch (err) {
      failure = err;
    } finally {
      if (mounted) setState(() => _activeAction = null);
    }

    if (!mounted) return;
    if (failure != null) {
      await showErrorMessageBox(
        context: context,
        title: appTr('Không Thể Tạo Sao Lưu'),
        error: failure,
      );
      return;
    }
    if (created != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            appTr(
              'Đã tạo bản sao lưu ${created.backupId} (${created.formattedFileSize})',
            ),
          ),
          backgroundColor: AppColors.emerald,
        ),
      );
    }
  }

  Future<void> _handleDownloadBackup(BackupRunModel run) async {
    if (_isBusy) return;
    setState(() => _activeAction = 'download:${run.backupId}');
    BackupDownloadResult? result;
    Object? failure;
    try {
      final repo = ref.read(backupAdminRepositoryProvider);
      result = await repo.downloadBackup(run.backupId);
      final fullName = result.fileName;
      final dotIdx = fullName.lastIndexOf('.');
      final baseName = dotIdx > 0 ? fullName.substring(0, dotIdx) : fullName;
      final ext = dotIdx > 0 && dotIdx + 1 < fullName.length
          ? fullName.substring(dotIdx + 1)
          : 'ffbk';

      if (widget.onSaveBackupFile != null) {
        await widget.onSaveBackupFile!(
          result.bytes,
          baseName,
          ext,
          MimeType.other,
        );
      } else if (kIsWeb) {
        await FileSaver.instance.saveFile(
          name: baseName,
          bytes: result.bytes,
          fileExtension: ext,
          mimeType: MimeType.other,
        );
      } else {
        await FileSaver.instance.saveAs(
          name: baseName,
          bytes: result.bytes,
          fileExtension: ext,
          mimeType: MimeType.other,
        );
      }
    } catch (err) {
      failure = err;
    } finally {
      if (mounted) setState(() => _activeAction = null);
    }

    if (!mounted) return;
    if (failure != null) {
      await showErrorMessageBox(
        context: context,
        title: appTr('Không Thể Tải Tệp Sao Lưu'),
        error: failure,
      );
      return;
    }
    if (result != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(appTr('Đã tải tệp mã hóa ${result.fileName}')),
          backgroundColor: AppColors.emerald,
        ),
      );
    }
  }

  Future<void> _handleRestore({BackupRunModel? target}) async {
    if (_isBusy) return;
    final confirmed = await showSafeRestoreConfirmDialog(
      context,
      backupId: target?.backupId,
    );
    if (!confirmed || !mounted) return;

    setState(
      () => _activeAction = target == null
          ? 'restoreLatest'
          : 'restore:${target.backupId}',
    );
    RecoveryRunModel? result;
    Object? failure;
    try {
      final repo = ref.read(backupAdminRepositoryProvider);
      result = target == null
          ? await repo.restoreLatestBackup()
          : await repo.restoreBackup(target.backupId);
      _refreshAll();
    } catch (err) {
      failure = err;
    } finally {
      if (mounted) setState(() => _activeAction = null);
    }

    if (!mounted) return;
    if (failure != null) {
      await showErrorMessageBox(
        context: context,
        title: appTr('Không Thể Chạy Phục Hồi An Toàn'),
        error: failure,
      );
      return;
    }
    if (result != null) {
      await showRecoveryResultDialog(context, result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(dualRbacSessionProvider);
    final isInsideShell = HeritageShellScope.isInside(context);

    if (!session.canManageDatabaseBackups) {
      return Scaffold(
        backgroundColor: HeritageShellScope.scaffoldBackgroundColor(context),
        appBar: isInsideShell
            ? null
            : AppBar(
                backgroundColor: AppColors.surface,
                elevation: 0.5,
                leading: IconButton(
                  icon: const Icon(
                    Icons.arrow_back_ios_new,
                    size: 18,
                    color: AppColors.ink,
                  ),
                  onPressed: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go('/home');
                    }
                  },
                ),
                title: Text(
                  appTr('Quản Trị Sao Lưu & Phục Hồi'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 15.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.ink,
                  ),
                ),
              ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                  boxShadow: AppShadows.cardShadow,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.admin_panel_settings_outlined,
                      size: 46,
                      color: AppColors.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      appTr('Phạm Vi Dành Riêng Cho Quản Trị Viên Hệ Thống'),
                      style: TextStyle(
                        fontFamily: AppTypography.serif,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.ink,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      appTr(
                        'Tệp sao lưu toàn bộ CSDL chứa dữ liệu của mọi dòng họ và thao tác chạy thử khôi phục chỉ dành cho tài khoản Quản trị viên.',
                      ),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 13,
                        color: AppColors.inkSecondary,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/home');
                        }
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                      ),
                      icon: const Icon(Icons.home_outlined, size: 18),
                      label: Text(appTr('Quay Về Trang Chủ')),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    final query = BackupPageQuery(page: _page, size: _pageSize);
    final overviewAsync = ref.watch(backupOverviewProvider);
    final pageAsync = ref.watch(backupHistoryPageProvider(query));
    final recoveriesAsync = ref.watch(recentRecoveriesProvider);

    return Scaffold(
      backgroundColor: HeritageShellScope.scaffoldBackgroundColor(context),
      appBar: isInsideShell
          ? null
          : AppBar(
              backgroundColor: AppColors.surface,
              elevation: 0.5,
              surfaceTintColor: Colors.transparent,
              leading: IconButton(
                tooltip: appTr('Quay lại'),
                icon: const Icon(
                  Icons.arrow_back_ios_new,
                  size: 18,
                  color: AppColors.ink,
                ),
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/home');
                  }
                },
              ),
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    appTr('Quản Trị Sao Lưu & Phục Hồi'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 15.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.ink,
                    ),
                  ),
                  Text(
                    appTr('Sao lưu có mã hóa • Bảo vệ an toàn Sổ quỹ chung'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 11.5,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: appTr('Làm mới'),
                  icon: const Icon(Icons.refresh_rounded, size: 20),
                  onPressed: _isBusy ? null : _refreshAll,
                ),
                const SizedBox(width: 4),
              ],
            ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          _refreshAll();
          await ref.read(backupOverviewProvider.future);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1220),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (isInsideShell) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                        boxShadow: AppShadows.cardShadow,
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(9),
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: const Icon(
                              Icons.cloud_sync_outlined,
                              size: 20,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  appTr('Quản Trị Sao Lưu & Phục Hồi'),
                                  style: TextStyle(
                                    fontFamily: AppTypography.serif,
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.ink,
                                  ),
                                ),
                                SizedBox(height: 2),
                                Text(
                                  appTr(
                                    'Sao lưu có mã hóa • Bảo vệ an toàn Sổ quỹ chung',
                                  ),
                                  style: TextStyle(
                                    fontFamily: AppTypography.sans,
                                    fontSize: 12,
                                    color: AppColors.inkSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: appTr('Làm mới'),
                            icon: const Icon(
                              Icons.refresh_rounded,
                              size: 20,
                              color: AppColors.primary,
                            ),
                            onPressed: _isBusy ? null : _refreshAll,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  overviewAsync.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    error: (err, _) => _ErrorPanel(
                      title: appTr('Không thể tải tình trạng sao lưu'),
                      error: err,
                      onRetry: _refreshAll,
                    ),
                    data: (overview) => BackupOverviewHeaderCard(
                      overview: overview,
                      isBusy: _isBusy,
                      activeAction: _activeAction,
                      onCreateManualBackup: _handleCreateManualBackup,
                      onRestoreLatest: () => _handleRestore(),
                    ),
                  ),
                  const SizedBox(height: 16),

                  pageAsync.when(
                    loading: () => const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    error: (err, _) => _ErrorPanel(
                      title: appTr('Không thể tải lịch sử sao lưu'),
                      error: err,
                      onRetry: _refreshAll,
                    ),
                    data: (pageData) => BackupHistorySection(
                      pageData: pageData,
                      isBusy: _isBusy,
                      activeBackupActionId: _activeAction,
                      onDownloadBackup: _handleDownloadBackup,
                      onRestoreBackup: (run) => _handleRestore(target: run),
                      onPageChanged: (next) => setState(() => _page = next),
                    ),
                  ),
                  const SizedBox(height: 16),

                  recoveriesAsync.when(
                    loading: () => const SizedBox.shrink(),
                    error: (err, _) => _ErrorPanel(
                      title: appTr('Không thể tải lịch sử phục hồi thử'),
                      error: err,
                      onRetry: _refreshAll,
                    ),
                    data: (recoveries) =>
                        RecoveryHistorySection(recoveries: recoveries),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorPanel extends StatelessWidget {
  final String title;
  final Object error;
  final VoidCallback onRetry;

  const _ErrorPanel({
    required this.title,
    required this.error,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.danger.withAlpha(90)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 38,
            color: AppColors.danger,
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: const TextStyle(
              fontFamily: AppTypography.serif,
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            formatErrorMessage(error),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 12.5,
              color: AppColors.inkSecondary,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onRetry,
            style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
            icon: const Icon(Icons.refresh_rounded, size: 17),
            label: Text(appTr('Thử lại')),
          ),
        ],
      ),
    );
  }
}
