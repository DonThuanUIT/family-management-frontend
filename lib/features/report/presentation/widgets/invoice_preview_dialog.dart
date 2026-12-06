import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/files/member_file_actions.dart';
import '../../../finance/data/datasources/settlement_remote_datasource.dart';
import '../../../finance/presentation/providers/settlement_providers.dart';

/// Hộp thoại xem hóa đơn / chứng từ đính kèm cho từng khoản chi đã tất toán.
/// Hỗ trợ cả ảnh/PDF lưu nội bộ (`CHUNG_TU_CHI/...`) lẫn URL ảnh bên ngoài.
class InvoicePreviewDialog extends ConsumerWidget {
  final String settlementVoucherId;
  final String taskName;
  final List<String> attachmentUrls;

  const InvoicePreviewDialog({
    super.key,
    required this.settlementVoucherId,
    required this.taskName,
    required this.attachmentUrls,
  });

  static Future<void> show(
    BuildContext context, {
    required String settlementVoucherId,
    required String taskName,
    required List<String> attachmentUrls,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => InvoicePreviewDialog(
        settlementVoucherId: settlementVoucherId,
        taskName: taskName,
        attachmentUrls: attachmentUrls,
      ),
    );
  }

  String? _storedFileName(String reference) {
    return RegExp(r'^CHUNG_TU_CHI/[^/]+/[^/]+/([^/]+)$')
        .firstMatch(reference)
        ?.group(1);
  }

  Future<void> _downloadPdf(
    BuildContext context,
    WidgetRef ref,
    String fileName,
  ) async {
    try {
      final bytes = await ref
          .read(settlementRemoteDataSourceProvider)
          .downloadReceipt(settlementVoucherId, fileName);
      if (!context.mounted) return;
      await ref
          .read(memberFileActionsProvider)
          .save(bytes, fileName, 'application/pdf');
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Đã lưu hóa đơn ($fileName)'),
          backgroundColor: const Color(0xFF2E8B43),
        ),
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Không thể tải tệp chứng từ từ máy chủ.'),
          backgroundColor: Color(0xFFBA1A1A),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Dialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 680),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 10, 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFBEBEB),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.receipt_long_outlined,
                      size: 20,
                      color: Color(0xFF8B1E1E),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Chứng Từ & Hóa Đơn Chi Tiêu',
                          style: TextStyle(
                            fontFamily: 'Be Vietnam Pro',
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1F1610),
                          ),
                        ),
                        Text(
                          taskName,
                          style: const TextStyle(
                            fontFamily: 'Be Vietnam Pro',
                            fontSize: 11.5,
                            color: Color(0xFF6B584E),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Đóng',
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFE8DFD8)),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < attachmentUrls.length; i++) ...[
                      if (i > 0) const SizedBox(height: 16),
                      _buildAttachmentCard(context, ref, attachmentUrls[i], i),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAttachmentCard(
    BuildContext context,
    WidgetRef ref,
    String url,
    int index,
  ) {
    final storedName = _storedFileName(url);
    final isPdf =
        (storedName != null && storedName.toLowerCase().endsWith('.pdf')) ||
        url.toLowerCase().endsWith('.pdf');

    if (isPdf) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFAF8F5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE5DDD5)),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.picture_as_pdf_rounded,
              color: Color(0xFFBA1A1A),
              size: 28,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    storedName ?? 'Hóa đơn PDF #${index + 1}',
                    style: const TextStyle(
                      fontFamily: 'Be Vietnam Pro',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1F1610),
                    ),
                  ),
                  Text(
                    url,
                    style: const TextStyle(
                      fontFamily: 'JetBrains Mono',
                      fontSize: 10.5,
                      color: Color(0xFF6B584E),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            if (storedName != null)
              FilledButton.icon(
                onPressed: () => _downloadPdf(context, ref, storedName),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF8B1E1E),
                ),
                icon: const Icon(Icons.download_rounded, size: 16),
                label: const Text('Tải PDF'),
              )
            else
              OutlinedButton.icon(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: url));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Đã sao chép đường dẫn chứng từ'),
                    ),
                  );
                },
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: const Text('Sao chép'),
              ),
          ],
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFAF8F5),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE5DDD5)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            constraints: const BoxConstraints(maxHeight: 380, minHeight: 160),
            color: const Color(0xFFF3EEE8),
            child: InteractiveViewer(
              child: storedName != null
                  ? ref
                        .watch(
                          settlementReceiptProvider((
                            settlementId: settlementVoucherId,
                            fileName: storedName,
                          )),
                        )
                        .when(
                          data: (bytes) => Image.memory(
                            bytes,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) =>
                                _brokenImagePlaceholder(url),
                          ),
                          loading: () => const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24),
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFF8B1E1E),
                              ),
                            ),
                          ),
                          error: (_, _) => _brokenImagePlaceholder(url),
                        )
                  : Image.network(
                      url,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => _brokenImagePlaceholder(url),
                    ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                const Icon(
                  Icons.link_rounded,
                  size: 14,
                  color: Color(0xFF6B584E),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    storedName ?? url,
                    style: const TextStyle(
                      fontFamily: 'JetBrains Mono',
                      fontSize: 10.5,
                      color: Color(0xFF6B584E),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: 'Sao chép đường dẫn',
                  icon: const Icon(Icons.copy_rounded, size: 15),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: url));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Đã sao chép đường dẫn hóa đơn'),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _brokenImagePlaceholder(String url) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.receipt_outlined,
              size: 40,
              color: Color(0xFF8B1E1E),
            ),
            const SizedBox(height: 8),
            const Text(
              'Không thể hiển thị trực tiếp ảnh hóa đơn',
              style: TextStyle(
                fontFamily: 'Be Vietnam Pro',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF2B1810),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              url,
              style: const TextStyle(
                fontFamily: 'JetBrains Mono',
                fontSize: 10.5,
                color: Color(0xFF6B584E),
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
