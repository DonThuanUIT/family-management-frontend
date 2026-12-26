import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/security/rbac_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/heritage_shell_scope.dart';
import '../providers/event_providers.dart';
import '../widgets/event_budget_hero_card.dart';
import '../widgets/task_budget_breakdown_section.dart';
import '../../../finance/presentation/widgets/overdue_advance_alert_banner.dart';

import '../../../../core/l10n/app_translator.dart';

/// Bảng Điều Khiển Ngân Sách Sự Kiện (Event Budget Dashboard - US-37).
/// Hiển thị thanh tiến độ tiêu dùng ngân sách và banner cảnh báo màu đỏ khi vượt trần dự toán.
class EventBudgetDashboardScreen extends ConsumerWidget {
  final String eventId;

  const EventBudgetDashboardScreen({super.key, required this.eventId});

  static const Color primaryColor = AppColors.primary; // Đỏ huyết dụ
  static const Color backgroundColor = AppColors.canvas; // Trắng ngà
  static const Color subtextColor = AppColors.inkSecondary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final budgetAsync = ref.watch(eventBudgetSummaryProvider(eventId));
    final isInsideShell = HeritageShellScope.isInside(context);
    final session = ref.watch(dualRbacSessionProvider);
    final events = ref.watch(eventListProvider).events;
    final matchedEvent = events
        .where((event) => event.eventId == eventId)
        .firstOrNull;
    final detailEvent =
        (!session.isAdmin &&
            !session.isClanHead &&
            session.memberId.isNotEmpty &&
            (matchedEvent == null || matchedEvent.personnel.isEmpty))
        ? ref.watch(eventDetailsProvider(eventId)).value
        : null;
    final personnel = detailEvent?.personnel ?? matchedEvent?.personnel;
    final canAccessSettlements = session.canAccessEventSettlements(
      personnel: personnel,
      eventId: eventId,
    );
    final canAccessLock = session.canAccessEventLock(
      personnel: personnel,
      eventId: eventId,
    );

    final actionButtons = <Widget>[
      if (canAccessSettlements)
        IconButton(
          tooltip: appTr('Đối Soát Quyết Toán'),
          visualDensity: VisualDensity.compact,
          icon: const Icon(
            Icons.fact_check_outlined,
            size: 20,
            color: primaryColor,
          ),
          onPressed: () {
            context.push('/events/$eventId/settlements');
          },
        ),
      if (canAccessLock)
        IconButton(
          tooltip: appTr('Kiểm tra & khóa sổ sự kiện'),
          visualDensity: VisualDensity.compact,
          icon: const Icon(
            Icons.lock_clock_outlined,
            size: 20,
            color: AppColors.tealLedger,
          ),
          onPressed: () {
            context.push('/events/$eventId/lock');
          },
        ),
      IconButton(
        tooltip: appTr('Báo cáo thu chi minh bạch'),
        visualDensity: VisualDensity.compact,
        icon: const Icon(
          Icons.summarize_outlined,
          size: 20,
          color: AppColors.emerald,
        ),
        onPressed: () {
          context.push('/events/$eventId/transparency-report');
        },
      ),
      if (session.canViewFinancialVouchersReport)
        IconButton(
          tooltip: appTr('Bảng Kê Chứng Từ Tài Chính'),
          visualDensity: VisualDensity.compact,
          icon: const Icon(
            Icons.receipt_long_outlined,
            size: 20,
            color: AppColors.amber,
          ),
          onPressed: () {
            context.push('/events/$eventId/financial-vouchers');
          },
        ),
      IconButton(
        tooltip: appTr('Làm mới số liệu'),
        visualDensity: VisualDensity.compact,
        icon: const Icon(Icons.refresh, size: 20, color: subtextColor),
        onPressed: () => ref.invalidate(eventBudgetSummaryProvider(eventId)),
      ),
      IconButton(
        tooltip: appTr('Xuất Báo Cáo Thu Chi (PDF/Excel)'),
        visualDensity: VisualDensity.compact,
        icon: const Icon(
          Icons.file_download_outlined,
          size: 20,
          color: primaryColor,
        ),
        onPressed: () {
          context.push('/events/$eventId/transparency-report');
        },
      ),
    ];

