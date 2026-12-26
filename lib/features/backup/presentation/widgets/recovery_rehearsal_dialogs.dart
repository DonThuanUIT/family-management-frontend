import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/models/backup_admin_models.dart';

import '../../../../core/l10n/app_translator.dart';

/// Hộp thoại xác nhận trước khi chạy diễn tập phục hồi an toàn (US-74).
Future<bool> showSafeRestoreConfirmDialog(
  BuildContext context, {
  String? backupId,
}) async {
  final target = backupId == null
      ? appTr('bản sao lưu hoàn tất gần nhất')
      : appTr('bản sao lưu $backupId');

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Row(
        children: [
          Icon(Icons.restore_page_outlined, color: AppColors.tealLedger),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              appTr('Xác Nhận Phục Hồi An Toàn'),
              style: TextStyle(
                fontFamily: AppTypography.serif,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                appTr(
                  'Hệ thống sẽ chạy thử giải mã AES-256-GCM và nạp thử $target vào một schema tạm để kiểm chứng dữ liệu.',
                ),
                style: const TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 13,
                  color: AppColors.ink,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.emeraldSoft,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.emerald.withAlpha(80)),
                ),
                child: Text(
                  appTr('• Không ghi đè hay xóa dữ liệu vận hành hiện tại.\n') +
                      appTr(
                        '• Kiểm tra tính toàn vẹn SHA-256 và toàn bộ chuỗi hash Sổ cái bất biến.\n',
                      ) +
                      appTr(
                        '• Tự động dọn sạch schema tạm ngay sau khi có kết quả.',
                      ),
                  style: TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 12,
                    color: AppColors.emerald,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(appTr('Hủy')),
        ),
        FilledButton.icon(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.tealLedger,
            foregroundColor: Colors.white,
          ),
          icon: const Icon(Icons.play_arrow_rounded, size: 18),
          label: Text(appTr('Chạy Phục Hồi An Toàn')),
        ),
      ],
    ),
  );
  return confirmed == true;
}

/// Hộp thoại hiển thị kết quả chi tiết của một lần diễn tập phục hồi an toàn (US-74).
Future<void> showRecoveryResultDialog(
  BuildContext context,
  RecoveryRunModel result,
) {
  final isPassed = result.isPassed;

  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Row(
        children: [
          Icon(
            isPassed
                ? Icons.verified_user_outlined
                : Icons.warning_amber_rounded,
            color: isPassed ? AppColors.emerald : AppColors.danger,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isPassed
                  ? appTr('Phục Hồi Thử Đạt Kiểm Chứng')
                  : appTr('Phát Hiện Sai Lệch Khi Phục Hồi Thử'),
              style: const TextStyle(
                fontFamily: AppTypography.serif,
                fontSize: 15.5,
                fontWeight: FontWeight.bold,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      ),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                appTr(
                  'Mã kiểm chứng: ${result.recoveryId} • Bản sao lưu: ${result.backupId}',
                ),
                style: AppTypography.mono(
                  fontSize: 11.5,
                  color: AppColors.inkSecondary,
                ),
              ),
              const SizedBox(height: 10),
              _ResultRow(
                appTr('Toàn vẹn SHA-256:'),
                result.integrityOk == true,
              ),
              _ResultRow(
                appTr('Giải mã AES-256-GCM:'),
                result.decryptionOk == true,
              ),
              _ResultRow(
                appTr('Chuỗi hash Sổ cái:'),
                result.chainValid == true,
              ),
              const SizedBox(height: 8),
              Text(
                appTr('Số liệu đối chiếu: ${result.tableCount ?? 0} bảng • ') +
                    appTr('${result.rowCount ?? 0} dòng • ') +
                    appTr(
                      '${result.ledgerEntryCount ?? 0} giao dịch Sổ cái (${result.formattedDuration})',
                    ),
                style: const TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 12,
                  color: AppColors.ink,
                ),
              ),
              if (result.mismatches.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  appTr('Chi tiết sai lệch:'),
                  style: TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.danger,
                  ),
                ),
                for (final item in result.mismatches)
                  Text(
                    '• $item',
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 11.5,
                      color: AppColors.danger,
                    ),
                  ),
              ],
              if (result.errorMessage != null &&
                  result.errorMessage!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    result.errorMessage!,
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12,
                      color: AppColors.danger,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(),
          style: FilledButton.styleFrom(
            backgroundColor: isPassed ? AppColors.emerald : AppColors.primary,
            foregroundColor: Colors.white,
          ),
          child: Text(appTr('Đóng')),
        ),
      ],
    ),
  );
}

class _ResultRow extends StatelessWidget {
  final String label;
  final bool passed;

  const _ResultRow(this.label, this.passed);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 12.5,
                color: AppColors.inkSecondary,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            passed ? appTr('Đạt') : appTr('Lỗi'),
            style: TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 12.5,
              fontWeight: FontWeight.bold,
              color: passed ? AppColors.emerald : AppColors.danger,
            ),
          ),
        ],
      ),
    );
  }
}
