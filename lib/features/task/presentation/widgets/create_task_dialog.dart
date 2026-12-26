import '../../../../core/error/failures.dart';
import 'task_planning.dart';
import '../../../../core/widgets/vnd_currency_text_form_field.dart';
import '../../../../core/widgets/error_message_box.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../../event/data/models/event_models.dart';
import '../../data/models/task_models.dart';
import '../providers/task_providers.dart';
import 'assignee_picker_dialog.dart';

import '../../../../core/l10n/app_translator.dart';

/// Hộp thoại / Bottom Sheet tạo mới một hạng mục công việc chuẩn bị cho sự kiện (US-07).
class CreateTaskDialog extends ConsumerStatefulWidget {
  final EventModel event;

  const CreateTaskDialog({super.key, required this.event});

  /// Hiển thị thích ứng trên Web (Dialog) hoặc Mobile (ModalBottomSheet).
  static Future<bool?> show(BuildContext context, {required EventModel event}) {
    final isDesktop = MediaQuery.of(context).size.width >= 768;
    if (isDesktop) {
      return showDialog<bool>(
        context: context,
        builder: (_) => CreateTaskDialog(event: event),
      );
    } else {
      return showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: FractionallySizedBox(
            heightFactor: 0.88,
            child: CreateTaskDialog(event: event),
          ),
        ),
      );
    }
  }

  @override
  ConsumerState<CreateTaskDialog> createState() => _CreateTaskDialogState();
}

