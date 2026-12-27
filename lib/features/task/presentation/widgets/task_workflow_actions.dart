import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/models/task_models.dart';
import '../providers/task_providers.dart';

import '../../../../core/l10n/app_translator.dart';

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
              : appTr('Không thể lưu công việc. Vui lòng thử lại.'),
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
      reject ? appTr('Đã từ chối công việc') : appTr('Đã lưu tiến độ.'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final task = widget.task;
    final active =
        !widget.isClosed &&
        task.status != TaskStatusEnum.completed &&
        task.status != TaskStatusEnum.unassigned;
    final progress = task.progressPercent.clamp(0, 100) / 100;
    final isDone =
        task.status == TaskStatusEnum.completed || task.progressPercent >= 100;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                appTr('Tiến độ: ${task.progressPercent}%'),
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const Spacer(),
              if (task.assignmentResponse == 'Pending')
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.amberSoft,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: AppColors.amber.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    appTr('Chờ nhận việc'),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.amber,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: AppColors.surfaceSubtle,
              valueColor: AlwaysStoppedAnimation<Color>(
                isDone ? AppColors.emerald : AppColors.primary,
              ),
            ),
          ),
          if (task.acceptedAt != null ||
              task.rejectionReason != null ||
              (task.progressNote != null && task.progressNote!.isNotEmpty) ||
              task.completedAt != null) ...[
            const SizedBox(height: 10),
            if (task.acceptedAt != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  appTr(
                    'Đã nhận: ${AppFormatters.formatDateTime(task.acceptedAt!)}',
                  ),
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ),
            if (task.rejectionReason != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  appTr('Lý do từ chối: ${task.rejectionReason}'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.danger,
                  ),
                ),
              ),
            if (task.progressNote != null && task.progressNote!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  appTr('Ghi chú: ${task.progressNote}'),
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: AppColors.inkSecondary,
                  ),
                ),
              ),
            if (task.completedAt != null)
              Text(
                appTr(
                  'Hoàn thành lúc: ${AppFormatters.formatDateTime(task.completedAt!)}',
                ),
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.emerald,
                ),
              ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.dangerSoft,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AppColors.danger.withValues(alpha: 0.3),
                ),
              ),
              child: Text(
                _error!,
                style: const TextStyle(fontSize: 12.5, color: AppColors.danger),
              ),
            ),
          ],
          if (active && (task.canRespond || task.canUpdateProgress)) ...[
            const SizedBox(height: 12),
            const Divider(height: 1, color: AppColors.border),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.start,
              children: [
                if (task.canRespond && task.assignmentResponse != 'Accepted')
                  TextButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _run(
                            () => ref
                                .read(taskListProvider(task.eventId).notifier)
                                .respond(task.taskId),
                            appTr('Đã nhận việc'),
                          ),
                    icon: const Icon(Icons.check_circle_outline, size: 16),
                    label: Text(appTr('Nhận việc')),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.emerald,
                      backgroundColor: AppColors.emeraldSoft,
                      side: BorderSide(
                        color: AppColors.emerald.withValues(alpha: 0.45),
                      ),
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                if (task.canRespond)
                  TextButton.icon(
                    onPressed: _busy ? null : () => _edit(reject: true),
                    icon: const Icon(Icons.cancel_outlined, size: 16),
                    label: Text(appTr('Từ chối')),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.danger,
                      backgroundColor: AppColors.dangerSoft,
                      side: BorderSide(
                        color: AppColors.danger.withValues(alpha: 0.4),
                      ),
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                if (task.canUpdateProgress)
                  OutlinedButton.icon(
                    onPressed: _busy ? null : () => _edit(reject: false),
                    icon: const Icon(Icons.trending_up_rounded, size: 16),
                    label: Text(appTr('Cập nhật tiến độ')),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.ink,
                      backgroundColor: AppColors.surface,
                      side: const BorderSide(color: AppColors.borderStrong),
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                if (task.canUpdateProgress && widget.showComplete)
                  FilledButton.icon(
                    onPressed: _busy
                        ? null
                        : () => _run(
                            () => ref
                                .read(taskListProvider(task.eventId).notifier)
                                .completeTask(task.taskId),
                            appTr('Đã hoàn thành công việc'),
                          ),
                    icon: const Icon(Icons.task_alt_rounded, size: 16),
                    label: Text(appTr('Đánh dấu hoàn thành')),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
              ],
            ),
          ],
          if (_busy) ...[
            const SizedBox(height: 10),
            const LinearProgressIndicator(),
          ],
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
    backgroundColor: AppColors.surface,
    surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: const BorderSide(color: AppColors.border),
    ),
    titlePadding: const EdgeInsets.fromLTRB(22, 20, 22, 8),
    contentPadding: const EdgeInsets.fromLTRB(22, 10, 22, 8),
    actionsPadding: const EdgeInsets.fromLTRB(16, 8, 20, 16),
    title: Row(
      children: [
        Icon(
          widget.reject ? Icons.cancel_outlined : Icons.trending_up_rounded,
          color: widget.reject ? AppColors.danger : AppColors.primary,
          size: 22,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            widget.reject
                ? appTr('Từ chối nhận việc')
                : appTr('Cập nhật tiến độ'),
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ),
      ],
    ),
    content: ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 320, maxWidth: 440),
      child: SingleChildScrollView(
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!widget.reject) ...[
                TextFormField(
                  controller: _percent,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: appTr('Tiến độ (%)'),
                    hintText: appTr('Nhập từ 0 đến 100'),
                    prefixIcon: Icon(Icons.percent_rounded, size: 18),
                  ),
                  validator: (v) {
                    final n = int.tryParse(v ?? '');
                    return n == null || n < 0 || n > 100
                        ? appTr('Nhập từ 0 đến 100, không dùng số thập phân.')
                        : null;
                  },
                ),
                const SizedBox(height: 16),
              ],
              TextFormField(
                controller: _text,
                maxLines: 3,
                maxLength: widget.reject ? 1000 : 2000,
                decoration: InputDecoration(
                  labelText: widget.reject
                      ? appTr('Lý do từ chối *')
                      : appTr('Ghi chú công việc'),
                  hintText: widget.reject
                      ? appTr('Vì sao bạn không thể nhận việc này?')
                      : appTr(
                          'Mô tả các hạng mục đã hoàn thành hoặc vướng mắc...',
                        ),
                  alignLabelWithHint: true,
                ),
                validator: (v) => widget.reject && (v?.trim().isEmpty ?? true)
                    ? appTr(
                        'Hãy cho Ban tổ chức biết lý do bạn không thể nhận việc.',
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(appTr('Hủy')),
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
        style: FilledButton.styleFrom(
          backgroundColor: widget.reject ? AppColors.danger : AppColors.primary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: Text(
          widget.reject ? appTr('Từ chối nhận việc') : appTr('Lưu tiến độ'),
        ),
      ),
    ],
  );
}
