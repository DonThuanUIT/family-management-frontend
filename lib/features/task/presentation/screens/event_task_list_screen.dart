import '../widgets/task_planning.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/error_message_box.dart';
import '../../../../core/security/rbac_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/heritage_card.dart';
import '../../../../core/widgets/heritage_page_header.dart';
import '../../../../core/widgets/heritage_shell_scope.dart';
import '../../../../core/widgets/heritage_status_badge.dart';
import '../../../event/data/models/event_models.dart';
import '../../../event/data/repositories/event_repository_impl.dart';
import '../../../event/presentation/providers/event_providers.dart';
import '../../../finance/presentation/providers/advance_voucher_providers.dart';
import '../../../finance/presentation/widgets/overdue_advance_alert_banner.dart';
import '../../data/models/task_models.dart';
import '../providers/task_providers.dart';
import '../widgets/assign_task_dialog.dart';
import '../widgets/branch_overdue_escalation_card.dart';
import '../widgets/create_task_dialog.dart';
import '../widgets/task_card.dart';

import '../../../../core/l10n/app_translator.dart';

/// Màn hình danh sách công việc chuẩn bị cho sự kiện (US-07).
/// Hỗ trợ thích ứng đa nền tảng (Web 1280px + Mobile 390px) và đủ 5 trạng thái màn hình:
/// Đang tải, Rỗng, Lỗi, Không đủ quyền (Chế độ Thành viên), và Chỉ đọc (Sự kiện Closed).
class EventTaskListScreen extends ConsumerStatefulWidget {
  final String eventId;

  const EventTaskListScreen({super.key, required this.eventId});

  @override
  ConsumerState<EventTaskListScreen> createState() =>
      _EventTaskListScreenState();
}

