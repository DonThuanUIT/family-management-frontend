import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../data/models/task_models.dart';

import '../../../../core/l10n/app_translator.dart';

/// Thẻ cảnh báo khẩn cấp màu đỏ gửi riêng cho Trưởng chi / Trưởng nhánh (US-47).
/// Hiển thị danh sách các công việc trễ hạn từ 12 giờ trở lên thuộc chi mình phụ trách,
/// kèm huy hiệu `⚠️ Trễ [X]h` và nút bấm nhanh "Đôn đốc ngay" chuẩn Stitch W4.
class BranchOverdueEscalationCard extends StatelessWidget {
  final List<TaskModel> overdueTasks;
  final String branchName;
  final void Function(TaskModel task)? onTaskTap;
  final void Function(TaskModel task)? onNudge;

  const BranchOverdueEscalationCard({
    super.key,
    required this.overdueTasks,
    required this.branchName,
    this.onTaskTap,
    this.onNudge,
  });

  void _showNudgeDialog(BuildContext context, TaskModel task) {
    final assigneeName = task.assignedMemberName ?? task.assigneeDisplayName;
    final overdueHours = task.overdueHours;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        contentPadding: const EdgeInsets.symmetric(horizontal: 20),
        actionsPadding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.dangerSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.campaign_outlined,
                color: AppColors.danger,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    appTr('Nhắc tiến độ'),
                    style: TextStyle(
                      fontFamily: AppTypography.serif,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.ink,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    onNudge == null
                        ? appTr(
                            'Chưa hỗ trợ gửi nhắc nhở thủ công. Vui lòng liên hệ trực tiếp.',
                          )
                        : appTr('Gửi nhắc nhở khẩn tới người phụ trách'),
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 11,
                      color: AppColors.danger,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.dangerSoft,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.danger.withAlpha(110)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          task.taskName,
                          style: const TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.danger,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          appTr('Trễ ${overdueHours}h'),
                          style: const TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    appTr('Phụ trách: $assigneeName'),
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.danger,
                    ),
                  ),
                  Text(
                    appTr('Hạn chót: ${task.formattedDeadline}'),
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 11,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              appTr('Nội dung tin nhắn nhắc nhở:'),
              style: TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 11.5,
                fontWeight: FontWeight.bold,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                appTr(
                  'Kính gửi $assigneeName, hạng mục "${task.taskName}" đã quá hạn $overdueHours giờ. Đề nghị đồng chí khẩn trương hoàn tất và báo cáo tiến độ tới Trưởng chi.',
                ),
                style: const TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 11.5,
                  color: AppColors.inkSecondary,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              appTr('Đóng'),
              style: TextStyle(color: AppColors.inkSecondary),
            ),
          ),
          ElevatedButton.icon(
            onPressed: onNudge == null
                ? null
                : () {
                    Navigator.of(ctx).pop();
                    onNudge!(task);
                  },
            icon: const Icon(Icons.send_rounded, size: 15),
            label: Text(appTr('Gửi Nhắc Nhở')),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (overdueTasks.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.danger.withAlpha(120), width: 1.2),
        boxShadow: AppShadows.cardShadow,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Stack(
          children: [
            // Dải viền đỏ đậm bên trái (Stitch W4)
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: Container(width: 4, color: AppColors.danger),
            ),

            // Nội dung chính
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Header Card
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.crisis_alert_rounded,
                          color: AppColors.danger,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2.5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.danger,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.warning_rounded,
                                        size: 11,
                                        color: Colors.white,
                                      ),
                                      SizedBox(width: 3),
                                      Text(
                                        appTr('BÁO ĐỘNG VƯỢT CẤP (12H)'),
                                        style: TextStyle(
                                          fontFamily: AppTypography.sans,
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                          letterSpacing: 0.3,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.surface,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: AppColors.danger.withAlpha(80),
                                    ),
                                  ),
                                  child: Text(
                                    appTr('${overdueTasks.length} việc trễ'),
                                    style: const TextStyle(
                                      fontFamily: AppTypography.sans,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.danger,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            Text(
                              appTr('Cảnh Báo Quá Hạn Thuộc $branchName'),
                              style: const TextStyle(
                                fontFamily: AppTypography.serif,
                                fontSize: 14.5,
                                fontWeight: FontWeight.bold,
                                color: AppColors.ink,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  // 2. Banner giải thích cơ chế leo thang
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface.withAlpha(210),
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      border: Border.all(color: AppColors.danger.withAlpha(70)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline,
                          size: 14,
                          color: AppColors.danger,
                        ),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            appTr(
                              'Các việc sau đã quá hạn từ 12 giờ. Vui lòng liên hệ trực tiếp với người phụ trách.',
                            ),
                            style: TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 11,
                              color: AppColors.inkSecondary,
                              height: 1.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // 3. Danh sách các công việc trễ hạn
                  Column(
                    children: overdueTasks.map((task) {
                      final overdueHours = task.overdueHours;
                      final assigneeName =
                          task.assignedMemberName ?? task.assigneeDisplayName;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppColors.danger.withAlpha(70),
                            width: 0.8,
                          ),
                          boxShadow: AppShadows.cardShadow,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Tên việc + badge trễ
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: InkWell(
                                    onTap: () => onTaskTap?.call(task),
                                    child: Text(
                                      task.taskName,
                                      style: const TextStyle(
                                        fontFamily: AppTypography.sans,
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.ink,
                                        height: 1.25,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.danger,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.warning_amber_rounded,
                                        size: 11,
                                        color: Colors.white,
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        appTr('Trễ ${overdueHours}h'),
                                        style: const TextStyle(
                                          fontFamily: AppTypography.sans,
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),

                            // Meta row: Phụ trách & Hạn chót
                            Row(
                              children: [
                                const Icon(
                                  Icons.assignment_ind_outlined,
                                  size: 13,
                                  color: AppColors.danger,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    appTr('Phụ trách: $assigneeName'),
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: AppTypography.sans,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                const Icon(
                                  Icons.schedule,
                                  size: 13,
                                  color: AppColors.inkMuted,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    task.formattedDeadline,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontFamily: AppTypography.sans,
                                      fontSize: 11,
                                      color: AppColors.inkSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),

                            // Button Đôn đốc ngay
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                if (task.advanceBudget > 0)
                                  Text(
                                    appTr(
                                      'Tạm ứng: ${task.formattedAdvanceBudget}',
                                    ),
                                    style: AppTypography.mono(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.primary,
                                    ),
                                  )
                                else
                                  const SizedBox.shrink(),
                                ElevatedButton.icon(
                                  onPressed: onNudge == null
                                      ? null
                                      : () => _showNudgeDialog(context, task),
                                  icon: const Icon(
                                    Icons.campaign_outlined,
                                    size: 14,
                                  ),
                                  label: Text(
                                    onNudge == null
                                        ? appTr('Chưa hỗ trợ gửi')
                                        : appTr('Nhắc ngay'),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.danger,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    minimumSize: const Size(0, 30),
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    textStyle: const TextStyle(
                                      fontFamily: AppTypography.sans,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }).toList(),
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
