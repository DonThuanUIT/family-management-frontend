import 'package:flutter/material.dart';
import 'package:familyfund_app/core/widgets/vnd_currency_text_form_field.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/error_message_box.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/vnd_amount_input.dart';
import '../../../genealogy/presentation/providers/genealogy_providers.dart';
import '../../../task/data/models/task_models.dart';
import '../../data/models/advance_voucher_models.dart';
import '../providers/advance_voucher_providers.dart';

import '../../../../core/l10n/app_translator.dart';

/// Giao diện Lập phiếu tạm ứng (CreateAdvanceVoucherSheet - US-46).
/// Gắn trực tiếp với hạng mục công việc (TaskModel) và tự động điền sẵn
/// các thông số định mức ngân sách, người phụ trách, thời hạn đối soát.
class CreateAdvanceVoucherSheet extends ConsumerStatefulWidget {
  final TaskModel task;

  const CreateAdvanceVoucherSheet({super.key, required this.task});

  static Future<AdvanceVoucherModel?> show(
    BuildContext context, {
    required TaskModel task,
  }) {
    return showModalBottomSheet<AdvanceVoucherModel>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CreateAdvanceVoucherSheet(task: task),
    );
  }

  @override
  ConsumerState<CreateAdvanceVoucherSheet> createState() =>
      _CreateAdvanceVoucherSheetState();
}

