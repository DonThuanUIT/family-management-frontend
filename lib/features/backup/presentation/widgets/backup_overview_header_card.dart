import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/models/backup_admin_models.dart';

import '../../../../core/l10n/app_translator.dart';

/// Thẻ tổng quan trạng thái mã hóa AES-256-GCM, lịch chạy tự động, 4 KPI và nút thao tác chính (US-74).
class BackupOverviewHeaderCard extends StatelessWidget {
  final BackupOverviewModel overview;
  final bool isBusy;
  final String? activeAction;
  final VoidCallback onCreateManualBackup;
  final VoidCallback onRestoreLatest;

  const BackupOverviewHeaderCard({
    super.key,
    required this.overview,
    required this.isBusy,
    required this.activeAction,
    required this.onCreateManualBackup,
    required this.onRestoreLatest,
  });

  @override
  Widget build(BuildContext context) {
    final latest = overview.latestCompleted;
    final encryptionOk = overview.encryptionConfigured;
    final canCreate = encryptionOk && !isBusy;
    final canRestoreLatest = encryptionOk && latest != null && !isBusy;

    final completedCard = _BackupKpiCard(
      icon: Icons.cloud_done_outlined,
      title: appTr('Bản Sao Lưu Hoàn Tất'),
      valueText: appTr('${overview.completedBackupCount} bản'),
      subtitle: latest != null
          ? appTr('Gần nhất: ${latest.formattedStartedAt}')
          : appTr('Chưa có bản sao lưu hoàn tất'),
      accentColor: AppColors.emerald,
      bgColor: AppColors.emeraldSoft,
      borderColor: AppColors.emerald.withAlpha(70),
    );

    final scheduleCard = _BackupKpiCard(
      icon: Icons.schedule_rounded,
      title: appTr('Lịch Sao Lưu Tự Động'),
      valueText: overview.schedulerEnabled
          ? appTr('Hằng tuần')
          : appTr('Đang tắt'),
      subtitle: overview.schedulerEnabled
          ? appTr('Kế tiếp: ${overview.formattedNextScheduledAt}')
          : appTr('Chỉ kích hoạt sao lưu thủ công'),
      accentColor: AppColors.primary,
      bgColor: AppColors.primarySoft,
      borderColor: AppColors.primary.withAlpha(60),
    );

    final retentionCard = _BackupKpiCard(
      icon: Icons.inventory_2_outlined,
      title: appTr('Thời Gian Lưu Giữ'),
      valueText: appTr('${overview.retentionDays} ngày'),
      subtitle: latest != null
          ? appTr('Kích thước gần nhất: ${latest.formattedFileSize}')
          : appTr('Tự dọn tệp hết hạn quá thời gian lưu'),
      accentColor: AppColors.goldText,
      bgColor: AppColors.goldSoft,
      borderColor: AppColors.gold.withAlpha(90),
    );

    final integrityCard = _BackupKpiCard(
      icon: Icons.verified_user_outlined,
      title: appTr('Toàn Vẹn Sổ Cái Gần Nhất'),
      valueText: latest == null
          ? appTr('Chưa rõ')
          : (latest.chainValid == true
                ? appTr('Toàn vẹn')
                : appTr('Cần kiểm tra')),
      subtitle: latest != null
          ? appTr(
              '${latest.tableCount ?? 0} bảng • ${latest.ledgerEntryCount ?? 0} giao dịch Sổ cái',
            )
          : appTr('Chưa có dữ liệu đối chiếu chuỗi hash'),
      accentColor: latest?.chainValid == false
          ? AppColors.danger
          : AppColors.tealLedger,
      bgColor: latest?.chainValid == false
          ? AppColors.dangerSoft
          : AppColors.tealLedger.withAlpha(18),
      borderColor: latest?.chainValid == false
          ? AppColors.danger.withAlpha(80)
          : AppColors.tealLedger.withAlpha(70),
    );

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border, width: 1.2),
        boxShadow: AppShadows.cardShadow,
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Banner mã hóa AES-256-GCM + Nút thao tác chính
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: encryptionOk
                  ? AppColors.emeraldSoft
                  : AppColors.dangerSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: encryptionOk
                    ? AppColors.emerald.withAlpha(90)
                    : AppColors.danger.withAlpha(90),
              ),
            ),
            child: Wrap(
              spacing: 12,
              runSpacing: 10,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: encryptionOk
                              ? AppColors.emerald.withAlpha(75)
                              : AppColors.danger.withAlpha(75),
                        ),
                      ),
                      child: Icon(
                        encryptionOk
                            ? Icons.enhanced_encryption_outlined
                            : Icons.no_encryption_gmailerrorred_outlined,
                        size: 20,
                        color: encryptionOk
                            ? AppColors.emerald
                            : AppColors.danger,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            encryptionOk
                                ? appTr('Mã hóa AES-256-GCM đang hoạt động')
                                : appTr('Chưa cấu hình khóa mã hóa sao lưu'),
                            style: TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: encryptionOk
                                  ? AppColors.emerald
                                  : AppColors.danger,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            encryptionOk
                                ? appTr(
                                    'Bản sao lưu được nén, ký kiểm tra SHA-256 và chạy thử khôi phục trên schema cô lập, không ghi đè dữ liệu Sổ cái.',
                                  )
                                : appTr(
                                    'Hệ thống từ chối tạo bản sao lưu không mã hóa khi thiếu biến cấu hình APP_BACKUP_PASSPHRASE.',
                                  ),
                            style: TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 11.5,
                              color: encryptionOk
                                  ? AppColors.inkSecondary
                                  : AppColors.danger,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: canCreate ? onCreateManualBackup : null,
                      icon: activeAction == 'create'
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.backup_outlined, size: 18),
                      label: Text(
                        activeAction == 'create'
                            ? appTr('Đang sao lưu...')
                            : appTr('Tạo Sao Lưu Thủ Công'),
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: canRestoreLatest ? onRestoreLatest : null,
                      icon: activeAction == 'restoreLatest'
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.restore_page_outlined, size: 18),
                      label: Text(
                        activeAction == 'restoreLatest'
                            ? appTr('Đang chạy thử...')
                            : appTr('Phục Hồi An Toàn Gần Nhất'),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.tealLedger,
                        backgroundColor: AppColors.surface,
                        side: const BorderSide(
                          color: AppColors.tealLedger,
                          width: 1.2,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth >= 960) {
                return Row(
                  children: [
                    Expanded(child: completedCard),
                    const SizedBox(width: 12),
                    Expanded(child: scheduleCard),
                    const SizedBox(width: 12),
                    Expanded(child: retentionCard),
                    const SizedBox(width: 12),
                    Expanded(child: integrityCard),
                  ],
                );
              }
              return Column(
                children: [
                  Row(
                    children: [
                      Expanded(child: completedCard),
                      const SizedBox(width: 10),
                      Expanded(child: scheduleCard),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: retentionCard),
                      const SizedBox(width: 10),
                      Expanded(child: integrityCard),
                    ],
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _BackupKpiCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String valueText;
  final String subtitle;
  final Color accentColor;
  final Color bgColor;
  final Color borderColor;

  const _BackupKpiCard({
    required this.icon,
    required this.title,
    required this.valueText,
    required this.subtitle,
    required this.accentColor,
    required this.bgColor,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1.1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 17, color: accentColor),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            valueText,
            style: AppTypography.mono(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: accentColor,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 11,
              color: AppColors.inkSecondary,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
