import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/files/member_file_actions.dart';
import '../../../finance/data/datasources/settlement_remote_datasource.dart';
import '../../../finance/presentation/providers/settlement_providers.dart';

import '../../../../core/l10n/app_translator.dart';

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
          content: Text(appTr('Đã lưu hóa đơn ($fileName)')),
          backgroundColor: AppColors.emerald,
        ),
      );
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(appTr('Không thể tải tệp chứng từ từ máy chủ.')),
          backgroundColor: AppColors.danger,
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
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          appTr('Chứng Từ & Hóa Đơn Chi Tiêu'),
                          style: TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: AppColors.ink,
                          ),
                        ),
                        Text(
                          taskName,
                          style: const TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 11.5,
                            color: AppColors.inkMuted,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: appTr('Đóng'),
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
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
      final infoRow = Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(
            Icons.picture_as_pdf_rounded,
            color: AppColors.danger,
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  storedName ?? appTr('Hóa đơn PDF #${index + 1}'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  url,
                  style: const TextStyle(
                    fontFamily: AppTypography.monoFamily,
                    fontSize: 10.5,
                    color: AppColors.inkMuted,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      );

      final actionButton = storedName != null
          ? FilledButton.icon(
              onPressed: () => _downloadPdf(context, ref, storedName),
              style: FilledButton.styleFrom(backgroundColor: AppColors.primary),
              icon: const Icon(Icons.download_rounded, size: 16),
              label: Text(appTr('Tải PDF')),
            )
          : OutlinedButton.icon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: url));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(appTr('Đã sao chép đường dẫn chứng từ')),
                  ),
                );
              },
              icon: const Icon(Icons.copy_rounded, size: 16),
              label: Text(appTr('Sao chép')),
            );

      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.canvas,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 420) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  infoRow,
                  const SizedBox(height: 10),
                  Align(alignment: Alignment.centerRight, child: actionButton),
                ],
              );
            }
            return Row(
              children: [
                Expanded(child: infoRow),
                const SizedBox(width: 10),
                actionButton,
              ],
            );
          },
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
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
                                color: AppColors.primary,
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
                  color: AppColors.inkMuted,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    storedName ?? url,
                    style: const TextStyle(
                      fontFamily: AppTypography.monoFamily,
                      fontSize: 10.5,
                      color: AppColors.inkMuted,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  tooltip: appTr('Sao chép đường dẫn'),
                  icon: const Icon(Icons.copy_rounded, size: 15),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: url));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(appTr('Đã sao chép đường dẫn hóa đơn')),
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
              color: AppColors.primary,
            ),
            const SizedBox(height: 8),
            Text(
              appTr('Không thể hiển thị trực tiếp ảnh hóa đơn'),
              style: TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.ink,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              url,
              style: const TextStyle(
                fontFamily: AppTypography.monoFamily,
                fontSize: 10.5,
                color: AppColors.inkMuted,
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
