import 'package:flutter/material.dart';

import '../../data/models/backup_admin_models.dart';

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
      title: 'Bản Sao Lưu Hoàn Tất',
      valueText: '${overview.completedBackupCount} bản',
      subtitle: latest != null
          ? 'Gần nhất: ${latest.formattedStartedAt}'
          : 'Chưa có bản sao lưu hoàn tất',
      accentColor: const Color(0xFF1F6E33),
      bgColor: const Color(0xFFF3FAF5),
      borderColor: const Color(0xFFC9EAD0),
    );

    final scheduleCard = _BackupKpiCard(
      icon: Icons.schedule_rounded,
      title: 'Lịch Sao Lưu Tự Động',
      valueText: overview.schedulerEnabled ? 'Hằng tuần' : 'Đang tắt',
      subtitle: overview.schedulerEnabled
          ? 'Kế tiếp: ${overview.formattedNextScheduledAt}'
          : 'Chỉ kích hoạt sao lưu thủ công',
      accentColor: const Color(0xFF7A1518),
      bgColor: const Color(0xFFFDF4F4),
      borderColor: const Color(0xFFEBC5C5),
    );

    final retentionCard = _BackupKpiCard(
      icon: Icons.inventory_2_outlined,
      title: 'Thời Gian Lưu Giữ',
      valueText: '${overview.retentionDays} ngày',
      subtitle: latest != null
          ? 'Kích thước gần nhất: ${latest.formattedFileSize}'
          : 'Tự dọn tệp hết hạn quá thời gian lưu',
      accentColor: const Color(0xFFB36E1B),
      bgColor: const Color(0xFFFFFAF0),
      borderColor: const Color(0xFFF2D7A0),
    );

    final integrityCard = _BackupKpiCard(
      icon: Icons.verified_user_outlined,
      title: 'Toàn Vẹn Sổ Cái Gần Nhất',
      valueText: latest == null
          ? 'Chưa rõ'
          : (latest.chainValid == true ? 'Toàn vẹn' : 'Cần kiểm tra'),
      subtitle: latest != null
          ? '${latest.tableCount ?? 0} bảng • ${latest.ledgerEntryCount ?? 0} bút toán Sổ cái'
          : 'Chưa có dữ liệu đối chiếu chuỗi hash',
      accentColor: latest?.chainValid == false
          ? const Color(0xFFBA1A1A)
          : const Color(0xFF0F766E),
      bgColor: latest?.chainValid == false
          ? const Color(0xFFFDF2F2)
          : const Color(0xFFF1FBF9),
      borderColor: latest?.chainValid == false
          ? const Color(0xFFFCA5A5)
          : const Color(0xFFBFE8DF),
    );

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE6D7BC), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(6),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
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
                  ? const Color(0xFFF0FDF4)
                  : const Color(0xFFFDF2F2),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: encryptionOk
                    ? const Color(0xFF86EFAC)
                    : const Color(0xFFFCA5A5),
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
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: encryptionOk
                              ? const Color(0xFFBBF7D0)
                              : const Color(0xFFFECACA),
                        ),
                      ),
                      child: Icon(
                        encryptionOk
                            ? Icons.enhanced_encryption_outlined
                            : Icons.no_encryption_gmailerrorred_outlined,
                        size: 20,
                        color: encryptionOk
                            ? const Color(0xFF15803D)
                            : const Color(0xFFBA1A1A),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            encryptionOk
                                ? 'Mã hóa AES-256-GCM đang hoạt động'
                                : 'Chưa cấu hình khóa mã hóa sao lưu',
                            style: TextStyle(
                              fontFamily: 'Be Vietnam Pro',
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: encryptionOk
                                  ? const Color(0xFF14532D)
                                  : const Color(0xFF7F1D1D),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            encryptionOk
                                ? 'Bản sao lưu được nén, ký kiểm tra SHA-256 và diễn tập phục hồi trên schema cô lập, không ghi đè dữ liệu Sổ cái.'
                                : 'Hệ thống từ chối tạo bản sao lưu không mã hóa khi thiếu biến cấu hình APP_BACKUP_PASSPHRASE.',
                            style: TextStyle(
                              fontFamily: 'Be Vietnam Pro',
                              fontSize: 11.5,
                              color: encryptionOk
                                  ? const Color(0xFF166534)
                                  : const Color(0xFF991B1B),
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
                            ? 'Đang sao lưu...'
                            : 'Tạo Sao Lưu Thủ Công',
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF7A1518),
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
                            ? 'Đang diễn tập...'
                            : 'Phục Hồi An Toàn Gần Nhất',
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF0F766E),
                        backgroundColor: Colors.white,
                        side: const BorderSide(
                          color: Color(0xFF0F766E),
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
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 17, color: accentColor),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Be Vietnam Pro',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF4A3B32),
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
            style: TextStyle(
              fontFamily: 'JetBrains Mono',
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
              fontFamily: 'Be Vietnam Pro',
              fontSize: 11,
              color: Color(0xFF6B584E),
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
