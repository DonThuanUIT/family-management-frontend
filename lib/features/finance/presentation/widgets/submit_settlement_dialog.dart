import 'package:file_picker/file_picker.dart';

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/vnd_amount_input.dart';
import '../../../../core/widgets/error_message_box.dart';
import '../../data/models/advance_voucher_models.dart';
import '../../data/models/settlement_models.dart';
import '../providers/settlement_providers.dart';

import '../../../../core/l10n/app_translator.dart';

/// Hộp thoại nộp hồ sơ quyết toán chi tiêu thực tế cho người nhận tạm ứng (Task #190 - US-54).
class SubmitSettlementDialog extends ConsumerStatefulWidget {
  final AdvanceVoucherModel voucher;
  final SettlementModel? initialSettlement;

  const SubmitSettlementDialog({
    super.key,
    required this.voucher,
    this.initialSettlement,
  });

  static Future<bool?> show(
    BuildContext context, {
    required AdvanceVoucherModel voucher,
    SettlementModel? initialSettlement,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => SubmitSettlementDialog(
        voucher: voucher,
        initialSettlement: initialSettlement,
      ),
    );
  }

  @override
  ConsumerState<SubmitSettlementDialog> createState() =>
      _SubmitSettlementDialogState();
}

class _SubmitSettlementDialogState
    extends ConsumerState<SubmitSettlementDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _expenseController;
  late final TextEditingController _notesController;
  late final TextEditingController _urlController;

  final List<Uint8List> _pickedFileBytes = [];
  final List<String> _pickedFileNames = [];
  final List<String> _enteredUrls = [];

  bool _isSubmitting = false;
  double _calculatedActual = 0.0;

  bool get _isResubmission =>
      widget.initialSettlement?.settlementStatus ==
      ExpenseSettlementStatusEnum.needsExplanation;

  static const Color primaryColor = AppColors.primary; // Đỏ huyết dụ
  static const Color amberColor = AppColors.amber;
  static const Color successColor = AppColors.emerald;
  static const Color infoColor = AppColors.tealLedger;

  @override
  void initState() {
    super.initState();
    final initAmount =
        widget.initialSettlement?.actualExpenseAmount ??
        widget.voucher.advanceAmount.toDouble();
    _calculatedActual = initAmount;

    _expenseController = TextEditingController(
      text: NumberFormat('#,###', 'vi_VN').format(initAmount.round()),
    );
    _notesController = TextEditingController(
      text: widget.initialSettlement?.expenseNotes ?? '',
    );
    _urlController = TextEditingController();

    if (!_isResubmission &&
        widget.initialSettlement?.invoiceAttachmentUrl != null) {
      _enteredUrls.addAll(widget.initialSettlement!.invoiceAttachmentUrls);
    }
  }

  @override
  void dispose() {
    _expenseController.dispose();
    _notesController.dispose();
    _urlController.dispose();
    super.dispose();
  }

  double get _advanceAmount => widget.voucher.advanceAmount.toDouble();

  /// Chênh lệch = Thực chi - Tạm ứng
  /// > 0: Quỹ chi thêm; < 0: Thành viên hoàn ứng; == 0: Khớp đúng
  double get _difference => _calculatedActual - _advanceAmount;

  Future<void> _pickImages() async {
    try {
      final result = await FilePicker.pickFiles(type: FileType.image);

      if (result.isNotEmpty) {
        for (final f in result) {
          final bytes = await f.readAsBytes();
          _pickedFileBytes.add(bytes);
          _pickedFileNames.add(f.name);
        }
        setState(() {});
      }
    } catch (e) {
      if (mounted) {
        showErrorMessageBox(
          context: context,
          error: appTr('Không thể chọn tệp ảnh: $e'),
          title: appTr('Lỗi chọn tệp'),
        );
      }
    }
  }

  bool _addUrl() {
    final text = _urlController.text.trim();
    if (text.isEmpty) return true;
    final uri = Uri.tryParse(text);
    if (uri == null ||
        !{'http', 'https'}.contains(uri.scheme.toLowerCase()) ||
        uri.host.isEmpty ||
        (_isResubmission &&
            widget.initialSettlement!.invoiceAttachmentUrls.contains(text))) {
      showErrorMessageBox(
        context: context,
        error: appTr(
          'Vui lòng nhập đường dẫn HTTP hoặc HTTPS của chứng từ mới.',
        ),
        title: appTr('Chứng từ chưa hợp lệ'),
      );
      return false;
    }
    setState(() {
      _enteredUrls.add(text);
      _urlController.clear();
    });
    return true;
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate() || !_addUrl()) return;

    if (_calculatedActual < 0) {
      showErrorMessageBox(
        context: context,
        error: appTr('Số tiền chi tiêu thực tế không thể âm.'),
        title: appTr('Dữ liệu không hợp lệ'),
      );
      return;
    }

    if (_pickedFileBytes.isEmpty &&
        _enteredUrls.isNotEmpty &&
        _calculatedActual > 0) {
      showErrorMessageBox(
        context: context,
        error: appTr(
          'Liên kết chỉ để tham khảo. Vui lòng tải ảnh chứng từ trước khi gửi.',
        ),
        title: appTr('Thiếu tệp chứng từ'),
      );
      return;
    }
    if (_pickedFileBytes.isEmpty && _enteredUrls.isEmpty) {
      if (_isResubmission) {
        showErrorMessageBox(
          context: context,
          error: appTr('Vui lòng đính kèm chứng từ mới trước khi gửi lại.'),
          title: appTr('Thiếu chứng từ mới'),
        );
        return;
      }
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: amberColor, size: 22),
              SizedBox(width: 8),
              Text(
                appTr('Chưa đính kèm hóa đơn'),
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: Text(
            appTr(
              'Bạn chưa tải lên ảnh hóa đơn hoặc chứng từ chi tiêu. Thủ quỹ có thể yêu cầu giải trình hoặc từ chối chứng từ nếu thiếu minh chứng.\n\nBạn có chắc chắn muốn nộp hồ sơ quyết toán?',
            ),
            style: TextStyle(fontSize: 13, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(appTr('Bổ sung ảnh')),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
              ),
              child: Text(appTr('Tiếp tục nộp')),
            ),
          ],
        ),
      );
      if (confirm != true) return;
    }

    setState(() => _isSubmitting = true);

    try {
      final combinedUrls = _enteredUrls.join(';');
      final request = SubmitReceiptsRequestDto(
        advanceVoucherId: widget.voucher.advanceVoucherId,
        actualExpenseAmount: _calculatedActual,
        expenseNotes: _notesController.text.trim().isNotEmpty
            ? _notesController.text.trim()
            : null,
        invoiceAttachmentUrl: combinedUrls.isNotEmpty ? combinedUrls : null,
      );

      final controller = ref.read(settlementActionControllerProvider);
      await controller.submitReceipts(
        request,
        files: _pickedFileBytes.isNotEmpty ? _pickedFileBytes : null,
        fileNames: _pickedFileNames.isNotEmpty ? _pickedFileNames : null,
      );

      if (mounted) {
        Navigator.of(context).pop(true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: Color(0xFF047857),
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white, size: 18),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    appTr(
                      'Đã nộp hồ sơ quyết toán thành công! Trạng thái chuyển sang "Chờ đối soát".',
                    ),
                    style: TextStyle(fontWeight: FontWeight.bold),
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
          title: appTr('Nộp quyết toán thất bại'),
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
    final isDesktop = MediaQuery.of(context).size.width >= 720;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: Colors.white,
      insetPadding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 40 : 16,
        vertical: 24,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: isDesktop ? 620 : double.infinity,
          maxHeight: MediaQuery.of(context).size.height * 0.9,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Header trang trọng
            Container(
              padding: const EdgeInsets.fromLTRB(20, 18, 16, 16),
              decoration: const BoxDecoration(
                color: Color(0xFFFAF7F2),
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                border: Border(bottom: BorderSide(color: Color(0xFFEADBCE))),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: primaryColor.withAlpha(25),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.receipt_long_rounded,
                      color: primaryColor,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          appTr('Nộp Quyết Toán & Chứng Từ Thực Chi'),
                          style: TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 15.5,
                            fontWeight: FontWeight.bold,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          appTr(
                            'Phiếu tạm ứng: ${widget.voucher.advanceVoucherId}',
                          ),
                          style: AppTypography.mono(
                            fontSize: 11.5,
                            color: AppColors.inkMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.close,
                      size: 20,
                      color: Color(0xFF8A7A70),
                    ),
                    onPressed: _isSubmitting
                        ? null
                        : () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // 2. Body scrollable
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Card thông tin khoản tạm ứng ban đầu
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
                                Text(
                                  appTr('Hạng mục công việc:'),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppColors.inkSecondary,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    widget.voucher.taskName ??
                                        appTr('Chưa xác định'),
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
                                    widget.voucher.recipientMemberName ??
                                        widget.voucher.recipientMemberId,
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
                            const Divider(height: 14, color: AppColors.border),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  appTr('Số tiền đã nhận tạm ứng:'),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.ink,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    widget.voucher.formattedAdvanceAmount,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTypography.mono(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: primaryColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Input số tiền thực chi
                      Text(
                        appTr('Số tiền thực chi thực tế (VNĐ) *'),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1F1610),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _expenseController,
                        keyboardType: TextInputType.number,
                        inputFormatters: const [VndAmountFormatter()],
                        onChanged: (value) {
                          setState(
                            () =>
                                _calculatedActual = parseVndAmount(value) ?? 0,
                          );
                        },
                        decoration: InputDecoration(
                          hintText: appTr('Nhập số tiền thực chi...'),
                          suffixIcon: const VndAmountSuffix(),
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
                            borderSide: const BorderSide(
                              color: primaryColor,
                              width: 1.5,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return appTr('Vui lòng nhập số tiền thực chi');
                          }
                          final clean = value.replaceAll(RegExp(r'[^0-9]'), '');
                          if (double.tryParse(clean) == null) {
                            return appTr('Số tiền không hợp lệ');
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 10),

                      // Thanh đối soát chênh lệch tự động tức thời
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: _difference > 0
                              ? const Color(0xFFFEF3C7) // Quỹ chi bù
                              : (_difference < 0
                                    ? const Color(
                                        0xFFE0F2FE,
                                      ) // Thành viên hoàn trả
                                    : const Color(0xFFDCFCE7)), // Khớp đúng
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: _difference > 0
                                ? amberColor
                                : (_difference < 0 ? infoColor : successColor),
                            width: 0.8,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              _difference > 0
                                  ? Icons.add_circle_outline
                                  : (_difference < 0
                                        ? Icons.remove_circle_outline
                                        : Icons.check_circle_outline),
                              size: 18,
                              color: _difference > 0
                                  ? amberColor
                                  : (_difference < 0
                                        ? infoColor
                                        : successColor),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _difference > 0
                                        ? appTr('CHI BÙ: Thực chi vượt tạm ứng')
                                        : (_difference < 0
                                              ? appTr(
                                                  'HOÀN ỨNG: Thực chi ít hơn tạm ứng',
                                                )
                                              : appTr(
                                                  'ĐỐI SOÁT KHỚP ĐÚNG HOÀN TOÀN',
                                                )),
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: _difference > 0
                                          ? amberColor
                                          : (_difference < 0
                                                ? infoColor
                                                : successColor),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _difference > 0
                                        ? appTr(
                                            'Quỹ sự kiện cần chi trả thêm: ${AppFormatters.formatVnd(_difference.round())}',
                                          )
                                        : (_difference < 0
                                              ? appTr(
                                                  'Thành viên cần nộp lại cho quỹ: ${AppFormatters.formatVnd(_difference.abs().round())}',
                                                )
                                              : appTr(
                                                  'Số tiền thực tế vừa khớp đúng với khoản tạm ứng ban đầu.',
                                                )),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF1F1610),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Ghi chú chi tiêu giải trình
                      Text(
                        appTr('Ghi chú giải trình chi tiêu'),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1F1610),
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _notesController,
                        maxLines: 3,
                        decoration: InputDecoration(
                          hintText: appTr(
                            'Mô tả chi tiết các khoản chi, lý do vượt ngân sách (nếu có)...',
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
                              color: primaryColor,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 18),

                      // Upload ảnh hóa đơn / chứng từ
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _isResubmission
                                  ? appTr('Chứng từ mới')
                                  : appTr('Ảnh hóa đơn / Biên lai thanh toán'),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF1F1610),
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: _pickImages,
                            icon: const Icon(
                              Icons.add_photo_alternate_outlined,
                              size: 16,
                            ),
                            label: Text(
                              appTr('Chọn ảnh từ máy'),
                              style: TextStyle(fontSize: 12),
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: primaryColor,
                            ),
                          ),
                        ],
                      ),

                      // Danh sách ảnh đã chọn
                      if (_pickedFileBytes.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: List.generate(_pickedFileBytes.length, (
                            idx,
                          ) {
                            return Stack(
                              children: [
                                Container(
                                  width: 80,
                                  height: 80,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: const Color(0xFFD6C7BC),
                                    ),
                                    image: DecorationImage(
                                      image: MemoryImage(_pickedFileBytes[idx]),
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                                PositionBarRemove(
                                  onTap: () {
                                    setState(() {
                                      _pickedFileBytes.removeAt(idx);
                                      _pickedFileNames.removeAt(idx);
                                    });
                                  },
                                ),
                              ],
                            );
                          }),
                        ),
                      ],

                      const SizedBox(height: 10),

                      // Hoặc dán link ảnh/biên lai trực tuyến
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _urlController,
                              decoration: InputDecoration(
                                hintText: appTr(
                                  'Hoặc dán URL hóa đơn/biên lai (https://...)',
                                ),
                                hintStyle: const TextStyle(
                                  fontSize: 11.5,
                                  color: Color(0xFF9E8F84),
                                ),
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 10,
                                ),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                  borderSide: const BorderSide(
                                    color: Color(0xFFD6C7BC),
                                  ),
                                ),
                              ),
                              onFieldSubmitted: (_) => _addUrl(),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton(
                            onPressed: _addUrl,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFFFAF7F2),
                              foregroundColor: const Color(0xFF1F1610),
                              elevation: 0,
                              side: const BorderSide(color: Color(0xFFD6C7BC)),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            child: Text(
                              appTr('Thêm link'),
                              style: TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),

                      if (_enteredUrls.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Column(
                          children: _enteredUrls.asMap().entries.map((entry) {
                            final idx = entry.key;
                            final url = entry.value;
                            return Container(
                              margin: const EdgeInsets.only(bottom: 4),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3EFEA),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.link,
                                    size: 14,
                                    color: Color(0xFF8A7A70),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      url,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.mono(fontSize: 11),
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.close,
                                      size: 14,
                                      color: Color(0xFFBA1A1A),
                                    ),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                    onPressed: () {
                                      setState(
                                        () => _enteredUrls.removeAt(idx),
                                      );
                                    },
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            // 3. Footer Action Buttons
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(20),
                ),
                border: Border(top: BorderSide(color: Color(0xFFEADBCE))),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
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
                        : const Icon(Icons.send_rounded, size: 16),
                    label: Text(
                      _isSubmitting
                          ? appTr('Đang gửi hồ sơ...')
                          : (_isResubmission
                                ? appTr('Gửi lại chứng từ')
                                : appTr('Gửi Hồ Sơ Quyết Toán')),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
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

class PositionBarRemove extends StatelessWidget {
  final VoidCallback onTap;

  const PositionBarRemove({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 2,
      right: 2,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(2),
          decoration: const BoxDecoration(
            color: Color(0xFFBA1A1A),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.close, color: Colors.white, size: 12),
        ),
      ),
    );
  }
}
