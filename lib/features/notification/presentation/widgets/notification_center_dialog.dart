import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../../core/security/rbac_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/heritage_card.dart';
import '../../../event/presentation/widgets/create_event_sheet.dart';
import '../../../task/presentation/providers/task_providers.dart';
import '../../data/models/notification_models.dart';
import '../providers/notification_providers.dart';

import '../../../../core/l10n/app_translator.dart';

/// Modal / Trang nhúng Trung Tâm Thông Báo Cảnh Báo Tiến Độ (US-08 & US-39)
class NotificationCenterDialog extends ConsumerStatefulWidget {
  final bool embedded;

  const NotificationCenterDialog({super.key, this.embedded = false});

  static Future<void> show(BuildContext context) {
    return showDialog(
      context: context,
      builder: (_) => const NotificationCenterDialog(),
    );
  }

  @override
  ConsumerState<NotificationCenterDialog> createState() =>
      _NotificationCenterDialogState();
}

class _NotificationCenterDialogState
    extends ConsumerState<NotificationCenterDialog> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(notificationListProvider.notifier).loadInitial();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationListProvider);
    final notifier = ref.read(notificationListProvider.notifier);

    final content = Column(
      children: [
        // 1. Header
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 16, 12),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: const Icon(
                  Icons.notifications_active_rounded,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appTr('Trung Tâm Thông Báo Gia Tộc'),
                      style: TextStyle(
                        fontFamily: AppTypography.serif,
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppColors.ink,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      appTr(
                        'Cảnh báo tiến độ công việc 24h & thông tri sự kiện',
                      ),
                      style: TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 11.5,
                        color: AppColors.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              TextButton.icon(
                onPressed: state.notifications.any((n) => !n.isRead)
                    ? () => notifier.markAllAsRead()
                    : null,
                icon: const Icon(Icons.done_all_rounded, size: 16),
                label: Text(
                  appTr('Đọc tất cả'),
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                ),
              ),
              if (!widget.embedded)
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: () => Navigator.of(context).pop(),
                  color: AppColors.inkSecondary,
                ),
            ],
          ),
        ),
        const Divider(height: 1, color: AppColors.border),

        // 2. Category Tabs & Unread Toggle
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          color: AppColors.surfaceSubtle,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final summary = state.unreadSummary;
                  final allCount = state.unreadOnly
                      ? summary.total
                      : summary.totalAll;
                  final taskCount = state.unreadOnly
                      ? summary.taskCount
                      : summary.totalTaskCount;
                  final eventCount = state.unreadOnly
                      ? summary.eventCount
                      : summary.totalEventCount;
                  final financeCount = state.unreadOnly
                      ? summary.financeCount
                      : summary.totalFinanceCount;

                  final chips = [
                    _buildCategoryChip(
                      label: appTr('Tất cả'),
                      count: allCount,
                      isSelected: state.selectedCategory == null,
                      onTap: () => notifier.setCategory(null),
                    ),
                    _buildCategoryChip(
                      label: appTr('Công việc (Task)'),
                      count: taskCount,
                      isSelected:
                          state.selectedCategory ==
                          NotificationCategoryEnum.task,
                      highlightColor: AppColors.primary,
                      onTap: () =>
                          notifier.setCategory(NotificationCategoryEnum.task),
                    ),
                    _buildCategoryChip(
                      label: appTr('Sự kiện'),
                      count: eventCount,
                      isSelected:
                          state.selectedCategory ==
                          NotificationCategoryEnum.event,
                      highlightColor: AppColors.primary,
                      onTap: () =>
                          notifier.setCategory(NotificationCategoryEnum.event),
                    ),
                    _buildCategoryChip(
                      label: appTr('Tài chính'),
                      count: financeCount,
                      isSelected:
                          state.selectedCategory ==
                          NotificationCategoryEnum.finance,
                      highlightColor: AppColors.primary,
                      onTap: () => notifier.setCategory(
                        NotificationCategoryEnum.finance,
                      ),
                    ),
                  ];

                  if (constraints.maxWidth >= 600) {
                    return Row(
                      children: [
                        for (int i = 0; i < chips.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          Expanded(child: chips[i]),
                        ],
                      ],
                    );
                  }
                  return SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (int i = 0; i < chips.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          chips[i],
                        ],
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.bolt, size: 13, color: AppColors.amber),
                        SizedBox(width: 4),
                        Text(
                          appTr('Tự động nhắc nhở trước hạn chót 24h'),
                          style: TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.amber,
                          ),
                        ),
                      ],
                    ),
                    TextButton.icon(
                      onPressed: () {
                        final rootContext = Navigator.of(
                          context,
                          rootNavigator: true,
                        ).context;
                        if (!widget.embedded) {
                          Navigator.of(context).pop();
                        }
                        GoRouter.maybeOf(rootContext)
                            ?.go('/death-anniversaries');
                      },
                      icon: const Icon(Icons.event_note_outlined, size: 14),
                      label: Text(
                        appTr('Lịch giỗ Âm lịch'),
                        style: TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          appTr('Chỉ chưa đọc:'),
                          style: TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 11.5,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Switch(
                          value: state.unreadOnly,
                          onChanged: (val) => notifier.setUnreadOnly(val),
                          activeThumbColor: AppColors.primary,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1, color: AppColors.border),

        // 3. Notification List
        Expanded(
          child: state.isLoading && state.notifications.isEmpty
              ? const Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                )
              : state.errorMessage != null && state.notifications.isEmpty
              ? Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 36,
                    horizontal: 24,
                  ),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 44,
                        color: AppColors.danger,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        state.errorMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 13,
                          color: AppColors.danger,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: () => notifier.loadInitial(),
                        icon: const Icon(Icons.refresh, size: 16),
                        label: Text(appTr('Thử lại')),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                )
              : state.notifications.isEmpty
              ? Container(
                  padding: const EdgeInsets.symmetric(vertical: 48),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.notifications_none_outlined,
                        size: 48,
                        color: AppColors.borderStrong,
                      ),
                      SizedBox(height: 12),
                      Text(
                        appTr('Hiện không có thông báo nào trong mục này.'),
                        style: TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 13.5,
                          color: AppColors.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: state.notifications.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final item = state.notifications[index];
                    return _buildNotificationCard(context, item, notifier);
                  },
                ),
        ),

        // 4. Footer Banner
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: const BoxDecoration(
            color: AppColors.surfaceSubtle,
            border: Border(top: BorderSide(color: AppColors.border)),
          ),
          child: Row(
            children: [
              Icon(Icons.verified_outlined, size: 14, color: AppColors.emerald),
              SizedBox(width: 6),
              Expanded(
                child: Text(
                  appTr(
                    'Hệ thống kiểm toán & thông báo bất biến FamilyFund Heritage 2026',
                  ),
                  style: TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 11,
                    color: AppColors.inkMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    if (widget.embedded) {
      return HeritageCard(
        padding: EdgeInsets.zero,
        borderRadius: AppRadius.xl,
        child: content,
      );
    }

    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 700),
        child: content,
      ),
    );
  }

  Widget _buildCategoryChip({
    required String label,
    required int count,
    required bool isSelected,
    required VoidCallback onTap,
    Color? highlightColor,
  }) {
    final activeColor = highlightColor ?? AppColors.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.full),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? activeColor : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.full),
          border: Border.all(
            color: isSelected ? activeColor : AppColors.borderStrong,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? Colors.white : AppColors.inkSecondary,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: isSelected
                    ? Colors.white.withAlpha(50)
                    : AppColors.surfaceSubtle,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$count',
                style: AppTypography.mono(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : AppColors.inkSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationCard(
    BuildContext context,
    NotificationModel item,
    NotificationListNotifier notifier,
  ) {
    final isEscalation12H = item.isTaskOverdue12HEscalation;
    final isDeadlineWarning = item.isTaskDeadlineWarning && !isEscalation12H;
    final isAnniversary = item.isDeathAnniversaryReminder;
    final timeFormat = DateFormat('HH:mm • dd/MM/yyyy');
    final canCreateEvent = ref
        .watch(dualRbacSessionProvider)
        .canManageEventLifecycleAndPersonnel;

    return Container(
      decoration: BoxDecoration(
        color: isEscalation12H
            ? AppColors.dangerSoft
            : (item.isRead
                  ? AppColors.surface
                  : AppColors.primarySoft.withAlpha(115)),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
          color: isEscalation12H
              ? AppColors.danger
              : (isDeadlineWarning
                    ? AppColors.danger.withAlpha(140)
                    : (isAnniversary
                          ? AppColors.gold
                          : (item.isRead
                                ? AppColors.border
                                : AppColors.primary.withAlpha(90)))),
          width: (isEscalation12H || isDeadlineWarning || isAnniversary)
              ? 1.4
              : 1.0,
        ),
        boxShadow: AppShadows.cardShadow,
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Category Badge + Status + Timestamp
          Row(
            children: [
              if (isEscalation12H)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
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
                        size: 12,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'LEO THANG 12H',
                        style: AppTypography.mono(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                )
              else if (isDeadlineWarning)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.dangerSoft,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.danger),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.alarm_on,
                        size: 12,
                        color: AppColors.danger,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        appTr('CẢNH BÁO 24H'),
                        style: AppTypography.mono(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.danger,
                        ),
                      ),
                    ],
                  ),
                )
              else if (isAnniversary)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.goldSoft,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.gold),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.auto_stories,
                        size: 12,
                        color: AppColors.goldText,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        appTr('GIỖ CHẠP'),
                        style: AppTypography.mono(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.goldText,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: item.category.backgroundColor,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        item.category.icon,
                        size: 12,
                        color: item.category.primaryColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        item.category.displayName,
                        style: AppTypography.mono(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: item.category.primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(width: 8),
              if (!item.isRead)
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              const Spacer(),
              Text(
                timeFormat.format(item.createdAt),
                style: AppTypography.mono(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w500,
                  color: AppColors.inkMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Title
          Text(
            item.title,
            style: TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 13.5,
              fontWeight: item.isRead ? FontWeight.w600 : FontWeight.bold,
              color: isDeadlineWarning
                  ? AppColors.danger
                  : (isAnniversary ? AppColors.primary : AppColors.ink),
            ),
          ),
          const SizedBox(height: 4),

          // Content
          Text(
            item.content,
            style: const TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 12,
              color: AppColors.inkSecondary,
              height: 1.4,
            ),
          ),

          // Hộp tóm tắt thông tin ngày giỗ (US-40)
          if (isAnniversary) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.goldSoft,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(color: AppColors.gold.withAlpha(110)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    size: 14,
                    color: AppColors.amber,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      appTr(
                        'Người mất: ${item.deceasedName} • Âm lịch: ${item.deathDateLunar} • Dương lịch: ${DateFormat('dd/MM/yyyy').format(item.deathDateSolar)}',
                      ),
                      style: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.goldText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),

          // Action row
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: [
              if (isAnniversary && canCreateEvent)
                ElevatedButton.icon(
                  key: const Key('quick_create_anniversary_event_btn'),
                  onPressed: () {
                    final rootContext = Navigator.of(
                      context,
                      rootNavigator: true,
                    ).context;
                    if (!widget.embedded) {
                      Navigator.of(context).pop();
                    }
                    showModalBottomSheet(
                      context: rootContext,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (ctx) => CreateEventSheet(
                        initialEventName: appTr(
                          'Lễ Đám Giỗ ${item.deceasedName}',
                        ),
                        initialLunarDate: item.deathDateLunar,
                        initialSolarDate: item.deathDateSolar,
                        initialLocation: item.suggestedLocation,
                        initialDescription:
                            item.suggestedDescription ??
                            appTr(
                              'Lễ tưởng niệm và cúng giỗ ${item.deceasedName} ngày ${item.deathDateLunar}. Con cháu tề tựu dâng hương tưởng nhớ công đức thế hệ trước.',
                            ),
                        initialEstimatedBudget: item.suggestedBudget,
                        fromAnniversaryReminder: true,
                      ),
                    );
                  },
                  icon: const Icon(Icons.celebration_outlined, size: 14),
                  label: Text(
                    appTr('Tạo sự kiện Đám giỗ'),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    minimumSize: const Size(0, 32),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                  ),
                ),
              if (item.category == NotificationCategoryEnum.task)
                ElevatedButton.icon(
                  onPressed: () {
                    final router = GoRouter.of(context);
                    if (!widget.embedded) {
                      Navigator.of(context).pop();
                    }
                    final eventId = item.referenceId;
                    if (eventId != null && eventId.isNotEmpty) {
                      ref
                          .read(taskListProvider(eventId).notifier)
                          .loadTasks(showLoading: false);
                      router.go('/events/$eventId/tasks');
                    } else {
                      router.go('/events');
                    }
                  },
                  icon: const Icon(Icons.arrow_forward, size: 14),
                  label: Text(
                    appTr('Xem Công Việc'),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDeadlineWarning
                        ? AppColors.danger
                        : AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    minimumSize: const Size(0, 32),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                  ),
                ),
              if (!item.isRead)
                OutlinedButton(
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    final ok = await notifier.markAsRead(item.notificationId);
                    if (!ok) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(appTr('Không thể đánh dấu đã đọc.')),
                          backgroundColor: AppColors.danger,
                        ),
                      );
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: AppColors.borderStrong),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    minimumSize: const Size(0, 32),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                  ),
                  child: Text(
                    appTr('Đánh dấu đã đọc'),
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 11,
                      color: AppColors.inkSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
