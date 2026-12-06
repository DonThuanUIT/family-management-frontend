import 'package:flutter/material.dart';

import '../../data/models/backup_admin_models.dart';

/// Hộp thoại xác nhận trước khi chạy diễn tập phục hồi an toàn (US-74).
Future<bool> showSafeRestoreConfirmDialog(
  BuildContext context, {
  String? backupId,
}) async {
  final target = backupId == null
      ? 'bản sao lưu hoàn tất gần nhất'
      : 'bản sao lưu $backupId';

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: const Row(
        children: [
          Icon(Icons.restore_page_outlined, color: Color(0xFF0F766E)),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Xác Nhận Phục Hồi An Toàn',
              style: TextStyle(
                fontFamily: 'Merriweather',
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F1610),
              ),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Hệ thống sẽ diễn tập giải mã AES-256-GCM và nạp thử $target vào một schema tạm để kiểm chứng dữ liệu.',
            style: const TextStyle(
              fontFamily: 'Be Vietnam Pro',
              fontSize: 13,
              color: Color(0xFF2B1810),
              height: 1.45,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF86EFAC)),
            ),
            child: const Text(
              '• Không ghi đè hay xóa dữ liệu vận hành hiện tại.\n'
              '• Kiểm tra tính toàn vẹn SHA-256 và toàn bộ chuỗi hash Sổ cái bất biến.\n'
              '• Tự động dọn sạch schema tạm ngay sau khi có kết quả.',
              style: TextStyle(
                fontFamily: 'Be Vietnam Pro',
                fontSize: 12,
                color: Color(0xFF14532D),
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Hủy'),
        ),
        FilledButton.icon(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF0F766E),
            foregroundColor: Colors.white,
          ),
          icon: const Icon(Icons.play_arrow_rounded, size: 18),
          label: const Text('Chạy Phục Hồi An Toàn'),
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
            color: isPassed ? const Color(0xFF15803D) : const Color(0xFFBA1A1A),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isPassed
                  ? 'Phục Hồi Thử Đạt Kiểm Chứng'
                  : 'Phát Hiện Sai Lệch Khi Phục Hồi Thử',
              style: const TextStyle(
                fontFamily: 'Merriweather',
                fontSize: 15.5,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1F1610),
              ),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Mã kiểm chứng: ${result.recoveryId} • Bản sao lưu: ${result.backupId}',
            style: const TextStyle(
              fontFamily: 'JetBrains Mono',
              fontSize: 11.5,
              color: Color(0xFF5C4A42),
            ),
          ),
          const SizedBox(height: 10),
          _ResultRow('Toàn vẹn SHA-256:', result.integrityOk == true),
          _ResultRow('Giải mã AES-256-GCM:', result.decryptionOk == true),
          _ResultRow('Chuỗi hash Sổ cái:', result.chainValid == true),
          const SizedBox(height: 8),
          Text(
            'Số liệu đối chiếu: ${result.tableCount ?? 0} bảng • '
            '${result.rowCount ?? 0} dòng • '
            '${result.ledgerEntryCount ?? 0} bút toán Sổ cái (${result.formattedDuration})',
            style: const TextStyle(
              fontFamily: 'Be Vietnam Pro',
              fontSize: 12,
              color: Color(0xFF2B1810),
            ),
          ),
          if (result.mismatches.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text(
              'Chi tiết sai lệch:',
              style: TextStyle(
                fontFamily: 'Be Vietnam Pro',
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Color(0xFFBA1A1A),
              ),
            ),
            for (final item in result.mismatches)
              Text(
                '• $item',
                style: const TextStyle(
                  fontFamily: 'Be Vietnam Pro',
                  fontSize: 11.5,
                  color: Color(0xFFBA1A1A),
                ),
              ),
          ],
          if (result.errorMessage != null && result.errorMessage!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                result.errorMessage!,
                style: const TextStyle(
                  fontFamily: 'Be Vietnam Pro',
                  fontSize: 12,
                  color: Color(0xFFBA1A1A),
                ),
              ),
            ),
        ],
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(),
          style: FilledButton.styleFrom(
            backgroundColor: isPassed
                ? const Color(0xFF15803D)
                : const Color(0xFF7A1518),
            foregroundColor: Colors.white,
          ),
          child: const Text('Đóng'),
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
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Be Vietnam Pro',
              fontSize: 12.5,
              color: Color(0xFF4A3B32),
            ),
          ),
          Text(
            passed ? 'Đạt' : 'Lỗi',
            style: TextStyle(
              fontFamily: 'Be Vietnam Pro',
              fontSize: 12.5,
              fontWeight: FontWeight.bold,
              color: passed ? const Color(0xFF15803D) : const Color(0xFFBA1A1A),
            ),
          ),
        ],
      ),
    );
  }
}
