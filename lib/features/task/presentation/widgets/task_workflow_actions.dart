import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/models/task_models.dart';
import '../providers/task_providers.dart';

class TaskWorkflowActions extends ConsumerStatefulWidget {
  final TaskModel task;
  final bool isClosed;
  final bool showComplete;
  const TaskWorkflowActions({
    super.key,
    required this.task,
    required this.isClosed,
    this.showComplete = true,
  });
  @override
  ConsumerState<TaskWorkflowActions> createState() => _WorkflowState();
}

class _WorkflowState extends ConsumerState<TaskWorkflowActions> {
  bool _busy = false;
  String? _error;
  Future<void> _run(Future<void> Function() action, String message) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      if (messenger.mounted) {
        messenger.showSnackBar(SnackBar(content: Text(message)));
      }
    } catch (e) {
      if (mounted) {
        setState(
          () => _error = e is Failure
              ? e.message
              : 'Không thể lưu công việc. Vui lòng thử lại.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _edit({required bool reject}) async {
    final result = await showDialog<({int percent, String text})>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _WorkInputDialog(reject: reject, task: widget.task),
    );
    if (result == null || !mounted) return;
    final notifier = ref.read(taskListProvider(widget.task.eventId).notifier);
    await _run(
      () => reject
          ? notifier.respond(widget.task.taskId, reason: result.text)
          : notifier.updateProgress(
              widget.task.taskId,
              result.percent,
              result.text,
            ),
      reject ? 'Đã từ chối công việc' : 'Đã cập nhật tiến độ',
    );
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final active =
        !widget.isClosed &&
        task.status != TaskStatusEnum.completed &&
        task.status != TaskStatusEnum.unassigned;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tiến độ: ${task.progressPercent}%'),
          LinearProgressIndicator(
            value: task.progressPercent.clamp(0, 100) / 100,
          ),
          if (task.assignmentResponse == 'Pending') const Text('Chờ nhận việc'),
          if (task.acceptedAt != null)
            Text('Đã nhận: ${AppFormatters.formatDateTime(task.acceptedAt!)}'),
          if (task.rejectionReason != null)
            Text('Lý do từ chối: ${task.rejectionReason}'),
          if (task.progressNote != null && task.progressNote!.isNotEmpty)
            Text('Ghi chú: ${task.progressNote}'),
          if (task.completedAt != null)
            Text(
              'Hoàn thành lúc: ${AppFormatters.formatDateTime(task.completedAt!)}',
            ),
          if (_error != null)
            Text(_error!, style: const TextStyle(color: AppColors.danger)),
          if (active && (task.canRespond || task.canUpdateProgress))
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (task.canRespond && task.assignmentResponse != 'Accepted')
                  TextButton(
                    onPressed: _busy
                        ? null
                        : () => _run(
                            () => ref
                                .read(taskListProvider(task.eventId).notifier)
                                .respond(task.taskId),
                            'Đã nhận công việc',
                          ),
                    child: const Text('Nhận việc'),
                  ),
                if (task.canRespond)
                  TextButton(
                    onPressed: _busy ? null : () => _edit(reject: true),
                    child: const Text('Từ chối'),
                  ),
                if (task.canUpdateProgress)
                  OutlinedButton(
                    onPressed: _busy ? null : () => _edit(reject: false),
                    child: const Text('Cập nhật tiến độ'),
                  ),
                if (task.canUpdateProgress && widget.showComplete)
                  FilledButton(
                    onPressed: _busy
                        ? null
                        : () => _run(
                            () => ref
                                .read(taskListProvider(task.eventId).notifier)
                                .completeTask(task.taskId),
                            'Đã hoàn thành công việc',
                          ),
                    child: const Text('Hoàn thành công việc'),
                  ),
              ],
            ),
          if (_busy) const LinearProgressIndicator(),
        ],
      ),
    );
  }
}

class _WorkInputDialog extends StatefulWidget {
  final bool reject;
  final TaskModel task;
  const _WorkInputDialog({required this.reject, required this.task});
  @override
  State<_WorkInputDialog> createState() => _InputState();
}

class _InputState extends State<_WorkInputDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _text = TextEditingController(
    text: widget.reject ? '' : widget.task.progressNote ?? '',
  );
  late final TextEditingController _percent = TextEditingController(
    text: widget.task.progressPercent.toString(),
  );
  @override
  void dispose() {
    _text.dispose();
    _percent.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.reject ? 'Từ chối công việc' : 'Cập nhật tiến độ'),
    content: SingleChildScrollView(
      child: Form(
        key: _form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!widget.reject)
              TextFormField(
                controller: _percent,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Tiến độ (%)'),
                validator: (v) {
                  final n = int.tryParse(v ?? '');
                  return n == null || n < 0 || n > 100
                      ? 'Nhập số nguyên từ 0 đến 100'
                      : null;
                },
              ),
            TextFormField(
              controller: _text,
              maxLines: 3,
              maxLength: widget.reject ? 1000 : 2000,
              decoration: InputDecoration(
                labelText: widget.reject
                    ? 'Lý do từ chối *'
                    : 'Ghi chú tiến độ',
              ),
              validator: (v) => widget.reject && (v?.trim().isEmpty ?? true)
                  ? 'Vui lòng nhập lý do từ chối'
                  : null,
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Hủy'),
      ),
      FilledButton(
        onPressed: () {
          if (_form.currentState!.validate()) {
            Navigator.pop(context, (
              percent: int.tryParse(_percent.text) ?? 0,
              text: _text.text.trim(),
            ));
          }
        },
        child: Text(widget.reject ? 'Từ chối công việc' : 'Lưu tiến độ'),
      ),
    ],
  );
}
