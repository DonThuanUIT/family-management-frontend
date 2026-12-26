import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/error_message_box.dart';
import '../../data/models/settlement_models.dart';
import '../providers/settlement_providers.dart';

import '../../../../core/l10n/app_translator.dart';

/// Modal Từ chối chứng từ chi: Đổi status sang 'NeedsExplanation', lưu lý do từ chối,
/// và bật cờ cảnh báo chặn khóa sổ sự kiện (Task #196 - US-55).
class RejectSettlementDialog extends ConsumerStatefulWidget {
  final String advanceVoucherId;
  final String? taskName;
  final String? recipientName;
  final double? advanceAmount;

  const RejectSettlementDialog({
    super.key,
    required this.advanceVoucherId,
    this.taskName,
    this.recipientName,
    this.advanceAmount,
  });

  static Future<bool?> show(
    BuildContext context, {
    required String advanceVoucherId,
    String? taskName,
    String? recipientName,
    double? advanceAmount,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => RejectSettlementDialog(
        advanceVoucherId: advanceVoucherId,
        taskName: taskName,
        recipientName: recipientName,
        advanceAmount: advanceAmount,
      ),
    );
  }

  @override
  ConsumerState<RejectSettlementDialog> createState() =>
      _RejectSettlementDialogState();
}

class _RejectSettlementDialogState
    extends ConsumerState<RejectSettlementDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _reasonController;
  bool _isSubmitting = false;

  static const Color dangerColor = AppColors.danger; // Đỏ cờ báo chặn

  @override
  void initState() {
    super.initState();
    _reasonController = TextEditingController();
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      final controller = ref.read(settlementActionControllerProvider);
      await controller.rejectSettlement(
        RejectSettlementRequestDto(
          advanceVoucherId: widget.advanceVoucherId,
          rejectionReason: _reasonController.text.trim(),
        ),
      );

      if (mounted) {
        Navigator.of(context).pop(true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: dangerColor,
            content: Row(
              children: [
                const Icon(Icons.block_rounded, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    appTr(
                      'Đã từ chối chứng từ! Khoản tạm ứng chuyển sang "Cần giải trình" và bật cờ chặn khóa sổ.',
                    ),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        showErrorMessageBox(
          context: context,
          error: e,
          title: appTr('Từ chối chứng từ thất bại'),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 520,
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header cảnh báo
            Container(
              padding: const EdgeInsets.fromLTRB(20, 18, 16, 16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFDAD6).withAlpha(120),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
                border: const Border(
                  bottom: BorderSide(color: Color(0xFFFFB4AB)),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: dangerColor.withAlpha(20),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.gavel_rounded,
                      color: dangerColor,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          appTr('Từ Chối Chứng Từ Quyết Toán'),
                          style: TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 15.5,
                            fontWeight: FontWeight.bold,
                            color: dangerColor,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          appTr(
                            'Yêu cầu thành viên giải trình hoặc nộp lại chứng từ',
                          ),
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF410002),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.close,
                      size: 20,
                      color: Color(0xFF410002),
                    ),
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Nội dung Form
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Banner thông báo hậu quả (Bật cờ chặn khóa sổ)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF1F0),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFFFA39E)),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.report_problem_rounded,
                              color: dangerColor,
                              size: 20,
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    appTr('CẢNH BÁO CHẶN KHÓA SỔ SỰ KIỆN'),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.bold,
                                      color: dangerColor,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    appTr(
                                      'Khi từ chối, khoản chi sẽ chuyển trạng thái "Cần giải trình". sự kiện sẽ bị KHÓA CỨNG không thể kết thúc cho đến khi khoản chi này được giải quyết hợp lệ.',
                                    ),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: Color(0xFF1F1610),
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Tóm tắt khoản chi
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            appTr('Mã phiếu tạm ứng:'),
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              widget.advanceVoucherId,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.end,
                              style: AppTypography.mono(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (widget.recipientName != null) ...[
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              appTr('Người nhận tạm ứng:'),
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.inkSecondary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                widget.recipientName!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.end,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.ink,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],

                      const SizedBox(height: 16),

                      // Input lý do từ chối
                      Text(
                        appTr('Lý do từ chối chứng từ *'),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1F1610),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _reasonController,
                        maxLines: 4,
                        maxLength: 1000,
                        decoration: InputDecoration(
                          hintText: appTr(
                            'Nêu rõ lý do từ chối (VD: Hóa đơn mờ không đọc được số tiền, vượt chi 2.000.000 đ không rõ lý do, yêu cầu nộp lại biên lai đỏ...).',
                          ),
                          hintStyle: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF9E8F84),
                          ),
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.all(12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                              color: Color(0xFFD6C7BC),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                              color: dangerColor,
                              width: 1.5,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return appTr(
                              'Vui lòng nhập lý do từ chối chứng từ',
                            );
                          }
                          if (value.trim().length < 5) {
                            return appTr(
                              'Lý do từ chối phải có ít nhất 5 ký tự',
                            );
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Footer actions
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(20),
                ),
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              child: Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFD6C7BC)),
                      foregroundColor: const Color(0xFF6B5E55),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(appTr('Hủy')),
                  ),
                  const SizedBox(width: 10),
                  ElevatedButton.icon(
                    onPressed: _isSubmitting ? null : _handleSubmit,
                    icon: _isSubmitting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.close_rounded, size: 16),
                    label: Text(
                      _isSubmitting
                          ? appTr('Đang ghi nhận...')
                          : appTr('Xác Nhận Từ Chối'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: dangerColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
