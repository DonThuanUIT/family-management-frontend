import 'task_workflow_actions.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/security/rbac_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../finance/data/models/advance_voucher_models.dart';
import '../../../finance/data/models/settlement_models.dart';
import '../../../finance/presentation/providers/advance_voucher_providers.dart';
import '../../../finance/presentation/providers/settlement_providers.dart';
import '../../../finance/presentation/widgets/confirm_disbursement_dialog.dart';
import '../../../finance/presentation/widgets/create_advance_voucher_sheet.dart';
import '../../../finance/presentation/widgets/submit_settlement_dialog.dart';
import '../../../finance/presentation/widgets/task_advance_vouchers_sheet.dart';
import '../../data/models/task_models.dart';
import '../../../event/data/models/event_models.dart';

import '../../../../core/l10n/app_translator.dart';

/// Thẻ hiển thị một hạng mục công việc chuẩn bị cho sự kiện (US-07, US-08, US-46, US-47).
/// Hỗ trợ cả môi trường có ProviderScope (Riverpod toàn phần) lẫn môi trường widget test thuần túy.
class TaskCard extends StatelessWidget {
  final TaskModel task;
  final EventModel? event;
  final bool allowAssignment;
  final bool canManage;
  final bool isClosed;
  final VoidCallback onReassign;
  final VoidCallback? onComplete;
  final bool isCompleting;

  const TaskCard({
    super.key,
    required this.task,
    this.event,
    this.allowAssignment = true,
    required this.canManage,
    required this.isClosed,
    required this.onReassign,
    this.onComplete,
    this.isCompleting = false,
  });

  @override
  Widget build(BuildContext context) {
    bool hasScope = true;
    try {
      ProviderScope.containerOf(context, listen: false);
    } catch (_) {
      hasScope = false;
    }

    if (!hasScope) {
      return _TaskCardView(
        task: task,
        canManage: canManage,
        allowAssignment: allowAssignment,
        isClosed: isClosed,
        onReassign: onReassign,
        onComplete: onComplete,
        isCompleting: isCompleting,
        advanceState: const TaskAdvanceVouchersState(),
        canCreateAdvance: false,
      );
    }

    return Consumer(
      builder: (context, ref, _) {
        final advanceState = ref.watch(
          taskAdvanceVouchersProvider(task.taskId),
        );
        final session = ref.watch(dualRbacSessionProvider);
        final taskEvent = event?.eventId == task.eventId ? event : null;
        final locked = isClosed || (taskEvent?.isClosed ?? true);
        final canCreateAdvance = session.canCreateAdvanceVoucher(
          isClosed: locked,
          eventId: task.eventId,
          personnel: taskEvent?.personnel,
        );
        bool mayDisburse(DualRbacSession actor, AdvanceVoucherModel voucher) =>
            actor.memberId.isNotEmpty &&
            voucher.recipientMemberId.isNotEmpty &&
            actor.memberId != voucher.recipientMemberId &&
            actor.canDisburseAdvanceVoucher(
              isClosed: locked,
              eventId: task.eventId,
              personnel: taskEvent?.personnel,
            );
        final pending = advanceState.latestPendingVoucher;
        final submittableVoucher = advanceState.latestSubmittableVoucher;
        final pendingReviewVoucher = advanceState.latestPendingReviewVoucher;
        final pendingReviewSettlement = pendingReviewVoucher != null
            ? ref
                  .watch(
                    settlementByAdvanceProvider(
                      pendingReviewVoucher.advanceVoucherId,
                    ),
                  )
                  .value
            : null;
        final rejectedVoucher =
            pendingReviewSettlement?.settlementStatus ==
                ExpenseSettlementStatusEnum.needsExplanation
            ? pendingReviewVoucher
            : null;
        final settlementTargetVoucher = submittableVoucher ?? rejectedVoucher;
        final isResubmitSettlement =
            submittableVoucher == null && rejectedVoucher != null;
        final isSelfRecipient =
            settlementTargetVoucher != null &&
            session.memberId.isNotEmpty &&
            session.memberId == settlementTargetVoucher.recipientMemberId;
        final canSubmitSettlement =
            !locked &&
            settlementTargetVoucher != null &&
            (session.isAdmin ||
                session.isClanHead ||
                isSelfRecipient ||
                canCreateAdvance);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _TaskCardView(
              task: task,
              canManage: canManage,
              allowAssignment: allowAssignment,
              isClosed: isClosed,
              onReassign: onReassign,
              onComplete: onComplete,
              isCompleting: isCompleting,
              event: isClosed && taskEvent?.isClosed == false
                  ? null
                  : taskEvent,
              advanceState: advanceState,
              canCreateAdvance: canCreateAdvance,
              onDisburse: pending == null || !mayDisburse(session, pending)
                  ? null
                  : () {
                      final current = ref
                          .read(taskAdvanceVouchersProvider(task.taskId))
                          .latestPendingVoucher;
                      if (current == null ||
                          current.advanceVoucherId !=
                              pending.advanceVoucherId ||
                          !mayDisburse(
                            ref.read(dualRbacSessionProvider),
                            current,
                          )) {
                        return;
                      }
                      ConfirmDisbursementDialog.show(context, voucher: current);
                    },
              canSubmitSettlement: canSubmitSettlement,
              isResubmitSettlement: isResubmitSettlement,
              onSubmitSettlement: settlementTargetVoucher == null
                  ? null
                  : () async {
                      final ok = await SubmitSettlementDialog.show(
                        context,
                        voucher: settlementTargetVoucher,
                        initialSettlement: isResubmitSettlement
                            ? pendingReviewSettlement
                            : null,
                      );
                      if (ok == true) {
                        ref.invalidate(
                          settlementByAdvanceProvider(
                            settlementTargetVoucher.advanceVoucherId,
                          ),
                        );
                        ref
                            .read(
                              taskAdvanceVouchersProvider(task.taskId).notifier,
                            )
                            .loadVouchers();
                      }
                    },
            ),
            TaskWorkflowActions(
              key: ValueKey('workflow-${task.taskId}'),
              task: task,
              isClosed: isClosed,
              showComplete: !canManage,
            ),
          ],
        );
      },
    );
  }
}