    Widget buildInlineShellHeader(String subtitle, {bool isError = false}) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: AppShadows.cardShadow,
        ),
        child: Wrap(
          spacing: 12,
          runSpacing: 8,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: appTr('Quay lại'),
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.arrow_back_ios_new,
                    size: 18,
                    color: AppColors.ink,
                  ),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        appTr('Bảng Điều Khiển Ngân Sách'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTypography.serif,
                          fontSize: 16.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.ink,
                        ),
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 11.5,
                          color: isError ? AppColors.danger : subtextColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Wrap(spacing: 2, runSpacing: 4, children: actionButtons),
          ],
        ),
      );
    }

    return Scaffold(
      backgroundColor: HeritageShellScope.scaffoldBackgroundColor(
        context,
        backgroundColor,
      ),
      appBar: isInsideShell
          ? null
          : AppBar(
              backgroundColor: AppColors.surface,
              elevation: 0.5,
              leading: IconButton(
                icon: const Icon(
                  Icons.arrow_back_ios_new,
                  size: 18,
                  color: AppColors.ink,
                ),
                onPressed: () => context.pop(),
              ),
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    appTr('Bảng Điều Khiển Ngân Sách'),
                    style: TextStyle(
                      fontFamily: AppTypography.sans,
                      fontSize: 15.5,
                      fontWeight: FontWeight.bold,
                      color: AppColors.ink,
                    ),
                  ),
                  budgetAsync.when(
                    data: (budget) => Text(
                      budget.eventName,
                      style: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 11,
                        color: subtextColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    loading: () => Text(
                      appTr('Đang tải số liệu...'),
                      style: TextStyle(fontSize: 11, color: subtextColor),
                    ),
                    error: (_, _) => Text(
                      appTr('Không thể tải sự kiện'),
                      style: TextStyle(fontSize: 11, color: AppColors.danger),
                    ),
                  ),
                ],
              ),
              actions: [...actionButtons, const SizedBox(width: 4)],
            ),
      body: budgetAsync.when(
        loading: () => Column(
          children: [
            if (isInsideShell)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: buildInlineShellHeader(appTr('Đang tải số liệu...')),
              ),
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: primaryColor,
                    ),
                    SizedBox(height: 12),
                    Text(
                      appTr('Đang tổng hợp ngân sách sự kiện...'),
                      style: TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 13,
                        color: subtextColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        error: (err, stack) => Column(
          children: [
            if (isInsideShell)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: buildInlineShellHeader(
                  appTr('Không thể tải sự kiện'),
                  isError: true,
                ),
              ),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 42,
                        color: AppColors.danger,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        appTr('Không thể tải dữ liệu ngân sách: $err'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 13,
                          color: AppColors.danger,
                        ),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () =>
                            ref.invalidate(eventBudgetSummaryProvider(eventId)),
                        icon: const Icon(Icons.refresh, size: 16),
                        label: Text(appTr('Thử Lại')),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        data: (budget) {
          final manageTasksButton = ElevatedButton.icon(
            onPressed: () {
              context.push('/events/$eventId/tasks');
            },
            icon: const Icon(Icons.assignment_outlined, size: 16),
            label: Text(
              canAccessSettlements
                  ? appTr('Quản Lý Phiếu Chi')
                  : appTr('Xem Hạng Mục Công Việc'),
              style: const TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: 0,
            ),
          );

          final exportButton = OutlinedButton.icon(
            onPressed: () {
              context.push('/events/$eventId/transparency-report');
            },
            icon: const Icon(
              Icons.download_rounded,
              size: 16,
              color: primaryColor,
            ),
            label: Text(
              appTr('Xuất Báo Cáo'),
              style: TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: primaryColor,
              ),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: primaryColor),
              padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          );

          final settlementsButton = OutlinedButton.icon(
            onPressed: () {
              context.push(
                '/events/$eventId/settlements?eventName=${Uri.encodeComponent(budget.eventName)}',
              );
            },
            icon: const Icon(
              Icons.fact_check_outlined,
              size: 16,
              color: primaryColor,
            ),
            label: Text(
              appTr('Đối Soát Quyết Toán'),
              style: TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
                color: primaryColor,
              ),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: primaryColor),
              padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          );

          final lockEventButton = ElevatedButton.icon(
            onPressed: () {
              context.push('/events/$eventId/lock');
            },
            icon: const Icon(Icons.lock_clock_outlined, size: 16),
            label: Text(
              appTr('Kiểm tra khóa sổ'),
              style: TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.tealLedger,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              elevation: 0,
            ),
          );

          return LayoutBuilder(
            builder: (context, constraints) {
              final isDesktop = constraints.maxWidth >= 900;

              if (isDesktop) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1240),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (isInsideShell) ...[
                            buildInlineShellHeader(budget.eventName),
                            const SizedBox(height: 16),
                          ],
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Cột trái (5 phần): Thẻ Hero tổng quan & tác vụ nhanh
                              Expanded(
                                flex: 5,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    OverdueAdvanceAlertBanner(
                                      eventId: eventId,
                                      eventName: budget.eventName,
                                    ),
                                    EventBudgetHeroCard(budget: budget),
                                    const SizedBox(height: 16),
                                    Container(
                                      padding: const EdgeInsets.all(16),
                                      decoration: BoxDecoration(
                                        color: AppColors.surface,
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: AppColors.border,
                                        ),
                                        boxShadow: AppShadows.cardShadow,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Text(
                                            canAccessSettlements
                                                ? appTr(
                                                    'Tác Vụ Điều Hành Ngân Sách',
                                                  )
                                                : appTr(
                                                    'Tra Cứu Ngân Sách & Công Việc',
                                                  ),
                                            style: const TextStyle(
                                              fontFamily: AppTypography.sans,
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.ink,
                                            ),
                                          ),
                                          const SizedBox(height: 12),
                                          Wrap(
                                            spacing: 10,
                                            runSpacing: 10,
                                            children: [
                                              manageTasksButton,
                                              if (canAccessSettlements)
                                                settlementsButton,
                                              if (canAccessLock)
                                                lockEventButton,
                                              exportButton,
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 24),
                              // Cột phải (7 phần): Phân rã chi tiết hạng mục chi tiêu
                              Expanded(
                                flex: 7,
                                child: TaskBudgetBreakdownSection(
                                  eventId: eventId,
                                  tasks: budget.taskBreakdowns,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 800),
                  child: Column(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (isInsideShell) ...[
                                buildInlineShellHeader(budget.eventName),
                                const SizedBox(height: 14),
                              ],
                              OverdueAdvanceAlertBanner(
                                eventId: eventId,
                                eventName: budget.eventName,
                              ),
                              // 1. Thẻ Hero Tổng Quan Ngân Sách Tích Hợp
                              EventBudgetHeroCard(budget: budget),

                              const SizedBox(height: 20),

                              // 2. Phân Rã Hạng Mục Chi Tiêu Dạng Accordion Thu Gọn
                              TaskBudgetBreakdownSection(
                                eventId: eventId,
                                tasks: budget.taskBreakdowns,
                              ),

                              const SizedBox(height: 16),
                            ],
                          ),
                        ),
                      ),

                      // 3. Thanh Hành Động Chân Trang (Gọn gàng & An toàn)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        decoration: const BoxDecoration(
                          color: AppColors.surface,
                          border: Border(
                            top: BorderSide(color: AppColors.border),
                          ),
                          boxShadow: AppShadows.cardShadow,
                        ),
                        child: SafeArea(
                          top: false,
                          bottom: !isInsideShell,
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                manageTasksButton,
                                if (canAccessSettlements) ...[
                                  const SizedBox(width: 8),
                                  settlementsButton,
                                ],
                                if (canAccessLock) ...[
                                  const SizedBox(width: 8),
                                  lockEventButton,
                                ],
                                const SizedBox(width: 8),
                                exportButton,
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