class _EventTaskListScreenState extends ConsumerState<EventTaskListScreen>
    with WidgetsBindingObserver {
  final TextEditingController _searchController = TextEditingController();
  EventModel? _cachedEvent;
  bool _hasEventDetail = false;
  bool _isLoadingEvent = false;
  bool _useKanbanView = true;
  final _completingTaskIds = <String>{};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _fetchEventDetail();
    Future.microtask(() {
      if (!mounted) return;
      if (!ref.read(taskListProvider(widget.eventId)).isLoading) {
        _reloadTasksAndVouchers(showLoading: false);
      }
    });
  }

  @override
  void didUpdateWidget(covariant EventTaskListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.eventId != widget.eventId) {
      _fetchEventDetail();
      _reloadTasksAndVouchers(showLoading: true);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _reloadTasksAndVouchers(showLoading: false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchEventDetail() async {
    // 1. Kiểm tra trước trong eventListProvider
    final eventListState = ref.read(eventListProvider);
    for (final e in eventListState.events) {
      if (e.eventId == widget.eventId) {
        setState(() => _cachedEvent = e);
        break;
      }
    }

    // 2. Tải chi tiết sự kiện từ repository để đảm bảo có đầy đủ mảng personnel
    setState(() {
      _hasEventDetail = false;
      _isLoadingEvent = _cachedEvent == null;
    });
    try {
      final repo = ref.read(eventRepositoryProvider);
      final detailed = await repo.getEventDetail(widget.eventId);
      if (mounted) {
        setState(() {
          _cachedEvent = detailed;
          _hasEventDetail = true;
          _isLoadingEvent = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoadingEvent = false);
      }
    }
  }

  Future<void> _reloadTasksAndVouchers({required bool showLoading}) async {
    await ref
        .read(taskListProvider(widget.eventId).notifier)
        .loadTasks(showLoading: showLoading);
    if (!mounted) return;
    final tasks = ref.read(taskListProvider(widget.eventId)).tasks;
    for (final task in tasks) {
      ref.invalidate(taskAdvanceVouchersProvider(task.taskId));
    }
  }

  void _openCreateTask(EventModel event) {
    CreateTaskDialog.show(context, event: event);
  }

  void _openAssignTask(EventModel event, TaskModel task) {
    AssignTaskDialog.show(context, event: event, task: task);
  }

  Future<void> _completeTask(TaskModel task) async {
    if (_completingTaskIds.contains(task.taskId)) return;
    setState(() => _completingTaskIds.add(task.taskId));
    try {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(appTr('Bạn đã làm xong việc này?')),
          content: Text(
            appTr('Đánh dấu công việc “${task.taskName}” đã hoàn thành?'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(appTr('Hủy')),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(appTr('Hoàn thành')),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      await ref
          .read(taskListProvider(widget.eventId).notifier)
          .completeTask(task.taskId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(appTr('Đã hoàn thành công việc.'))),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(formatErrorMessage(error))));
    } finally {
      if (mounted) setState(() => _completingTaskIds.remove(task.taskId));
    }
  }

  @override
  Widget build(BuildContext context) {
    final taskState = ref.watch(taskListProvider(widget.eventId));
    final session = ref.watch(dualRbacSessionProvider);

    final event = _cachedEvent;
    final isClosed = event?.isClosed ?? false;
    final planning =
        event != null &&
        canPlanTasks(event, ref.watch(taskClockProvider(event.eventDatetime)));
    final canManage =
        event != null &&
        session.canManageTasks(
          isClosed: isClosed,
          personnel: event.personnel,
          eventId: widget.eventId,
        );

    final isDesktop = MediaQuery.of(context).size.width >= 840;
    final isInsideShell = HeritageShellScope.isInside(context);

    // [US-47] Tính toán danh sách công việc trễ hạn >= 12h gửi riêng cho Trưởng chi / Trưởng nhánh
    final bool canViewEscalationCard =
        session.isBranchHead &&
        session.managedBranchId != null &&
        session.managedBranchId!.isNotEmpty;

    final List<TaskModel> escalationTasksToShow;
    final String displayBranchName;

    if (!canViewEscalationCard) {
      escalationTasksToShow = const [];
      displayBranchName = '';
    } else {
      escalationTasksToShow = taskState.tasks.where((t) {
        if (!t.isOverdue12Hours) return false;
        final matchesBranchId =
            t.assignedBranchId != null &&
            t.assignedBranchId!.trim() == session.managedBranchId!.trim();
        final matchesBranchName =
            t.assignedBranchName != null &&
            session.branchName.isNotEmpty &&
            (t.assignedBranchName!.trim().toLowerCase() ==
                    session.branchName.trim().toLowerCase() ||
                t.assignedBranchName!.toLowerCase().contains(
                  session.branchName.toLowerCase(),
                ));
        return matchesBranchId || matchesBranchName;
      }).toList();
      displayBranchName = session.branchName.isNotEmpty
          ? session.branchName
          : appTr('Nhánh phụ trách');
    }

    return Scaffold(
      backgroundColor: HeritageShellScope.scaffoldBackgroundColor(context),
      appBar: isInsideShell
          ? null
          : AppBar(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    appTr('Công việc cần chuẩn bị'),
                    style: TextStyle(
                      fontFamily: AppTypography.serif,
                      fontSize: 15.5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (event != null)
                    Text(
                      '${event.eventName} • ${event.formattedSolarDayMonth}',
                      style: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 11,
                        color: Colors.white70,
                      ),
                    ),
                ],
              ),
              bottom: _isLoadingEvent
                  ? const PreferredSize(
                      preferredSize: Size.fromHeight(2),
                      child: LinearProgressIndicator(
                        minHeight: 2,
                        color: AppColors.goldBright,
                        backgroundColor: Colors.transparent,
                      ),
                    )
                  : null,
              actions: [
                IconButton(
                  tooltip: appTr('Tải lại danh sách'),
                  icon: const Icon(Icons.refresh),
                  onPressed: () => _reloadTasksAndVouchers(showLoading: true),
                ),
                if (canManage && planning && isDesktop)
                  Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: ElevatedButton.icon(
                      onPressed: () => _openCreateTask(event),
                      icon: const Icon(Icons.add_task, size: 16),
                      label: Text(
                        appTr('Thêm công việc'),
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.goldBright,
                        foregroundColor: AppColors.ink,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
      floatingActionButton: (!isDesktop && canManage && planning)
          ? FloatingActionButton.extended(
              onPressed: () => _openCreateTask(event),
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_task),
              label: Text(
                appTr('Tạo việc'),
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            )
          : null,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          await _reloadTasksAndVouchers(showLoading: false);
          await _fetchEventDetail();
        },
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppSpacing.pageMaxWidth,
            ),
            child: ListView(
              cacheExtent: 1500,
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 24 : 16,
                vertical: 16,
              ),
              children: [
                if (isInsideShell) ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/events');
                        }
                      },
                      icon: const Icon(Icons.arrow_back_rounded, size: 18),
                      label: Text(appTr('Quay lại Sự kiện')),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.inkSecondary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  HeritagePageHeader(
                    title: appTr('Công việc cần chuẩn bị'),
                    subtitle: event != null
                        ? '${event.eventName} • ${event.formattedSolarDayMonth}'
                        : appTr(
                            'Giao việc và theo dõi tiến độ chuẩn bị sự kiện.',
                          ),
                    actions: [
                      OutlinedButton.icon(
                        onPressed: () =>
                            _reloadTasksAndVouchers(showLoading: true),
                        icon: const Icon(Icons.refresh, size: 16),
                        label: Text(appTr('Tải lại')),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.inkSecondary,
                          side: const BorderSide(color: AppColors.borderStrong),
                        ),
                      ),
                      if (canManage && planning && isDesktop)
                        ElevatedButton.icon(
                          onPressed: () => _openCreateTask(event),
                          icon: const Icon(Icons.add_task, size: 16),
                          label: Text(
                            appTr('Thêm công việc'),
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            elevation: 0,
                          ),
                        ),
                    ],
                  ),
                  if (_isLoadingEvent) ...[
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: const LinearProgressIndicator(
                        minHeight: 2.5,
                        color: AppColors.goldBright,
                        backgroundColor: AppColors.border,
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                ],
                // 1. Banner trạng thái Sự kiện Closed (Chỉ đọc)
                if (!planning && !isClosed && event != null)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: Text(planningClosedMessage),
                  ),
                if (isClosed)
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.amberSoft,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: AppColors.amber.withAlpha(90)),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.lock_outline,
                          size: 18,
                          color: AppColors.amber,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                appTr('Sự kiện đã kết thúc và khóa sổ'),
                                style: TextStyle(
                                  fontFamily: AppTypography.sans,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.ink,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                appTr(
                                  'Toàn bộ quyền hạn thao tác chuẩn bị sự kiện đã tự động chuyển sang Chế độ Chỉ đọc. Nút tạo và gán việc đã bị khóa.',
                                ),
                                style: TextStyle(
                                  fontFamily: AppTypography.sans,
                                  fontSize: 11.5,
                                  color: AppColors.amber,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                // 2. Banner Không đủ quyền (Chế độ Thành viên)
                if (!canManage && !isClosed)
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSubtle,
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.visibility_outlined,
                          size: 18,
                          color: AppColors.inkSecondary,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            appTr(
                              'Để thêm việc hoặc đổi người phụ trách, hãy liên hệ Ban tổ chức, Trưởng tộc hoặc quản trị viên.',
                            ),
                            style: TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 11.5,
                              color: AppColors.inkSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                // 3. Header Card tổng quan sự kiện
                if (event != null)
                  _buildEventHeaderCard(event, isDesktop, canManage, isClosed),

                const SizedBox(height: 14),

                // [US-48] Banner cảnh báo khẩn cấp khi có các khoản tạm ứng quá hạn nộp chứng từ
                OverdueAdvanceAlertBanner(
                  eventId: widget.eventId,
                  eventName: event?.eventName,
                ),

                // [US-47] Thẻ cảnh báo khẩn cấp màu đỏ gửi riêng cho Trưởng chi / Trưởng nhánh
                if (canViewEscalationCard && escalationTasksToShow.isNotEmpty)
                  BranchOverdueEscalationCard(
                    overdueTasks: escalationTasksToShow,
                    branchName: displayBranchName,
                  ),

                // 3b. Dải 4 thẻ KPI tổng quan hạng mục & tạm ứng
                if (taskState.tasks.isNotEmpty) ...[
                  _buildTaskKpiStrip(taskState),
                  const SizedBox(height: 14),
                ],

                // 4. Thanh lọc & Tìm kiếm
                _buildFilterToolbar(taskState, isDesktop),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilterChip(
                    label: Text(appTr('Việc của tôi')),
                    selected: taskState.onlyMine,
                    onSelected: (v) => ref
                        .read(taskListProvider(widget.eventId).notifier)
                        .setOnlyMine(v),
                  ),
                ),

                const SizedBox(height: 14),

                // 5. Nội dung danh sách công việc theo 5 trạng thái
                if (taskState.isLoading && taskState.tasks.isEmpty)
                  _buildLoadingState()
                else if (taskState.errorMessage != null)
                  _buildErrorState(taskState.errorMessage!)
                else if (taskState.tasks.isEmpty)
                  _buildEmptyState(canManage && planning, isClosed, event)
                else
                  _buildTaskGrid(
                    taskState,
                    taskState.filteredTasks,
                    isDesktop,
                    canManage,
                    isClosed,
                    event,
                  ),

                SizedBox(height: isDesktop ? 40 : 100),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Khung tổng quan sự kiện
  Widget _buildEventHeaderCard(
    EventModel event,
    bool isDesktop,
    bool canManage,
    bool isClosed,
  ) {
    final lunarText = event.eventDateLunar?.trim();
    final timeLabel = (lunarText != null && lunarText.isNotEmpty)
        ? '${event.formattedSolarTime} - ${event.formattedSolarDate} ($lunarText)'
        : '${event.formattedSolarTime} - ${event.formattedSolarDate}';

    return HeritageCard(
      padding: const EdgeInsets.all(18),
      borderRadius: AppRadius.lg,
      topAccentColor: isClosed ? AppColors.borderStrong : AppColors.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  event.eventName,
                  style: const TextStyle(
                    fontFamily: AppTypography.serif,
                    fontSize: 17.5,
                    fontWeight: FontWeight.bold,
                    color: AppColors.ink,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              HeritageStatusBadge(
                label: event.lifecycleStatus.displayName,
                tone: isClosed
                    ? HeritageBadgeTone.neutral
                    : HeritageBadgeTone.emerald,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 16,
            runSpacing: 6,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.calendar_month,
                    size: 15,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    timeLabel,
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    size: 15,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    event.location,
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 12,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 15,
                    color: AppColors.tealLedger,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    appTr('Dự toán: ${event.formattedBudgetMillion}'),
                    style: AppTypography.mono(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Dải 4 thẻ KPI tổng quan hạng mục & tạm ứng
  Widget _buildTaskKpiStrip(TaskListState state) {
    final totalAdvanceBudget = state.tasks.fold<int>(
      0,
      (sum, t) => sum + t.advanceBudget,
    );

    final cards = [
      HeritageKpiCard(
        label: appTr('Tổng việc'),
        value: appTr('${state.totalCount} việc'),
        subtitle: state.unassignedCount > 0
            ? appTr('${state.unassignedCount} chưa giao')
            : appTr('Đã giao hết việc'),
        icon: Icons.assignment_outlined,
        accentColor: AppColors.ink,
      ),
      HeritageKpiCard(
        label: TaskStatusEnum.inProgress.displayName,
        value: appTr('${state.inProgressCount} việc'),
        subtitle: state.overdueCount > 0
            ? appTr('${state.overdueCount} việc quá hạn')
            : appTr('Đúng tiến độ'),
        icon: Icons.pending_actions_outlined,
        accentColor: state.overdueCount > 0
            ? AppColors.danger
            : AppColors.amber,
      ),
      HeritageKpiCard(
        label: appTr('Đã hoàn thành'),
        value: appTr('${state.completedCount} việc'),
        subtitle: state.totalCount > 0
            ? appTr(
                '${((state.completedCount / state.totalCount) * 100).round()}% hoàn tất',
              )
            : appTr('Chưa phát sinh'),
        icon: Icons.verified_outlined,
        accentColor: AppColors.emerald,
      ),
      HeritageKpiCard(
        label: appTr('Dự toán tạm ứng'),
        value: AppFormatters.formatVnd(totalAdvanceBudget),
        subtitle: appTr('Ngân sách đầu việc'),
        icon: Icons.account_balance_wallet_outlined,
        accentColor: AppColors.primary,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(14) / 14;
        if (constraints.maxWidth >= 920 * scale) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < cards.length; i++) ...[
                  if (i > 0) const SizedBox(width: 12),
                  Expanded(child: cards[i]),
                ],
              ],
            ),
          );
        }

        if (constraints.maxWidth < 460 * scale) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (scale <= 1.1)
                Row(
                  children: [
                    Expanded(child: cards[0]),
                    const SizedBox(width: 10),
                    Expanded(child: cards[1]),
                  ],
                )
              else ...[
                cards[0],
                const SizedBox(height: 10),
                cards[1],
              ],
              const SizedBox(height: 10),
              cards[2],
              const SizedBox(height: 10),
              cards[3],
            ],
          );
        }
        return Column(
          children: [
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: cards[0]),
                  const SizedBox(width: 10),
                  Expanded(child: cards[1]),
                ],
              ),
            ),
            const SizedBox(height: 10),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: cards[2]),
                  const SizedBox(width: 10),
                  Expanded(child: cards[3]),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  /// Thanh công cụ lọc & tìm kiếm
  Widget _buildFilterToolbar(TaskListState state, bool isDesktop) {
    final filters = [
      _filterChip(
        label: appTr('Tất cả (${state.totalCount})'),
        isSelected: state.selectedStatus == null,
        onSelected: () => ref
            .read(taskListProvider(widget.eventId).notifier)
            .setStatusFilter(null),
      ),
      _filterChip(
        label: appTr('Chưa giao (${state.unassignedCount})'),
        isSelected: state.selectedStatus == TaskStatusEnum.unassigned,
        onSelected: () => ref
            .read(taskListProvider(widget.eventId).notifier)
            .setStatusFilter(TaskStatusEnum.unassigned),
      ),
      _filterChip(
        label:
            '${TaskStatusEnum.inProgress.displayName} (${state.inProgressCount})',
        isSelected: state.selectedStatus == TaskStatusEnum.inProgress,
        onSelected: () => ref
            .read(taskListProvider(widget.eventId).notifier)
            .setStatusFilter(TaskStatusEnum.inProgress),
      ),
      _filterChip(
        label: appTr('Đã xong (${state.completedCount})'),
        isSelected: state.selectedStatus == TaskStatusEnum.completed,
        onSelected: () => ref
            .read(taskListProvider(widget.eventId).notifier)
            .setStatusFilter(TaskStatusEnum.completed),
      ),
      _filterChip(
        label: appTr('Quá hạn (${state.overdueCount})'),
        isSelected: state.selectedStatus == TaskStatusEnum.overdue,
        onSelected: () => ref
            .read(taskListProvider(widget.eventId).notifier)
            .setStatusFilter(TaskStatusEnum.overdue),
      ),
    ];
    final filterChipsRow = isDesktop
        ? Wrap(spacing: 6, runSpacing: 6, children: filters)
        : SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (index, filter) in filters.indexed) ...[
                  if (index > 0) const SizedBox(width: 6),
                  filter,
                ],
              ],
            ),
          );

    final viewModeSwitch = Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildViewModeButton(
            label: appTr('Bảng công việc'),
            icon: Icons.view_column_outlined,
            isSelected: _useKanbanView,
            onTap: () => setState(() => _useKanbanView = true),
          ),
          const SizedBox(width: 2),
          _buildViewModeButton(
            label: appTr('Danh sách'),
            icon: Icons.grid_view_outlined,
            isSelected: !_useKanbanView,
            onTap: () => setState(() => _useKanbanView = false),
          ),
        ],
      ),
    );

    return HeritageCard(
      padding: const EdgeInsets.all(14),
      borderRadius: AppRadius.lg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isDesktop && state.selectedStatus == null)
            Row(
              children: [
                Expanded(child: filterChipsRow),
                const SizedBox(width: 12),
                viewModeSwitch,
              ],
            )
          else
            filterChipsRow,
          const SizedBox(height: 10),

          // Search Field
          TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: appTr('Tìm theo tên công việc hoặc người phụ trách'),
              prefixIcon: const Icon(
                Icons.search,
                size: 20,
                color: AppColors.inkMuted,
              ),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear, size: 18),
                      onPressed: () {
                        _searchController.clear();
                        ref
                            .read(taskListProvider(widget.eventId).notifier)
                            .setSearchQuery('');
                      },
                    )
                  : null,
              filled: true,
              fillColor: AppColors.surfaceSubtle,
              contentPadding: const EdgeInsets.symmetric(vertical: 8),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                borderSide: const BorderSide(color: AppColors.border),
              ),
            ),
            onChanged: (val) {
              ref
                  .read(taskListProvider(widget.eventId).notifier)
                  .setSearchQuery(val);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildViewModeButton({
    required String label,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.sm),
          boxShadow: isSelected ? AppShadows.cardShadow : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? AppColors.primary : AppColors.inkSecondary,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 11.5,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? AppColors.primary : AppColors.inkSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onSelected,
  }) {
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) => onSelected(),
      checkmarkColor: Colors.white,
      labelStyle: TextStyle(
        fontFamily: AppTypography.sans,
        fontSize: 11.5,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
        color: isSelected ? Colors.white : AppColors.inkSecondary,
      ),
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.surfaceSubtle,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.full),
        side: BorderSide(
          color: isSelected ? AppColors.primary : AppColors.border,
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Padding(
      padding: EdgeInsets.all(40),
      child: Center(
        child: Column(
          children: [
            CircularProgressIndicator(color: AppColors.primary),
            SizedBox(height: 14),
            Text(
              appTr('Đang tải danh sách công việc...'),
              style: TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 12.5,
                color: AppColors.inkSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return HeritageCard(
      padding: const EdgeInsets.all(32),
      borderColor: AppColors.danger.withAlpha(90),
      child: Column(
        children: [
          const Icon(Icons.error_outline, size: 40, color: AppColors.danger),
          const SizedBox(height: 12),
          Text(
            appTr('Không thể tải danh sách công việc'),
            style: TextStyle(
              fontFamily: AppTypography.serif,
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 12,
              color: AppColors.inkSecondary,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => _reloadTasksAndVouchers(showLoading: true),
            icon: const Icon(Icons.refresh, size: 16),
            label: Text(appTr('Thử lại')),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(bool canManage, bool isClosed, EventModel? event) {
    return HeritageCard(
      padding: const EdgeInsets.all(40),
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(30),
            ),
            child: const Icon(
              Icons.assignment_outlined,
              size: 32,
              color: AppColors.inkMuted,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            appTr('Chưa có công việc nào'),
            style: TextStyle(
              fontFamily: AppTypography.serif,
              fontSize: 15.5,
              fontWeight: FontWeight.bold,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            appTr('Chưa có việc nào được giao cho sự kiện này.'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: AppTypography.sans,
              fontSize: 12.5,
              color: AppColors.inkSecondary,
            ),
          ),
          if (canManage && !isClosed && event != null) ...[
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () => _openCreateTask(event),
              icon: const Icon(Icons.add, size: 16),
              label: Text(appTr('Thêm công việc')),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTaskGrid(
    TaskListState state,
    List<TaskModel> tasks,
    bool isDesktop,
    bool canManage,
    bool isClosed,
    EventModel? event,
  ) {
    if (tasks.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(24),
        alignment: Alignment.center,
        child: Text(
          appTr('Không tìm thấy công việc phù hợp với bộ lọc.'),
          style: TextStyle(fontSize: 12.5, color: Colors.grey),
        ),
      );
    }

    Widget buildCard(TaskModel task) => TaskCard(
      event: _hasEventDetail ? event : null,
      allowAssignment: event != null && canPlanTasks(event, DateTime.now()),
      task: task,
      canManage: canManage,
      isClosed: isClosed,
      onReassign: () {
        if (event != null) _openAssignTask(event, task);
      },
      onComplete: () => _completeTask(task),
      isCompleting: _completingTaskIds.contains(task.taskId),
    );

    if (!isDesktop) {
      return Column(
        children: tasks.map((task) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: buildCard(task),
          );
        }).toList(),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        if (_useKanbanView &&
            state.selectedStatus == null &&
            constraints.maxWidth >= 900) {
          final todoTasks = tasks
              .where((t) => t.status == TaskStatusEnum.unassigned)
              .toList();
          final inProgressTasks =
              tasks
                  .where(
                    (t) =>
                        t.status == TaskStatusEnum.inProgress ||
                        t.status == TaskStatusEnum.overdue,
                  )
                  .toList()
                ..sort((a, b) {
                  final aPri = a.isOverdue12Hours ? 2 : (a.isOverdue ? 1 : 0);
                  final bPri = b.isOverdue12Hours ? 2 : (b.isOverdue ? 1 : 0);
                  return bPri.compareTo(aPri);
                });
          final completedTasks = tasks
              .where((t) => t.status == TaskStatusEnum.completed)
              .toList();

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildKanbanLane(
                  title: appTr('Cần làm'),
                  dotColor: AppColors.inkSecondary,
                  badgeTone: HeritageBadgeTone.neutral,
                  tasks: todoTasks,
                  buildCard: buildCard,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _buildKanbanLane(
                  title: inProgressTasks.any((task) => task.isOverdue)
                      ? appTr(
                          '${TaskStatusEnum.inProgress.displayName} và quá hạn',
                        )
                      : TaskStatusEnum.inProgress.displayName,
                  dotColor: AppColors.primary,
                  badgeTone: HeritageBadgeTone.amber,
                  tasks: inProgressTasks,
                  buildCard: buildCard,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _buildKanbanLane(
                  title: appTr('Đã hoàn thành'),
                  dotColor: AppColors.emerald,
                  badgeTone: HeritageBadgeTone.emerald,
                  tasks: completedTasks,
                  buildCard: buildCard,
                ),
              ),
            ],
          );
        }

        // Chế độ Danh sách hoặc khi đang lọc 1 trạng thái: lưới 2 cột tự co chiều cao
        final rows = <Widget>[];
        for (int i = 0; i < tasks.length; i += 2) {
          final first = tasks[i];
          final second = (i + 1 < tasks.length) ? tasks[i + 1] : null;
          rows.add(
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: buildCard(first)),
                const SizedBox(width: 16),
                Expanded(
                  child: second != null
                      ? buildCard(second)
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          );
          if (i + 2 < tasks.length) {
            rows.add(const SizedBox(height: 14));
          }
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: rows,
        );
      },
    );
  }

  Widget _buildKanbanLane({
    required String title,
    required Color dotColor,
    required HeritageBadgeTone badgeTone,
    required List<TaskModel> tasks,
    required Widget Function(TaskModel task) buildCard,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title.toUpperCase(),
                    style: const TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                      color: AppColors.inkSecondary,
                    ),
                  ),
                ),
                HeritageStatusBadge(
                  label: appTr('${tasks.length} việc'),
                  tone: badgeTone,
                  useMono: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          if (tasks.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 12),
              decoration: BoxDecoration(
                color: AppColors.surface.withAlpha(140),
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.border),
              ),
              alignment: Alignment.center,
              child: Text(
                appTr('Chưa có việc ở trạng thái này'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: 12,
                  color: AppColors.inkMuted,
                ),
              ),
            )
          else
            for (int i = 0; i < tasks.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              buildCard(tasks[i]),
            ],
        ],
      ),
    );
  }
}
