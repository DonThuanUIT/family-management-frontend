import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/models/backup_admin_models.dart';

import '../../../../core/l10n/app_translator.dart';

/// Bảng lịch sử các bản sao lưu CSDL (Desktop Table & Mobile Cards, US-74).
class BackupHistorySection extends StatelessWidget {
  final BackupPageModel pageData;
  final bool isBusy;
  final String? activeBackupActionId;
  final ValueChanged<BackupRunModel> onDownloadBackup;
  final ValueChanged<BackupRunModel> onRestoreBackup;
  final ValueChanged<int> onPageChanged;

  const BackupHistorySection({
    super.key,
    required this.pageData,
    required this.isBusy,
    this.activeBackupActionId,
    required this.onDownloadBackup,
    required this.onRestoreBackup,
    required this.onPageChanged,
  });

  static (Color bg, Color fg, Color border, IconData icon) _statusStyle(
    BackupRunModel run,
  ) {
    if (run.isCompleted) {
      return (
        AppColors.emeraldSoft,
        AppColors.emerald,
        AppColors.emerald.withAlpha(80),
        Icons.check_circle_outline_rounded,
      );
    }
    if (run.isFailed) {
      return (
        AppColors.dangerSoft,
        AppColors.danger,
        AppColors.danger.withAlpha(80),
        Icons.error_outline_rounded,
      );
    }
    if (run.isPurged) {
      return (
        AppColors.surfaceSubtle,
        AppColors.inkSecondary,
        AppColors.borderStrong,
        Icons.cleaning_services_outlined,
      );
    }
    return (
      AppColors.amberSoft,
      AppColors.amber,
      AppColors.gold.withAlpha(110),
      Icons.sync_rounded,
    );
  }