class _CreateTaskDialogState extends ConsumerState<CreateTaskDialog> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _detailsController = TextEditingController();
  final TextEditingController _budgetController = TextEditingController();

  late DateTime _selectedDeadline;
  late TimeOfDay _selectedTime;

  AssigneeSelection? _selectedAssignee;

  bool _isSubmitting = false;
  String? _clientDeadlineError;

  DateTime get _eventTime => widget.event.eventDatetime.toLocal();

  DateTime get _lastDeadline => _eventTime
      .subtract(const Duration(microseconds: 1))
      .copyWith(second: 0, millisecond: 0, microsecond: 0);

  DateTime _firstDeadlineAfter(DateTime now) => now
      .copyWith(second: 0, millisecond: 0, microsecond: 0)
      .add(const Duration(minutes: 1));

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final firstDeadline = _firstDeadlineAfter(now);
    final lastDeadline = _lastDeadline;
    final preferredDeadline = _eventTime
        .subtract(const Duration(days: 1))
        .copyWith(
          hour: 17,
          minute: 0,
          second: 0,
          millisecond: 0,
          microsecond: 0,
        );
    _selectedDeadline =
        preferredDeadline.isBefore(firstDeadline) ||
            preferredDeadline.isAfter(lastDeadline)
        ? lastDeadline
        : preferredDeadline;
    _selectedTime = TimeOfDay.fromDateTime(_selectedDeadline);
    _validateDeadlines(now);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _detailsController.dispose();
    _budgetController.dispose();
    super.dispose();
  }

  DateTime get _combinedDeadline {
    return DateTime(
      _selectedDeadline.year,
      _selectedDeadline.month,
      _selectedDeadline.day,
      _selectedTime.hour,
      _selectedTime.minute,
    );
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final firstDeadline = _firstDeadlineAfter(now);
    final lastDeadline = _lastDeadline;
    if (lastDeadline.isBefore(firstDeadline)) {
      setState(() => _validateDeadlines(now));
      return;
    }

    final firstDate = DateUtils.dateOnly(firstDeadline);
    final lastDate = DateUtils.dateOnly(lastDeadline);
    final selectedDate = DateUtils.dateOnly(_selectedDeadline);

    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate.isBefore(firstDate) ? firstDate : selectedDate,
      firstDate: firstDate,
      lastDate: lastDate,
      helpText: appTr('Chọn ngày hoàn thành'),
    );
    if (mounted && picked != null) {
      setState(() {
        _selectedDeadline = picked;
        _validateDeadlines(DateTime.now());
      });
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
      helpText: appTr('Chọn giờ hoàn thành'),
    );
    if (mounted && picked != null) {
      setState(() {
        _selectedTime = picked;
        _validateDeadlines(DateTime.now());
      });
    }
  }

  void _validateDeadlines(DateTime now) {
    final deadline = _combinedDeadline;
    final eventTime = _eventTime;

    if (!eventTime.isAfter(now)) {
      _clientDeadlineError = appTr(
        'Sự kiện đã diễn ra, không thể đặt hạn chót.',
      );
    } else if (_lastDeadline.isBefore(_firstDeadlineAfter(now))) {
      _clientDeadlineError = appTr(
        'Không còn thời điểm hợp lệ để đặt hạn chót trước sự kiện.',
      );
    } else if (!deadline.isAfter(now)) {
      _clientDeadlineError = appTr('Hãy chọn hạn chót sau thời điểm hiện tại.');
    } else if (!deadline.isBefore(eventTime)) {
      _clientDeadlineError = appTr(
        'Hạn chót phải trước ngày diễn ra sự kiện (${AppFormatters.formatDateTime(eventTime)})',
      );
    } else {
      _clientDeadlineError = null;
    }
  }

  Future<void> _selectAssignee() async {
    final selection = await AssigneePickerDialog.show(
      context,
      event: widget.event,
      initialSelection: _selectedAssignee,
    );
    if (selection != null) {
      setState(() {
        _selectedAssignee = selection.isAssigned ? selection : null;
      });
    }
  }

  Future<void> _submit() async {
    if (_isSubmitting || !canPlanTasks(widget.event, DateTime.now())) return;

    _validateDeadlines(DateTime.now());
    if (!_formKey.currentState!.validate() || _clientDeadlineError != null) {
      setState(() {});
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      await verifyPlanningWindow(ref, widget.event);
      if (!mounted) return;
      final request = CreateTaskRequestDto(
        taskName: _nameController.text.trim(),
        details: _detailsController.text.trim().isNotEmpty
            ? _detailsController.text.trim()
            : null,
        advanceBudget:
            VndCurrencyTextFormField.amount(_budgetController.text) ?? 0,
        deadline: _combinedDeadline,
        assignedBranchId: _selectedAssignee?.branchId,
        assignedMemberId: _selectedAssignee?.memberId,
      );

      await ref
          .read(taskListProvider(widget.event.eventId).notifier)
          .createTask(request);

      if (mounted) {
        setState(() => _isSubmitting = false);
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white, size: 18),
                SizedBox(width: 8),
                Text(appTr('Đã tạo công việc.')),
              ],
            ),
            backgroundColor: Color(0xFF047857),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(formatErrorMessage(e is Failure ? e.message : e)),
            backgroundColor: AppTheme.primaryCrimson,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final planning = canPlanTasks(
      widget.event,
      ref.watch(taskClockProvider(widget.event.eventDatetime)),
    );
    final canSetDeadline = !_lastDeadline.isBefore(
      _firstDeadlineAfter(DateTime.now()),
    );
    final content = Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.all(Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!planning)
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(planningClosedMessage),
            ),
          // Drag handle for mobile
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 12),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryCrimson.withAlpha(20),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.add_task,
                    color: AppTheme.primaryCrimson,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        appTr('Tạo công việc'),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1F1610),
                        ),
                      ),
                      Text(
                        appTr(
                          'Nhập thông tin công việc và chọn người phụ trách nếu đã có.',
                        ),
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFF6B5E55),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, size: 20),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Form Body
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Tên công việc
                    TextFormField(
                      controller: _nameController,
                      maxLength: 100,
                      decoration: InputDecoration(
                        labelText: appTr('Tên công việc *'),
                        hintText: appTr(
                          'Ví dụ: Mua hoa quả, chuẩn bị văn tế...',
                        ),
                        prefixIcon: Icon(Icons.assignment_outlined, size: 20),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().isEmpty) {
                          return appTr('Tên công việc không được để trống');
                        }
                        if (val.trim().length > 100) {
                          return appTr('Tên công việc tối đa 100 ký tự');
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),

                    // Nội dung chi tiết
                    TextFormField(
                      controller: _detailsController,
                      maxLength: 4000,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: appTr('Nội dung công việc (không bắt buộc)'),
                        hintText: appTr(
                          'Mô tả số lượng mâm quả, yêu cầu chuẩn bị...',
                        ),
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Ngân sách tạm ứng dự kiến (VNĐ - int)
                    VndCurrencyTextFormField(
                      controller: _budgetController,
                      enabled: !_isSubmitting,
                      decoration: InputDecoration(
                        labelText: appTr('Ngân sách tạm ứng dự kiến (VNĐ)'),
                        prefixIcon: Icon(Icons.payments_outlined, size: 20),
                        helperMaxLines: 3,
                        helperText: appTr(
                          'Đây là số tiền dự kiến. Thủ quỹ sẽ duyệt phiếu tạm ứng riêng.',
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Hạn chót
                    Text(
                      appTr('Hạn chót hoàn thành *'),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1F1610),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: OutlinedButton.icon(
                            onPressed: canSetDeadline ? _pickDate : null,
                            icon: const Icon(Icons.calendar_today, size: 16),
                            label: Text(
                              canSetDeadline
                                  ? AppFormatters.formatDate(_selectedDeadline)
                                  : appTr('Chọn ngày'),
                              style: const TextStyle(fontSize: 12.5),
                            ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: OutlinedButton.icon(
                            onPressed: canSetDeadline ? _pickTime : null,
                            icon: const Icon(Icons.access_time, size: 16),
                            label: Text(
                              canSetDeadline
                                  ? _selectedTime.format(context)
                                  : appTr('Chọn giờ'),
                              style: const TextStyle(fontSize: 12.5),
                            ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_clientDeadlineError != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        _clientDeadlineError!,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.primaryCrimson,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),

                    // Đối tượng nhận việc
                    Text(
                      appTr('Người hoặc nhánh phụ trách (không bắt buộc)'),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1F1610),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF9F8F6),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE8E4DF)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child:
                                _selectedAssignee != null &&
                                    _selectedAssignee!.isAssigned
                                ? Chip(
                                    avatar: CircleAvatar(
                                      backgroundColor: AppTheme.primaryCrimson,
                                      child: Text(
                                        _selectedAssignee!
                                                .displayName
                                                .isNotEmpty
                                            ? _selectedAssignee!
                                                  .displayName
                                                  .characters
                                                  .first
                                            : '?',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    label: Text(
                                      _selectedAssignee!.displayName,
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    onDeleted: () {
                                      setState(() {
                                        _selectedAssignee = null;
                                      });
                                    },
                                    deleteIcon: const Icon(
                                      Icons.close,
                                      size: 14,
                                    ),
                                  )
                                : Text(
                                    appTr('Chưa giao việc'),
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontStyle: FontStyle.italic,
                                      color: Colors.grey,
                                    ),
                                  ),
                          ),
                          const SizedBox(width: 8),
                          ElevatedButton.icon(
                            onPressed: _selectAssignee,
                            icon: const Icon(Icons.person_search, size: 16),
                            label: Text(
                              appTr('Chọn'),
                              style: TextStyle(fontSize: 12),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: AppTheme.primaryCrimson,
                              elevation: 0,
                              side: const BorderSide(color: Color(0xFFD4C8BE)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Footer
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF9F8F6),
              border: Border(top: BorderSide(color: Colors.grey.shade200)),
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(24),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(appTr('Hủy')),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  onPressed: _isSubmitting || !canSetDeadline || !planning
                      ? null
                      : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryCrimson,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 22,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          appTr('Tạo công việc'),
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final isDesktop = MediaQuery.of(context).size.width >= 768;
    if (isDesktop) {
      return Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 680),
          child: content,
        ),
      );
    }

    return content;
  }
}