class _TaskCardView extends StatelessWidget {
  final TaskModel task;
  final bool canManage;
  final bool isClosed;
  final VoidCallback onReassign;
  final VoidCallback? onComplete;
  final bool isCompleting;
  final TaskAdvanceVouchersState advanceState;
  final bool canCreateAdvance;
  final bool canSubmitSettlement;
  final bool isResubmitSettlement;
  final EventModel? event;
  final bool allowAssignment;
  final VoidCallback? onDisburse;
  final VoidCallback? onSubmitSettlement;

  const _TaskCardView({
    required this.task,
    required this.canManage,
    required this.isClosed,
    required this.onReassign,
    required this.onComplete,
    required this.isCompleting,
    required this.advanceState,
    required this.canCreateAdvance,
    this.canSubmitSettlement = false,
    this.isResubmitSettlement = false,
    this.event,
    required this.allowAssignment,
    this.onDisburse,
    this.onSubmitSettlement,
  });

  @override
  Widget build(BuildContext context) {
    final status = task.status;
    final isCompleted = status == TaskStatusEnum.completed;
    final isOverdue = task.isOverdue;
    final isOverdue12H = task.isOverdue12Hours;
    final hasLeftDangerStrip = isOverdue12H || isOverdue;

    return Container(
      decoration: BoxDecoration(
        color: isOverdue12H ? AppColors.dangerSoft : AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: isOverdue12H
              ? AppColors.danger.withAlpha(140)
              : (isOverdue
                    ? AppColors.danger.withAlpha(100)
                    : AppColors.border),
          width: (isOverdue12H || isOverdue) ? 1.4 : 1.0,
        ),
        boxShadow: AppShadows.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          if (hasLeftDangerStrip)
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: Container(width: 4, color: AppColors.danger),
            ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              hasLeftDangerStrip ? 16 : 14,
              12,
              14,
              12,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Header: Tên việc + Huy hiệu trạng thái
                Column(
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
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.ink,
                              height: 1.35,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (isOverdue || task.isWithin24Hours) ...[
                          Flexible(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: isOverdue
                                    ? AppColors.danger
                                    : AppColors.amberSoft,
                                borderRadius: BorderRadius.circular(
                                  AppRadius.sm,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    isOverdue
                                        ? Icons.warning_amber_rounded
                                        : Icons.timer_outlined,
                                    size: 15,
                                    color: isOverdue
                                        ? Colors.white
                                        : AppColors.ink,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      task.deadlineLabel(DateTime.now()),
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: isOverdue
                                            ? Colors.white
                                            : AppColors.ink,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ] else ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3.5,
                            ),
                            decoration: BoxDecoration(
                              color: status.badgeBackgroundColor,
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  status.icon,
                                  size: 12,
                                  color: status.badgeTextColor,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  status.displayName,
                                  style: TextStyle(
                                    fontFamily: AppTypography.sans,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: status.badgeTextColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (task.details != null &&
                        task.details!.trim().isNotEmpty) ...[
                      const SizedBox(height: 5),
                      Text(
                        task.details!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 12,
                          color: AppColors.inkSecondary,
                          height: 1.35,
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),

                    // Thông số chi tiết (Hạn chót, Tạm ứng, Phụ trách)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        children: [
                          // Hạn chót
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.schedule,
                                    size: 13,
                                    color: AppColors.inkMuted,
                                  ),
                                  SizedBox(width: 5),
                                  Text(
                                    appTr('Hạn chót:'),
                                    style: TextStyle(
                                      fontFamily: AppTypography.sans,
                                      fontSize: 11,
                                      color: AppColors.inkSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: Text(
                                  task.formattedDeadline,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: AppTypography.sans,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: isOverdue
                                        ? AppColors.danger
                                        : AppColors.ink,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),

                          // Tạm ứng dự kiến & Trạng thái phiếu (US-46)
                          InkWell(
                            onTap: () {
                              TaskAdvanceVouchersSheet.show(
                                context,
                                event: event,
                                task: task,
                              );
                            },
                            borderRadius: BorderRadius.circular(6),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      advanceState.totalDisbursedAmount > 0
                                          ? Icons.paid_outlined
                                          : (advanceState.hasPendingDisbursement
                                                ? Icons.hourglass_top_rounded
                                                : Icons.request_quote_outlined),
                                      size: 13,
                                      color:
                                          advanceState.totalDisbursedAmount > 0
                                          ? AppColors.emerald
                                          : (advanceState.hasPendingDisbursement
                                                ? AppColors.amber
                                                : AppColors.inkMuted),
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      advanceState.totalDisbursedAmount > 0
                                          ? appTr('Đã tạm ứng:')
                                          : (advanceState.hasPendingDisbursement
                                                ? appTr('Chờ chi tiền:')
                                                : appTr('Tạm ứng:')),
                                      style: TextStyle(
                                        fontFamily: AppTypography.sans,
                                        fontSize: 11,
                                        color:
                                            advanceState.totalDisbursedAmount >
                                                0
                                            ? AppColors.emerald
                                            : (advanceState
                                                      .hasPendingDisbursement
                                                  ? AppColors.amber
                                                  : AppColors.inkSecondary),
                                        fontWeight:
                                            (advanceState.totalDisbursedAmount >
                                                    0 ||
                                                advanceState
                                                    .hasPendingDisbursement)
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          advanceState.totalDisbursedAmount > 0
                                              ? AppFormatters.formatVnd(
                                                  advanceState
                                                      .totalDisbursedAmount,
                                                )
                                              : (advanceState
                                                        .hasPendingDisbursement
                                                    ? AppFormatters.formatVnd(
                                                        advanceState
                                                            .latestPendingVoucher!
                                                            .advanceAmount,
                                                      )
                                                    : task.formattedAdvanceBudget),
                                          overflow: TextOverflow.ellipsis,
                                          style: AppTypography.mono(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                            color:
                                                advanceState
                                                        .totalDisbursedAmount >
                                                    0
                                                ? AppColors.emerald
                                                : (advanceState
                                                          .hasPendingDisbursement
                                                      ? AppColors.amber
                                                      : AppColors.primary),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      const Icon(
                                        Icons.chevron_right_rounded,
                                        size: 14,
                                        color: AppColors.inkMuted,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(vertical: 4),
                            child: Divider(
                              height: 1,
                              thickness: 0.5,
                              color: AppColors.border,
                            ),
                          ),

                          // Người nhận việc
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.person_pin_outlined,
                                    size: 13,
                                    color: AppColors.inkMuted,
                                  ),
                                  SizedBox(width: 5),
                                  Text(
                                    appTr('Phụ trách:'),
                                    style: TextStyle(
                                      fontFamily: AppTypography.sans,
                                      fontSize: 11,
                                      color: AppColors.inkSecondary,
                                    ),
                                  ),
                                ],
                              ),
                              Flexible(
                                child: task.hasAssignee
                                    ? Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          CircleAvatar(
                                            radius: 8,
                                            backgroundColor: AppColors.primary
                                                .withAlpha(25),
                                            child: Text(
                                              task
                                                      .assigneeDisplayName
                                                      .isNotEmpty
                                                  ? task
                                                        .assigneeDisplayName
                                                        .characters
                                                        .first
                                                  : '?',
                                              style: const TextStyle(
                                                fontSize: 8.5,
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.primary,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 4),
                                          Flexible(
                                            child: Text(
                                              task.assigneeDisplayName,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontFamily: AppTypography.sans,
                                                fontSize: 11,
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.ink,
                                              ),
                                            ),
                                          ),
                                        ],
                                      )
                                    : Text(
                                        appTr('Chưa chỉ định'),
                                        style: TextStyle(
                                          fontFamily: AppTypography.sans,
                                          fontSize: 11,
                                          fontStyle: FontStyle.italic,
                                          color: AppColors.inkMuted,
                                        ),
                                      ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // [US-47] Stitch W4 Alert Notice Box: Báo động vượt cấp lên Trưởng chi
                    if (task.isOverdue12Hours) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.dangerSoft,
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          border: Border.all(
                            color: AppColors.danger.withAlpha(110),
                            width: 0.8,
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.report_problem_rounded,
                              color: AppColors.danger,
                              size: 14,
                            ),
                            SizedBox(width: 5),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    appTr('QUÁ HẠN TỪ 12 GIỜ'),
                                    style: TextStyle(
                                      fontFamily: AppTypography.sans,
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.danger,
                                    ),
                                  ),
                                  SizedBox(height: 1),
                                  Text(
                                    appTr(
                                      'Vui lòng liên hệ người phụ trách để cập nhật tiến độ.',
                                    ),
                                    style: TextStyle(
                                      fontFamily: AppTypography.sans,
                                      fontSize: 9.5,
                                      color: AppColors.inkSecondary,
                                      height: 1.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),

                const SizedBox(height: 6),

                // Footer Action Bar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      appTr('Mã: ${task.taskId}'),
                      style: AppTypography.mono(
                        fontSize: 10.5,
                        color: AppColors.inkMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),

                    // Action buttons
                    if (isCompleted)
                      Flexible(
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          alignment: WrapAlignment.end,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            if (canSubmitSettlement &&
                                onSubmitSettlement != null)
                              ElevatedButton.icon(
                                key: const Key('task_submit_settlement_button'),
                                onPressed: onSubmitSettlement,
                                icon: const Icon(
                                  Icons.receipt_long_rounded,
                                  size: 13,
                                ),
                                label: Text(
                                  isResubmitSettlement
                                      ? appTr('Gửi lại chứng từ')
                                      : appTr('Nộp quyết toán'),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 5,
                                  ),
                                  minimumSize: const Size(0, 32),
                                  elevation: 0.5,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.sm,
                                    ),
                                  ),
                                ),
                              ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.check_circle,
                                  color: AppColors.emerald,
                                  size: 15,
                                ),
                                SizedBox(width: 4),
                                Text(
                                  appTr('Đã hoàn thành'),
                                  style: TextStyle(
                                    fontFamily: AppTypography.sans,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.emerald,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      )
                    else
                      Flexible(
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          alignment: WrapAlignment.end,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            // Nút Nộp quyết toán (US-54) dành cho người nhận tạm ứng / BTC khi đã giải ngân hoặc cần gửi lại
                            if (canSubmitSettlement &&
                                onSubmitSettlement != null)
                              ElevatedButton.icon(
                                key: const Key('task_submit_settlement_button'),
                                onPressed: onSubmitSettlement,
                                icon: const Icon(
                                  Icons.receipt_long_rounded,
                                  size: 13,
                                ),
                                label: Text(
                                  isResubmitSettlement
                                      ? appTr('Gửi lại chứng từ')
                                      : appTr('Nộp quyết toán'),
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 5,
                                  ),
                                  minimumSize: const Size(0, 32),
                                  elevation: 0.5,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.sm,
                                    ),
                                  ),
                                ),
                              ),
                            // Nút Giải ngân (dành riêng cho Thủ quỹ khi có phiếu tạm ứng chờ giải ngân)
                            if (onDisburse != null)
                              ElevatedButton.icon(
                                key: const Key('task_disburse_button'),
                                onPressed: onDisburse,
                                icon: const Icon(
                                  Icons.payments_outlined,
                                  size: 13,
                                ),
                                label: Text(
                                  appTr('Giải ngân'),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.emerald,
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 5,
                                  ),
                                  minimumSize: const Size(0, 32),
                                  elevation: 0.5,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.sm,
                                    ),
                                  ),
                                ),
                              )
                            // Nút Lập phiếu tạm ứng (khi chưa có phiếu và có quyền)
                            else if (canCreateAdvance &&
                                !isClosed &&
                                advanceState.vouchers.isEmpty)
                              OutlinedButton.icon(
                                key: const Key('task_create_advance_button'),
                                onPressed: () {
                                  CreateAdvanceVoucherSheet.show(
                                    context,
                                    task: task,
                                  );
                                },
                                icon: const Icon(
                                  Icons.receipt_long_rounded,
                                  size: 13,
                                ),
                                label: Text(
                                  appTr('Tạm ứng'),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.amber,
                                  side: const BorderSide(
                                    color: AppColors.amber,
                                    width: 1,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 5,
                                  ),
                                  minimumSize: const Size(0, 32),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.sm,
                                    ),
                                  ),
                                ),
                              ),

                            if (canManage && allowAssignment)
                              OutlinedButton.icon(
                                onPressed: isClosed || isCompleting
                                    ? null
                                    : onReassign,
                                icon: Icon(
                                  task.hasAssignee
                                      ? Icons.sync_alt
                                      : Icons.person_add_alt,
                                  size: 13,
                                ),
                                label: Text(
                                  task.hasAssignee
                                      ? appTr('Phân công lại')
                                      : appTr('Gán người nhận'),
                                  style: const TextStyle(fontSize: 11),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.primary,
                                  side: BorderSide(
                                    color: isClosed
                                        ? AppColors.border
                                        : AppColors.primary.withAlpha(120),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 5,
                                  ),
                                  minimumSize: const Size(0, 32),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.sm,
                                    ),
                                  ),
                                ),
                              ),
                            if (canManage &&
                                !isClosed &&
                                onComplete != null &&
                                (status == TaskStatusEnum.inProgress ||
                                    status == TaskStatusEnum.overdue))
                              OutlinedButton.icon(
                                onPressed: isCompleting ? null : onComplete,
                                icon: const Icon(Icons.check, size: 13),
                                label: Text(
                                  appTr('Đánh dấu hoàn thành'),
                                  style: TextStyle(fontSize: 11),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.emerald,
                                  side: BorderSide(
                                    color: AppColors.emerald.withAlpha(120),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 5,
                                  ),
                                  minimumSize: const Size(0, 32),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      AppRadius.sm,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