  Future<void> _copySha256(BuildContext context, String digest) async {
    await Clipboard.setData(ClipboardData(text: digest));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          appTr('Đã sao chép mã kiểm chứng SHA-256 của bản sao lưu'),
        ),
        backgroundColor: AppColors.sidebarBg,
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = pageData.items;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border, width: 1.2),
        boxShadow: AppShadows.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: const BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.vertical(top: Radius.circular(17)),
              border: Border(bottom: BorderSide(color: AppColors.border)),
            ),
            child: Wrap(
              spacing: 12,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.storage_rounded,
                        size: 18,
                        color: AppColors.goldBright,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            appTr('Lịch Sử Các Bản Sao Lưu Hệ Thống'),
                            style: TextStyle(
                              fontFamily: AppTypography.serif,
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryDeep,
                            ),
                          ),
                          Text(
                            appTr(
                              'Lưu trữ định dạng AES-256-GCM (.ffbk), tải về kiểm chứng hoặc chạy thử khôi phục an toàn',
                            ),
                            style: TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 11.5,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: AppColors.gold.withAlpha(110)),
                  ),
                  child: Text(
                    appTr('${pageData.totalItems} bản sao lưu'),
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (items.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 38, horizontal: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.backup_outlined,
                    size: 40,
                    color: AppColors.inkMuted,
                  ),
                  SizedBox(height: 10),
                  Text(
                    appTr('Chưa có bản sao lưu nào được ghi nhận'),
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.ink,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 4),
                  Text(
                    appTr(
                      'Nhấn Tạo Sao Lưu Thủ Công ở phía trên để tạo bản sao lưu mã hóa đầu tiên.',
                    ),
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12,
                      color: AppColors.inkMuted,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.all(16),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth >= 960) {
                    return _buildDesktopTable(context, items);
                  }
                  return Column(
                    children: [
                      for (var i = 0; i < items.length; i++) ...[
                        if (i > 0) const SizedBox(height: 10),
                        _buildMobileCard(context, items[i]),
                      ],
                    ],
                  );
                },
              ),
            ),

          if (pageData.totalItems > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              decoration: const BoxDecoration(
                color: AppColors.surfaceSubtle,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(17),
                ),
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Wrap(
                spacing: 12,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Trang ${pageData.page + 1} / '
                            '${pageData.totalPages == 0 ? 1 : pageData.totalPages} ' +
                        appTr('• Tổng ${pageData.totalItems} bản sao lưu'),
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: pageData.hasPrevious && !isBusy
                            ? () => onPageChanged(pageData.page - 1)
                            : null,
                        icon: const Icon(Icons.chevron_left_rounded, size: 18),
                        label: Text(appTr('Trước')),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          minimumSize: const Size(0, 34),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: pageData.hasNext && !isBusy
                            ? () => onPageChanged(pageData.page + 1)
                            : null,
                        icon: const Icon(Icons.chevron_right_rounded, size: 18),
                        label: const Text('Sau'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          minimumSize: const Size(0, 34),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDesktopTable(BuildContext context, List<BackupRunModel> items) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Table(
        columnWidths: const {
          0: FlexColumnWidth(1.5),
          1: FlexColumnWidth(1.15),
          2: FlexColumnWidth(1.3),
          3: FlexColumnWidth(1.45),
          4: FlexColumnWidth(1.0),
          5: FlexColumnWidth(2.15),
        },
        border: const TableBorder(
          horizontalInside: BorderSide(color: AppColors.border),
        ),
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          TableRow(
            decoration: const BoxDecoration(color: AppColors.surfaceSubtle),
            children: [
              _headerCell(appTr('Bản Sao Lưu & Nguồn Tạo')),
              _headerCell(appTr('Thời Điểm & Thời Lượng')),
              _headerCell(appTr('Quy Mô & Sổ Cái')),
              _headerCell(appTr('Mã Hóa & SHA-256')),
              _headerCell(appTr('Trạng Thái')),
              _headerCell(appTr('Thao Tác An Toàn'), alignRight: true),
            ],
          ),
          for (var i = 0; i < items.length; i++)
            _buildDesktopRow(context, items[i], isAlternate: i.isOdd),
        ],
      ),
    );
  }

  TableRow _buildDesktopRow(
    BuildContext context,
    BackupRunModel run, {
    required bool isAlternate,
  }) {
    final style = _statusStyle(run);
    final isManual = run.triggerType.trim().toUpperCase() == 'MANUAL';

    return TableRow(
      decoration: BoxDecoration(
        color: isAlternate ? AppColors.canvas : AppColors.surface,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                run.backupId,
                style: AppTypography.mono(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 3),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: isManual
                          ? AppColors.amberSoft
                          : AppColors.tealLedger.withAlpha(24),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      run.triggerTypeLabel,
                      style: TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: isManual
                            ? AppColors.amber
                            : AppColors.tealLedger,
                      ),
                    ),
                  ),
                  if (run.requestedBy != null && run.requestedBy!.isNotEmpty)
                    Text(
                      run.requestedBy!,
                      style: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 10.5,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                run.formattedStartedAt,
                style: const TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              Text(
                appTr('Thời lượng: ${run.formattedDuration}'),
                style: const TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 10.5,
                  color: AppColors.inkMuted,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                appTr('${run.formattedFileSize} • ${run.tableCount ?? 0} bảng'),
                style: const TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              Text(
                appTr(
                  '${run.rowCount ?? 0} dòng • ${run.ledgerEntryCount ?? 0} Sổ cái',
                ),
                style: const TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 10.5,
                  color: AppColors.inkSecondary,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                run.cipherAlgorithm ?? 'AES-256-GCM',
                style: const TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      run.shortSha256,
                      style: AppTypography.mono(
                        fontSize: 10.5,
                        color: AppColors.inkSecondary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (run.sha256Digest != null && run.sha256Digest!.isNotEmpty)
                    IconButton(
                      tooltip: appTr('Sao chép SHA-256'),
                      onPressed: () => _copySha256(context, run.sha256Digest!),
                      icon: const Icon(Icons.copy_rounded, size: 14),
                      visualDensity: VisualDensity.compact,
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(
                        minWidth: 24,
                        minHeight: 24,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: style.$1,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: style.$3),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(style.$4, size: 12.5, color: style.$2),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        run.statusLabel,
                        style: TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: style.$2,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (run.errorMessage != null && run.errorMessage!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(
                    run.errorMessage!,
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 10,
                      color: AppColors.danger,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: Wrap(
            spacing: 6,
            runSpacing: 6,
            alignment: WrapAlignment.end,
            children: [
              OutlinedButton.icon(
                onPressed: (!run.downloadable || isBusy)
                    ? null
                    : () => onDownloadBackup(run),
                icon: activeBackupActionId == 'download:${run.backupId}'
                    ? const SizedBox(
                        width: 13,
                        height: 13,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.download_rounded, size: 15),
                label: Text(appTr('Tải tệp')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: BorderSide(color: AppColors.primary.withAlpha(80)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  minimumSize: const Size(0, 32),
                  textStyle: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: (!run.canRehearse || isBusy)
                    ? null
                    : () => onRestoreBackup(run),
                icon: activeBackupActionId == 'restore:${run.backupId}'
                    ? const SizedBox(
                        width: 13,
                        height: 13,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.restore_page_outlined, size: 15),
                label: Text(appTr('Phục hồi an toàn')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.tealLedger,
                  side: BorderSide(color: AppColors.tealLedger.withAlpha(90)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  minimumSize: const Size(0, 32),
                  textStyle: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMobileCard(BuildContext context, BackupRunModel run) {
    final style = _statusStyle(run);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  run.backupId,
                  style: AppTypography.mono(
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.ink,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: style.$1,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: style.$3),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(style.$4, size: 12, color: style.$2),
                      const SizedBox(width: 4),
                      Text(
                        run.statusLabel,
                        style: TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: style.$2,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${run.triggerTypeLabel} • ${run.formattedStartedAt} • ${run.formattedDuration}',
            style: const TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 11.5,
              color: AppColors.inkSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            appTr(
              '${run.formattedFileSize} • ${run.tableCount ?? 0} bảng • ${run.rowCount ?? 0} dòng • ${run.ledgerEntryCount ?? 0} Sổ cái',
            ),
            style: const TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          if (run.sha256Digest != null && run.sha256Digest!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'SHA-256: ${run.shortSha256}',
              style: AppTypography.mono(
                fontSize: 10.5,
                color: AppColors.inkSecondary,
              ),
            ),
          ],
          if (run.errorMessage != null && run.errorMessage!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              run.errorMessage!,
              style: const TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 11,
                color: AppColors.danger,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              OutlinedButton.icon(
                onPressed: (!run.downloadable || isBusy)
                    ? null
                    : () => onDownloadBackup(run),
                icon: const Icon(Icons.download_rounded, size: 15),
                label: Text(appTr('Tải tệp')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  minimumSize: const Size(0, 34),
                ),
              ),
              OutlinedButton.icon(
                onPressed: (!run.canRehearse || isBusy)
                    ? null
                    : () => onRestoreBackup(run),
                icon: const Icon(Icons.restore_page_outlined, size: 15),
                label: Text(appTr('Phục hồi an toàn')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.tealLedger,
                  minimumSize: const Size(0, 34),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _headerCell(String text, {bool alignRight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      child: Text(
        text,
        textAlign: alignRight ? TextAlign.right : TextAlign.left,
        style: const TextStyle(
          fontFamily: AppTypography.sans,
          fontSize: 11.5,
          fontWeight: FontWeight.bold,
          color: AppColors.primaryDeep,
        ),
      ),
    );
  }
}
