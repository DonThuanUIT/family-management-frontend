import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/error_message_box.dart';
import '../../data/models/settlement_models.dart';
import '../providers/settlement_providers.dart';

/// Modal Xác nhận thu hồi tiền thừa (hoàn ứng) hoặc chi bù tiền thiếu cho Thủ quỹ (Task #199 - US-56).
class ConfirmSettlementBalanceDialog extends ConsumerStatefulWidget {
  final SettlementModel settlement;

  const ConfirmSettlementBalanceDialog({super.key, required this.settlement});

  static Future<bool?> show(
    BuildContext context, {
    required SettlementModel settlement,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ConfirmSettlementBalanceDialog(settlement: settlement),
    );
  }

  @override
  ConsumerState<ConfirmSettlementBalanceDialog> createState() =>
      _ConfirmSettlementBalanceDialogState();
}

class _ConfirmSettlementBalanceDialogState
    extends ConsumerState<ConfirmSettlementBalanceDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _notesController;
  String _paymentMethod = 'TIEN_MAT'; // TIEN_MAT, CHUYEN_KHOAN
  bool _isSubmitting = false;

  static const Color primaryColor = AppColors.primary;
  static const Color emeraldColor = AppColors.tealLedger;
  static const Color amberColor = AppColors.amber;

  @override
  void initState() {
    super.initState();
    final defaultAmount = widget.settlement.absDifferenceAmount;
    _amountController = TextEditingController(
      text: NumberFormat('#,###', 'vi_VN').format(defaultAmount.round()),
    );
    _notesController = TextEditingController();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  bool get _isDeficit => widget.settlement.isDeficit; // Quỹ chi bù

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    final clean = _amountController.text.replaceAll(RegExp(r'[^0-9]'), '');
    final amountVal = double.tryParse(clean) ?? 0.0;

    setState(() => _isSubmitting = true);

    try {
      final controller = ref.read(settlementActionControllerProvider);
      await controller.confirmSettlementBalance(
        ConfirmSettlementBalanceRequestDto(
          advanceVoucherId: widget.settlement.advanceVoucherId,
          amount: amountVal,
          paymentMethod: _paymentMethod,
          notes: _notesController.text.trim().isNotEmpty
              ? _notesController.text.trim()
              : null,
        ),
      );

      if (mounted) {
        Navigator.of(context).pop(true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: emeraldColor,
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _isDeficit
                        ? 'Đã xác nhận chi bù tiền thiếu! Khoản tạm ứng chuyển sang "Đã tất toán".'
                        : 'Đã xác nhận thu hồi tiền thừa (hoàn ứng)! Khoản tạm ứng chuyển sang "Đã tất toán".',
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
          title: 'Xác nhận chênh lệch thất bại',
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
            // Header
            Container(
              padding: const EdgeInsets.fromLTRB(20, 18, 16, 16),
              decoration: BoxDecoration(
                color: _isDeficit
                    ? const Color(0xFFFEF3C7)
                    : const Color(0xFFE0F2FE),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
                border: Border(
                  bottom: BorderSide(
                    color: _isDeficit ? amberColor : emeraldColor,
                    width: 0.8,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: (_isDeficit ? amberColor : emeraldColor).withAlpha(
                        30,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      _isDeficit
                          ? Icons.add_card_rounded
                          : Icons.account_balance_wallet_rounded,
                      color: _isDeficit ? amberColor : emeraldColor,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isDeficit
                              ? 'Xác Nhận Chi Bù Tiền Thiếu'
                              : 'Xác Nhận Hoàn Ứng (Thu Hồi Tiền Thừa)',
                          style: TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 15.5,
                            fontWeight: FontWeight.bold,
                            color: _isDeficit
                                ? amberColor
                                : const Color(0xFF065F46),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Đóng khoản tạm ứng sang "Settled" (Đã tất toán)',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: _isDeficit
                                ? amberColor
                                : const Color(0xFF047857),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.close,
                      size: 20,
                      color: Color(0xFF6B5E55),
                    ),
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Form body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Tóm tắt thông tin số liệu đối soát
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF9F8F6),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: const Color(0xFFE8E4DF)),
                        ),
                        child: Column(
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'Người nhận tạm ứng:',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.inkSecondary,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    widget.settlement.recipientName ??
                                        widget.settlement.recipientMemberId ??
                                        'N/A',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.end,
                                    style: const TextStyle(
                                      fontSize: 12.5,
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
                                const Text(
                                  'Số tiền tạm ứng ban đầu:',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.inkSecondary,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    widget.settlement.formattedAdvanceAmount,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.end,
                                    style: AppTypography.mono(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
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
                                const Text(
                                  'Số tiền thực tế đã chi:',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.inkSecondary,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    widget
                                        .settlement
                                        .formattedActualExpenseAmount,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.end,
                                    style: AppTypography.mono(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: primaryColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 14, color: AppColors.border),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: Text(
                                    _isDeficit
                                        ? 'Số tiền quỹ chi bù thêm:'
                                        : 'Số tiền thu hồi về quỹ:',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  widget.settlement.formattedDifferenceAmount,
                                  style: AppTypography.mono(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: _isDeficit
                                        ? amberColor
                                        : emeraldColor,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Input xác nhận số tiền
                      Text(
                        _isDeficit
                            ? 'Số tiền chi bù thực tế (VNĐ) *'
                            : 'Số tiền hoàn trả thực tế (VNĐ) *',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1F1610),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _amountController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onChanged: (val) {
                          final clean = val.replaceAll(RegExp(r'[^0-9]'), '');
                          final numVal = double.tryParse(clean) ?? 0.0;
                          if (clean.isNotEmpty) {
                            final formatted = NumberFormat(
                              '#,###',
                              'vi_VN',
                            ).format(numVal.round());
                            if (formatted != val) {
                              _amountController.value = TextEditingValue(
                                text: formatted,
                                selection: TextSelection.collapsed(
                                  offset: formatted.length,
                                ),
                              );
                            }
                          }
                        },
                        decoration: InputDecoration(
                          suffixText: 'đ',
                          suffixStyle: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1F1610),
                          ),
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                              color: Color(0xFFD6C7BC),
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(
                              color: _isDeficit ? amberColor : emeraldColor,
                              width: 1.5,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Vui lòng nhập số tiền';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 14),

                      // Phương thức thanh toán
                      const Text(
                        'Phương thức thanh toán *',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1F1610),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: InkWell(
                              onTap: () =>
                                  setState(() => _paymentMethod = 'TIEN_MAT'),
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: _paymentMethod == 'TIEN_MAT'
                                      ? primaryColor.withAlpha(20)
                                      : AppColors.canvas,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: _paymentMethod == 'TIEN_MAT'
                                        ? primaryColor
                                        : AppColors.borderStrong,
                                    width: _paymentMethod == 'TIEN_MAT'
                                        ? 1.5
                                        : 1.0,
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.payments_outlined,
                                      size: 16,
                                      color: _paymentMethod == 'TIEN_MAT'
                                          ? primaryColor
                                          : AppColors.inkSecondary,
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        'Tiền mặt',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.bold,
                                          color: _paymentMethod == 'TIEN_MAT'
                                              ? primaryColor
                                              : AppColors.inkSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: InkWell(
                              onTap: () => setState(
                                () => _paymentMethod = 'CHUYEN_KHOAN',
                              ),
                              borderRadius: BorderRadius.circular(10),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: _paymentMethod == 'CHUYEN_KHOAN'
                                      ? emeraldColor.withAlpha(20)
                                      : AppColors.canvas,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: _paymentMethod == 'CHUYEN_KHOAN'
                                        ? emeraldColor
                                        : AppColors.borderStrong,
                                    width: _paymentMethod == 'CHUYEN_KHOAN'
                                        ? 1.5
                                        : 1.0,
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.account_balance_outlined,
                                      size: 16,
                                      color: _paymentMethod == 'CHUYEN_KHOAN'
                                          ? emeraldColor
                                          : AppColors.inkSecondary,
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        'Chuyển khoản (VietQR)',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.bold,
                                          color:
                                              _paymentMethod == 'CHUYEN_KHOAN'
                                              ? emeraldColor
                                              : AppColors.inkSecondary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      // Ghi chú của thủ quỹ
                      const Text(
                        'Ghi chú xác nhận của Thủ quỹ',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1F1610),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _notesController,
                        maxLines: 2,
                        decoration: InputDecoration(
                          hintText: 'VD: Đã nhận tiền mặt tại bàn thủ quỹ / Đã chuyển khoản qua VietQR...',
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
                            borderSide: BorderSide(
                              color: _isDeficit ? amberColor : emeraldColor,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Footer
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
                    child: const Text('Hủy'),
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
                        : const Icon(Icons.check_circle_rounded, size: 16),
                    label: Text(
                      _isSubmitting
                          ? 'Đang xử lý...'
                          : (_isDeficit
                                ? 'Xác Nhận Đã Chi Bù'
                                : 'Xác Nhận Đã Thu Hồi'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isDeficit ? amberColor : emeraldColor,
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
