import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models/backup_admin_models.dart';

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
        const Color(0xFFDCFCE7),
        const Color(0xFF15803D),
        const Color(0xFF86EFAC),
        Icons.check_circle_outline_rounded,
      );
    }
    if (run.isFailed) {
      return (
        const Color(0xFFFEE2E2),
        const Color(0xFFBA1A1A),
        const Color(0xFFFCA5A5),
        Icons.error_outline_rounded,
      );
    }
    if (run.isPurged) {
      return (
        const Color(0xFFF3EFE9),
        const Color(0xFF6B584E),
        const Color(0xFFD9CFC5),
        Icons.cleaning_services_outlined,
      );
    }
    return (
      const Color(0xFFFEF3C7),
      const Color(0xFFB45309),
      const Color(0xFFFCD34D),
      Icons.sync_rounded,
    );
  }

  Future<void> _copySha256(BuildContext context, String digest) async {
    await Clipboard.setData(ClipboardData(text: digest));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Đã sao chép mã kiểm chứng SHA-256 của bản sao lưu'),
        backgroundColor: Color(0xFF2B1810),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = pageData.items;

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: const BoxDecoration(
              color: Color(0xFFFBF6EE),
              borderRadius: BorderRadius.vertical(top: Radius.circular(17)),
              border: Border(bottom: BorderSide(color: Color(0xFFE8DAC0))),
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
                        color: const Color(0xFF7A1518),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.storage_rounded,
                        size: 18,
                        color: Color(0xFFF5D061),
                      ),
                    ),
                    const SizedBox(width: 10),
                    const Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Lịch Sử Các Bản Sao Lưu Hệ Thống',
                            style: TextStyle(
                              fontFamily: 'Merriweather',
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF5D0E12),
                            ),
                          ),
                          Text(
                            'Lưu trữ định dạng AES-256-GCM (.ffbk), tải về kiểm chứng hoặc diễn tập phục hồi an toàn',
                            style: TextStyle(
                              fontFamily: 'Be Vietnam Pro',
                              fontSize: 11.5,
                              color: Color(0xFF6B584E),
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
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: const Color(0xFFE2CFA5)),
                  ),
                  child: Text(
                    '${pageData.totalItems} bản sao lưu',
                    style: const TextStyle(
                      fontFamily: 'Be Vietnam Pro',
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF7A1518),
                    ),
                  ),
                ),
              ],
            ),
          ),

          if (items.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 38, horizontal: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.backup_outlined,
                    size: 40,
                    color: Color(0xFF9A8B82),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Chưa có bản sao lưu nào được ghi nhận',
                    style: TextStyle(
                      fontFamily: 'Be Vietnam Pro',
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF2B1810),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Nhấn Tạo Sao Lưu Thủ Công ở phía trên để tạo bản sao lưu mã hóa đầu tiên.',
                    style: TextStyle(
                      fontFamily: 'Be Vietnam Pro',
                      fontSize: 12,
                      color: Color(0xFF7A6A60),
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
                color: Color(0xFFFAF8F4),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(17),
                ),
                border: Border(top: BorderSide(color: Color(0xFFE8DAC0))),
              ),
              child: Wrap(
                spacing: 12,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Trang ${pageData.page + 1} / '
                    '${pageData.totalPages == 0 ? 1 : pageData.totalPages} '
                    '• Tổng ${pageData.totalItems} bản sao lưu',
                    style: const TextStyle(
                      fontFamily: 'Be Vietnam Pro',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF4A3B32),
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
                        label: const Text('Trước'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF7A1518),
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
                          foregroundColor: const Color(0xFF7A1518),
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
        border: Border.all(color: const Color(0xFFE6D7BC)),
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
          horizontalInside: BorderSide(color: Color(0xFFF2EAE0)),
        ),
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          TableRow(
            decoration: const BoxDecoration(color: Color(0xFFF6EFE3)),
            children: [
              _headerCell('Bản Sao Lưu & Nguồn Tạo'),
              _headerCell('Thời Điểm & Thời Lượng'),
              _headerCell('Quy Mô & Sổ Cái'),
              _headerCell('Mã Hóa & SHA-256'),
              _headerCell('Trạng Thái'),
              _headerCell('Thao Tác An Toàn', alignRight: true),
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
        color: isAlternate ? const Color(0xFFFFFDF9) : Colors.white,
      ),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                run.backupId,
                style: const TextStyle(
                  fontFamily: 'JetBrains Mono',
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F1610),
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
                          ? const Color(0xFFFEF3C7)
                          : const Color(0xFFE0F2FE),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      run.triggerTypeLabel,
                      style: TextStyle(
                        fontFamily: 'Be Vietnam Pro',
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: isManual
                            ? const Color(0xFF9C5E12)
                            : const Color(0xFF0369A1),
                      ),
                    ),
                  ),
                  if (run.requestedBy != null && run.requestedBy!.isNotEmpty)
                    Text(
                      run.requestedBy!,
                      style: const TextStyle(
                        fontFamily: 'Be Vietnam Pro',
                        fontSize: 10.5,
                        color: Color(0xFF6B584E),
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
                  fontFamily: 'Be Vietnam Pro',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2B1810),
                ),
              ),
              Text(
                'Thời lượng: ${run.formattedDuration}',
                style: const TextStyle(
                  fontFamily: 'Be Vietnam Pro',
                  fontSize: 10.5,
                  color: Color(0xFF7A6A60),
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
                '${run.formattedFileSize} • ${run.tableCount ?? 0} bảng',
                style: const TextStyle(
                  fontFamily: 'Be Vietnam Pro',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1F1610),
                ),
              ),
              Text(
                '${run.rowCount ?? 0} dòng • ${run.ledgerEntryCount ?? 0} Sổ cái',
                style: const TextStyle(
                  fontFamily: 'Be Vietnam Pro',
                  fontSize: 10.5,
                  color: Color(0xFF6B584E),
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
                  fontFamily: 'Be Vietnam Pro',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF2B1810),
                ),
              ),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      run.shortSha256,
                      style: const TextStyle(
                        fontFamily: 'JetBrains Mono',
                        fontSize: 10.5,
                        color: Color(0xFF6B584E),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (run.sha256Digest != null && run.sha256Digest!.isNotEmpty)
                    IconButton(
                      tooltip: 'Sao chép SHA-256',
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
                          fontFamily: 'Be Vietnam Pro',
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
                      fontFamily: 'Be Vietnam Pro',
                      fontSize: 10,
                      color: Color(0xFFBA1A1A),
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
                label: const Text('Tải tệp'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF7A1518),
                  side: const BorderSide(color: Color(0xFFD9B8B8)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  minimumSize: const Size(0, 32),
                  textStyle: const TextStyle(
                    fontFamily: 'Be Vietnam Pro',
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
                label: const Text('Phục hồi an toàn'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF0F766E),
                  side: const BorderSide(color: Color(0xFF99F6E4)),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  minimumSize: const Size(0, 32),
                  textStyle: const TextStyle(
                    fontFamily: 'Be Vietnam Pro',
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
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE6D7BC)),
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
                  style: const TextStyle(
                    fontFamily: 'JetBrains Mono',
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1F1610),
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
                          fontFamily: 'Be Vietnam Pro',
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
              fontFamily: 'Be Vietnam Pro',
              fontSize: 11.5,
              color: Color(0xFF5C4A42),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${run.formattedFileSize} • ${run.tableCount ?? 0} bảng • ${run.rowCount ?? 0} dòng • ${run.ledgerEntryCount ?? 0} Sổ cái',
            style: const TextStyle(
              fontFamily: 'Be Vietnam Pro',
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF2B1810),
            ),
          ),
          if (run.sha256Digest != null && run.sha256Digest!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'SHA-256: ${run.shortSha256}',
              style: const TextStyle(
                fontFamily: 'JetBrains Mono',
                fontSize: 10.5,
                color: Color(0xFF6B584E),
              ),
            ),
          ],
          if (run.errorMessage != null && run.errorMessage!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              run.errorMessage!,
              style: const TextStyle(
                fontFamily: 'Be Vietnam Pro',
                fontSize: 11,
                color: Color(0xFFBA1A1A),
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
                label: const Text('Tải tệp'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF7A1518),
                  minimumSize: const Size(0, 34),
                ),
              ),
              OutlinedButton.icon(
                onPressed: (!run.canRehearse || isBusy)
                    ? null
                    : () => onRestoreBackup(run),
                icon: const Icon(Icons.restore_page_outlined, size: 15),
                label: const Text('Phục hồi an toàn'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF0F766E),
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
          fontFamily: 'Be Vietnam Pro',
          fontSize: 11.5,
          fontWeight: FontWeight.bold,
          color: Color(0xFF5D0E12),
        ),
      ),
    );
  }
}