class _CreateAdvanceVoucherSheetState
    extends ConsumerState<CreateAdvanceVoucherSheet> {
  final _formKey = GlobalKey<FormState>();

  String? _recipientMemberId;
  late TextEditingController _amountController;
  late TextEditingController _notesController;

  late int _amountInt;
  late DateTime _receivedDate;
  late DateTime _settlementDeadline;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();

    final task = widget.task;
    _recipientMemberId = task.assignedMemberId;

    _amountInt = task.advanceBudget > 0 ? task.advanceBudget : 1000000;
    _amountController = TextEditingController(text: formatVndInput(_amountInt));

    _receivedDate = DateTime.now();
    _settlementDeadline = task.deadline.isAfter(DateTime.now())
        ? task.deadline
        : DateTime.now().add(const Duration(days: 3));

    _notesController = TextEditingController(
      text: appTr(
        'Tạm ứng kinh phí thực hiện hạng mục "${task.taskName}". Cam kết nộp hóa đơn/chứng từ đối soát trước ngày ${AppFormatters.formatDate(_settlementDeadline)}.',
      ),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickReceivedDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _receivedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      helpText: appTr('Chọn ngày nhận tiền tạm ứng'),
    );
    if (picked != null) {
      setState(() => _receivedDate = picked);
    }
  }

  Future<void> _pickSettlementDeadline() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _settlementDeadline.isBefore(_receivedDate)
          ? _receivedDate
          : _settlementDeadline,
      firstDate: _receivedDate,
      lastDate: DateTime.now().add(const Duration(days: 365)),
      helpText: appTr('Hạn nộp chứng từ / quyết toán'),
    );
    if (picked != null) {
      setState(() => _settlementDeadline = picked);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final amount =
        VndCurrencyTextFormField.amount(
          _amountController.text.replaceAll(RegExp(r'[^0-9]'), ''),
        ) ??
        0;
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(appTr('Số tiền tạm ứng phải lớn hơn 0 đ')),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final receivedDay = DateTime(
      _receivedDate.year,
      _receivedDate.month,
      _receivedDate.day,
    );
    final deadlineDay = DateTime(
      _settlementDeadline.year,
      _settlementDeadline.month,
      _settlementDeadline.day,
    );
    if (deadlineDay.isBefore(receivedDay)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            appTr('Hạn nộp chứng từ phải từ ngày nhận tiền trở về sau.'),
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final recipientId = _recipientMemberId;
    final members = ref.read(clanMembersProvider).value;
    if (recipientId == null ||
        members?.any((member) => member.memberId == recipientId) != true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(appTr('Vui lòng chọn người nhận tạm ứng.'))),
      );
      return;
    }
    setState(() => _isSubmitting = true);

    final request = CreateAdvanceVoucherRequestDto(
      taskId: widget.task.taskId,
      recipientMemberId: recipientId,
      advanceAmount: amount,
      receivedDate: _receivedDate,
      settlementDeadline: _settlementDeadline,
      commitmentNotes: _notesController.text.trim(),
    );

    try {
      final created = await ref
          .read(taskAdvanceVouchersProvider(widget.task.taskId).notifier)
          .createVoucher(request);

      if (mounted) {
        Navigator.of(context).pop(created);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              appTr(
                'Đã lập phiếu tạm ứng thành công cho "${widget.task.taskName}"!',
              ),
            ),
            backgroundColor: const Color(0xFF15803D),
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
            content: Text(
              appTr('Lỗi khi lập phiếu tạm ứng: ${formatErrorMessage(e)}'),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isDesktop = size.width >= 720;
    final keyboardPadding = MediaQuery.viewInsetsOf(context).bottom;
    final safeBottom = MediaQuery.paddingOf(context).bottom;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        24 + keyboardPadding + safeBottom,
      ),
      constraints: BoxConstraints(
        maxHeight: size.height * 0.9,
        maxWidth: isDesktop ? 600 : double.infinity,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Thanh kéo drag handle
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 1. Tiêu đề Header
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFF59E0B)),
                    ),
                    child: const Icon(
                      Icons.receipt_long_rounded,
                      color: Color(0xFFB45309),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          appTr('Lập Phiếu Tạm Ứng Kinh Phí'),
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1F1610),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          appTr('Hạng mục: ${widget.task.taskName}'),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF6B5E55),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close, color: Colors.grey),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // 2. Banner Thông Tin Hạng Mục Công Việc Gắn Kèm
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9F8F6),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE8E4DF)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.assignment_outlined,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            appTr(
                              'Mã việc: ${widget.task.taskId} • Định mức: ${widget.task.formattedAdvanceBudget}',
                            ),
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1F1610),
                            ),
                          ),
                          Text(
                            appTr(
                              'Hạn chót công việc: ${widget.task.formattedDeadline}',
                            ),
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF6B5E55),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 3. Người nhận tạm ứng
              Text(
                appTr('Người nhận tạm ứng *'),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F1610),
                ),
              ),
              const SizedBox(height: 6),
              ref
                  .watch(clanMembersProvider)
                  .when(
                    loading: () => const LinearProgressIndicator(),
                    error: (_, _) => TextButton(
                      onPressed: () => ref.invalidate(clanMembersProvider),
                      child: Text(appTr('Không thể tải thành viên. Thử lại')),
                    ),
                    data: (members) => DropdownButtonFormField<String>(
                      initialValue:
                          members.any(
                            (member) => member.memberId == _recipientMemberId,
                          )
                          ? _recipientMemberId
                          : null,
                      isExpanded: true,
                      menuMaxHeight: AppTheme.dropdownMenuMaxHeight,
                      borderRadius: AppTheme.dropdownBorderRadius,
                      dropdownColor: AppColors.surface,
                      style: AppTheme.dropdownTextStyle,
                      icon: AppTheme.dropdownIcon,
                      decoration: InputDecoration(
                        hintText: appTr('Chọn người nhận kinh phí'),
                        prefixIcon: Icon(Icons.person_outline, size: 20),
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (final member in members)
                          DropdownMenuItem(
                            value: member.memberId,
                            child: Text(
                              member.fullName,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: _isSubmitting
                          ? null
                          : (value) =>
                                setState(() => _recipientMemberId = value),
                      validator: (value) => value == null
                          ? appTr('Vui lòng chọn người nhận tạm ứng')
                          : null,
                    ),
                  ),
              const SizedBox(height: 14),

              // 4. Số tiền tạm ứng
              Text(
                appTr('Số tiền tạm ứng (VNĐ) *'),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1F1610),
                ),
              ),
              const SizedBox(height: 6),
              VndCurrencyTextFormField(
                controller: _amountController,
                onChanged: (value) => setState(() => _amountInt = value ?? 0),
                decoration: InputDecoration(
                  hintText: appTr('Nhập số tiền tạm ứng'),
                  prefixIcon: const Icon(Icons.payments_outlined, size: 20),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFD1D5DB)),
                  ),
                ),
                validator: (val) {
                  final amount =
                      VndCurrencyTextFormField.amount(val ?? '') ?? 0;
                  if (amount <= 0) {
                    return appTr('Số tiền tạm ứng phải lớn hơn 0 đ');
                  }
                  return null;
                },
              ),
              if (_amountInt > widget.task.advanceBudget &&
                  widget.task.advanceBudget > 0) ...[
                const SizedBox(height: 4),
                Text(
                  appTr(
                    'Lưu ý: Số tiền tạm ứng (${AppFormatters.formatVnd(_amountInt)}) đang vượt định mức dự toán (${widget.task.formattedAdvanceBudget})',
                  ),
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFFDC2626),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              const SizedBox(height: 14),

              // 5. Ngày nhận tiền & Hạn nộp chứng từ
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          appTr('Ngày nhận tiền *'),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1F1610),
                          ),
                        ),
                        const SizedBox(height: 6),
                        InkWell(
                          onTap: _pickReceivedDate,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFD1D5DB),
                              ),
                              color: Colors.white,
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.calendar_today_outlined,
                                  size: 16,
                                  color: AppColors.inkSecondary,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    AppFormatters.formatDate(_receivedDate),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          appTr('Hạn nộp chứng từ *'),
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1F1610),
                          ),
                        ),
                        const SizedBox(height: 6),
                        InkWell(
                          onTap: _pickSettlementDeadline,
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFD1D5DB),
                              ),
                              color: Colors.white,
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.event_available_outlined,
                                  size: 16,
                                  color: AppColors.inkSecondary,
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    AppFormatters.formatDate(
                                      _settlementDeadline,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // 6. Nội dung cam kết & Ghi chú
              Text(
                appTr('Nội dung cam kết & Ghi chú'),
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
                  hintText: appTr(
                    'Nội dung cam kết sử dụng và nộp chứng từ...',
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFD1D5DB)),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // 7. Action Button
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: _isSubmitting ? null : _submit,
                  icon: _isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_circle_outline, size: 18),
                  label: Text(
                    _isSubmitting
                        ? appTr('Đang lập phiếu...')
                        : appTr('Xác Nhận & Lập Phiếu Tạm Ứng'),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(48, 46),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
