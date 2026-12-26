import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/models/advance_voucher_models.dart';
import '../providers/advance_voucher_providers.dart';

import '../../../../core/l10n/app_translator.dart';

/// Hộp thoại xác nhận đã giải ngân kinh phí dành riêng cho Thủ quỹ sự kiện (US-46).
class ConfirmDisbursementDialog extends ConsumerStatefulWidget {
  final AdvanceVoucherModel voucher;

  const ConfirmDisbursementDialog({super.key, required this.voucher});

  static Future<AdvanceVoucherModel?> show(
    BuildContext context, {
    required AdvanceVoucherModel voucher,
  }) {
    return showDialog<AdvanceVoucherModel>(
      context: context,
      builder: (_) => ConfirmDisbursementDialog(voucher: voucher),
    );
  }

  @override
  ConsumerState<ConfirmDisbursementDialog> createState() =>
      _ConfirmDisbursementDialogState();
}

class _ConfirmDisbursementDialogState
    extends ConsumerState<ConfirmDisbursementDialog> {
  final TextEditingController _notesController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _notesController.text = appTr(
      'Đã hoàn tất bàn giao tiền tạm ứng cho ${widget.voucher.recipientMemberName ?? widget.voucher.recipientMemberId}.',
    );
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    setState(() => _isSubmitting = true);
    final notes = _notesController.text.trim();

    try {
      final updated = await ref
          .read(taskAdvanceVouchersProvider(widget.voucher.taskId).notifier)
          .confirmDisbursement(
            widget.voucher.advanceVoucherId,
            notes: notes.isNotEmpty ? notes : null,
          );

      if (mounted) {
        Navigator.of(context).pop(updated);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              appTr(
                'Thủ quỹ đã xác nhận giải ngân thành công ${AppFormatters.formatVnd(widget.voucher.advanceAmount)}!',
              ),
            ),
            backgroundColor: AppColors.emerald,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(appTr('Lỗi khi xác nhận giải ngân: $e')),
            backgroundColor: AppColors.danger,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final voucher = widget.voucher;
    final recipientName =
        voucher.recipientMemberName ?? voucher.recipientMemberId;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      actionsPadding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.emeraldSoft,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.emerald.withAlpha(80)),
            ),
            child: const Icon(
              Icons.paid_outlined,
              color: AppColors.emerald,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  appTr('Xác nhận đã chi tiền'),
                  style: TextStyle(
                    fontFamily: AppTypography.serif,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.ink,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  appTr('Thủ quỹ sự kiện xác nhận giao tiền'),
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.emerald,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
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
              // Thông tin phiếu tạm ứng
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          appTr('Mã phiếu:'),
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            voucher.advanceVoucherId,
                            textAlign: TextAlign.end,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.mono(
                              fontSize: 11.5,
                              fontWeight: FontWeight.bold,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          appTr('Người nhận:'),
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            recipientName,
                            textAlign: TextAlign.end,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          appTr('Số tiền giải ngân:'),
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            AppFormatters.formatVnd(voucher.advanceAmount),
                            textAlign: TextAlign.end,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.mono(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppColors.emerald,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // Ghi chú giải ngân (VietQR / Tiền mặt)
              Text(
                appTr('Ghi chú giải ngân (Hình thức giao tiền):'),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _notesController,
                maxLines: 2,
                decoration: InputDecoration(
                  hintText: appTr(
                    'Ví dụ: Đã chuyển khoản VietQR / Giao tiền mặt tại từ đường...',
                  ),
                  filled: true,
                  fillColor: AppColors.surface,
                  contentPadding: const EdgeInsets.all(10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: AppColors.borderStrong),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: Text(
            appTr('Hủy'),
            style: TextStyle(color: AppColors.inkSecondary),
          ),
        ),
        ElevatedButton.icon(
          onPressed: _isSubmitting ? null : _confirm,
          icon: _isSubmitting
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.check_circle_rounded, size: 16),
          label: Text(
            _isSubmitting
                ? appTr('Đang xử lý...')
                : appTr('Xác nhận đã chi tiền'),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.emerald,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
        ),
      ],
    );
  }
}
