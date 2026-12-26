import '../../../../core/error/failures.dart';
import 'task_planning.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/error_message_box.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../event/data/models/event_models.dart';
import '../../data/models/task_models.dart';
import '../providers/task_providers.dart';
import 'assignee_picker_dialog.dart';
import '../../../../core/theme/app_typography.dart';

import '../../../../core/l10n/app_translator.dart';

/// Hộp thoại phân công hoặc điều chuyển người nhận việc (US-07: `POST /assign`).
class AssignTaskDialog extends ConsumerStatefulWidget {
  final EventModel event;
  final TaskModel task;

  const AssignTaskDialog({super.key, required this.event, required this.task});

  static Future<bool?> show(
    BuildContext context, {
    required EventModel event,
    required TaskModel task,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AssignTaskDialog(event: event, task: task),
    );
  }

  @override
  ConsumerState<AssignTaskDialog> createState() => _AssignTaskDialogState();
}

class _AssignTaskDialogState extends ConsumerState<AssignTaskDialog> {
  AssigneeSelection? _selection;
  bool _isSubmitting = false;
  String? _errorMessage;

  bool get _canSubmit =>
      !_isSubmitting &&
      _selection?.isAssigned == true &&
      (_selection?.memberId != widget.task.assignedMemberId ||
          _selection?.branchId != widget.task.assignedBranchId);

  @override
  void initState() {
    super.initState();
    _selection = AssigneeSelection(
      memberId: widget.task.assignedMemberId,
      memberName: widget.task.assignedMemberName,
      branchId: widget.task.assignedBranchId,
      branchName: widget.task.assignedBranchName,
    );
  }

  Future<void> _chooseAssignee() async {
    final result = await AssigneePickerDialog.show(
      context,
      event: widget.event,
      initialSelection: _selection,
      allowUnassigned: false,
    );
    if (mounted && result != null) {
      setState(() {
        _selection = result;
        _errorMessage = null;
      });
    }
  }

  Future<void> _submitAssignment() async {
    if (!_canSubmit || !canPlanTasks(widget.event, DateTime.now())) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      await verifyPlanningWindow(ref, widget.event);
      if (!mounted) return;
      final request = AssignTaskRequestDto(
        assignedBranchId: _selection?.branchId,
        assignedMemberId: _selection?.memberId,
      );

      await ref
          .read(taskListProvider(widget.event.eventId).notifier)
          .assignTask(widget.task.taskId, request);

      if (mounted) {
        setState(() => _isSubmitting = false);
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white, size: 18),
                SizedBox(width: 8),
                Text(appTr('Đã phân công công việc.')),
              ],
            ),
            backgroundColor: Color(0xFF047857),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _errorMessage = formatErrorMessage(e is Failure ? e.message : e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final planning = canPlanTasks(
      widget.event,
      ref.watch(taskClockProvider(widget.event.eventDatetime)),
    );
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        padding: const EdgeInsets.all(20),
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!planning)
              const Padding(
                padding: EdgeInsets.all(12),
                child: Text(planningClosedMessage),
              ),
            // Header
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryCrimson.withAlpha(20),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.sync_alt,
                    color: AppTheme.primaryCrimson,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        appTr('Phân công công việc'),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1F1610),
                        ),
                      ),
                      Text(
                        appTr(
                          'Công việc sẽ chuyển sang Đang thực hiện và người được giao sẽ nhận thông báo.',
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
                  onPressed: _isSubmitting
                      ? null
                      : () => Navigator.pop(context),
                  icon: const Icon(Icons.close, size: 20),
                ),
              ],
            ),
            const Divider(height: 20),

            // Task Name Banner
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF9F8F6),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFEFEBE6)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.task.taskName,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1F1610),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    appTr(
                      'Mã việc: ${widget.task.taskId} • Hạn chót: ${widget.task.formattedDeadline}',
                    ),
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFF8A7A70),
                      fontFamily: AppTypography.monoFamily,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Target Assignee Preview Box
            Text(
              appTr('Người hoặc nhánh nhận việc *'),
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
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFD4C8BE)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _selection != null && _selection!.isAssigned
                        ? Row(
                            children: [
                              CircleAvatar(
                                radius: 10,
                                backgroundColor: AppTheme.primaryCrimson,
                                child: Text(
                                  _selection!.displayName.isNotEmpty
                                      ? _selection!.displayName.characters.first
                                      : '?',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  _selection!.displayName,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          )
                        : Text(
                            appTr('Chưa chọn người hoặc nhánh'),
                            style: TextStyle(
                              fontSize: 12,
                              fontStyle: FontStyle.italic,
                              color: Colors.grey,
                            ),
                          ),
                  ),
                  ElevatedButton(
                    onPressed: _isSubmitting ? null : _chooseAssignee,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF9F8F6),
                      foregroundColor: AppTheme.primaryCrimson,
                      elevation: 0,
                      side: const BorderSide(color: Color(0xFFD4C8BE)),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      appTr('Chọn lại'),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 8),
              Semantics(
                liveRegion: true,
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(color: AppTheme.primaryCrimson),
                ),
              ),
            ],
            const SizedBox(height: 20),

            // Actions
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: _isSubmitting
                      ? null
                      : () => Navigator.pop(context),
                  child: Text(appTr('Hủy')),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: planning && _canSubmit ? _submitAssignment : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryCrimson,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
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
                          appTr('Lưu phân công'),
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
