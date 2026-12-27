import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/security/rbac_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/adaptive_modal.dart';
import '../../../../core/widgets/heritage_shell_scope.dart';
import '../../../auth/presentation/widgets/password_recovery_issue_dialog.dart';
import '../../../event/presentation/providers/event_providers.dart';
import '../providers/role_providers.dart';
import '../widgets/assign_role_bottom_sheet.dart';
import '../widgets/audit_log_tab.dart';
import '../widgets/branch_roles_tab.dart';
import '../widgets/event_roles_tab.dart';

import '../../../../core/l10n/app_translator.dart';

class RoleManagementScreen extends ConsumerStatefulWidget {
  const RoleManagementScreen({super.key});

  @override
  ConsumerState<RoleManagementScreen> createState() =>
      _RoleManagementScreenState();
}

class _RoleManagementScreenState extends ConsumerState<RoleManagementScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(roleManagementProvider.notifier).loadData();
      ref.read(eventListProvider.notifier).loadEvents();
    });
  }

  void _openAssignBottomSheet() {
    showAdaptiveSheetOrDialog(
      context: context,
      maxDesktopWidth: 600,
      builder: (_) => const AssignRoleBottomSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final roleState = ref.watch(roleManagementProvider);
    final eventState = ref.watch(eventListProvider);
    final session = ref.watch(dualRbacSessionProvider);
    final inShell = HeritageShellScope.isInside(context);
    final isNarrow = MediaQuery.sizeOf(context).width < 420;

    final branchCount = roleState.branchCount;
    final totalPersonnelCount = eventState.events.fold<int>(
      0,
      (sum, e) => sum + e.personnel.length,
    );
    final auditCount = roleState.auditLogs.length;

    return Scaffold(
      backgroundColor: HeritageShellScope.scaffoldBackgroundColor(context),
      body: SafeArea(
        top: !inShell,
        bottom: !inShell,
        child: Column(
          children: [
            // In-body Sơn Mài Header & Segmented Switcher (no Double AppBar inside Shell)
            Container(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                border: Border(bottom: BorderSide(color: AppColors.border)),
              ),
              padding: EdgeInsets.fromLTRB(
                isNarrow ? 12 : 20,
                inShell ? 12 : 10,
                isNarrow ? 12 : 20,
                10,
              ),
              child: Center(
                heightFactor: 1.0,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: AppColors.primary,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              border: Border.all(
                                color: AppColors.gold,
                                width: 1,
                              ),
                            ),
                            child: const Icon(
                              Icons.admin_panel_settings,
                              color: AppColors.goldBright,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  appTr('BAN QUẢN LÝ DÒNG HỌ'),
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: AppTypography.sans,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.6,
                                    color: AppColors.goldText,
                                  ),
                                ),
                                Text(
                                  appTr('Phân quyền & vai trò'),
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontFamily: AppTypography.serif,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (session.isAdmin || session.isClanHead)
                            IconButton(
                              tooltip: appTr('Cấp mã khôi phục mật khẩu'),
                              icon: const Icon(
                                Icons.key_outlined,
                                color: AppColors.primary,
                              ),
                              onPressed: () => showDialog<void>(
                                context: context,
                                builder: (_) =>
                                    const PasswordRecoveryIssueDialog(),
                              ),
                            ),
                          IconButton(
                            tooltip: appTr('Tải lại dữ liệu'),
                            icon: const Icon(
                              Icons.refresh,
                              size: 20,
                              color: AppColors.inkSecondary,
                            ),
                            onPressed: () {
                              ref
                                  .read(roleManagementProvider.notifier)
                                  .loadData();
                              ref.read(eventListProvider.notifier).loadEvents();
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Center(
                        heightFactor: 1.0,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 640),
                          child: Container(
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceSubtle,
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _buildSegmentTab(
                                    tab: RoleManagementTab.branches,
                                    label: appTr('Trưởng Chi'),
                                    count: branchCount,
                                    icon: Icons.account_tree_outlined,
                                    currentTab: roleState.selectedTab,
                                    isNarrow: isNarrow,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: _buildSegmentTab(
                                    tab: RoleManagementTab.events,
                                    label: appTr('BTC Sự Kiện'),
                                    count: totalPersonnelCount,
                                    icon: Icons.festival_outlined,
                                    currentTab: roleState.selectedTab,
                                    isNarrow: isNarrow,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: _buildSegmentTab(
                                    tab: RoleManagementTab.audit,
                                    label: appTr('Nhật Ký'),
                                    count: auditCount,
                                    icon: Icons.receipt_long_outlined,
                                    currentTab: roleState.selectedTab,
                                    isNarrow: isNarrow,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Inline error banner (#273)
            if (roleState.errorMessage != null &&
                roleState.errorMessage!.isNotEmpty)
              Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(
                  horizontal: isNarrow ? 12 : 20,
                  vertical: 10,
                ),
                color: AppColors.dangerSoft,
                child: Center(
                  heightFactor: 1.0,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1200),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: AppColors.danger,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            roleState.errorMessage!,
                            style: const TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 12.5,
                              color: AppColors.danger,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            ref
                                .read(roleManagementProvider.notifier)
                                .loadData();
                            ref.read(eventListProvider.notifier).loadEvents();
                          },
                          icon: const Icon(Icons.refresh, size: 16),
                          label: Text(appTr('Thử lại')),
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.danger,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            // Tab body
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () async {
                  await ref.read(roleManagementProvider.notifier).loadData();
                  await ref.read(eventListProvider.notifier).loadEvents();
                },
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: _buildTabContent(roleState.selectedTab),
                ),
              ),
            ),

            // Pinned Action Strip (avoids stacking a second BottomNavigationBar inside Shell)
            Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                horizontal: isNarrow ? 12 : 20,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: const Border(top: BorderSide(color: AppColors.border)),
                boxShadow: AppShadows.cardShadow,
              ),
              child: Center(
                heightFactor: 1.0,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1200),
                  child: SizedBox(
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
                            SizedBox(
                              width: 8,
                              height: 8,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: AppColors.emerald,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                            SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                appTr(
                                  'Phân quyền chặt chẽ • Tự động lưu lịch sử',
                                ),
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: AppTypography.sans,
                                  fontSize: 11.5,
                                  color: AppColors.inkSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        ElevatedButton.icon(
                          onPressed: _openAssignBottomSheet,
                          icon: const Icon(Icons.person_add, size: 16),
                          label: Text(appTr('Chỉ Định Quyền Mới')),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            textStyle: const TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                            elevation: 1,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSegmentTab({
    required RoleManagementTab tab,
    required String label,
    required int count,
    required IconData icon,
    required RoleManagementTab currentTab,
    required bool isNarrow,
  }) {
    final isSelected = tab == currentTab;
    return InkWell(
      onTap: () => ref.read(roleManagementProvider.notifier).switchTab(tab),
      borderRadius: BorderRadius.circular(9),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: EdgeInsets.symmetric(
          horizontal: isNarrow ? 4 : 8,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          boxShadow: isSelected ? AppShadows.cardShadow : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 14,
              color: isSelected ? AppColors.primary : AppColors.inkSecondary,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppTypography.sans,
                  fontSize: isNarrow ? 11 : 11.5,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.inkSecondary,
                ),
              ),
            ),
            if (count > 0) ...[
              const SizedBox(width: 3),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primarySoft : AppColors.border,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$count',
                  style: AppTypography.mono(
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                    color: isSelected
                        ? AppColors.primary
                        : AppColors.inkSecondary,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildTabContent(RoleManagementTab tab) {
    switch (tab) {
      case RoleManagementTab.branches:
        return const BranchRolesTab(key: ValueKey('branches'));
      case RoleManagementTab.events:
        return const EventRolesTab(key: ValueKey('events'));
      case RoleManagementTab.audit:
        return const AuditLogTab(key: ValueKey('audit'));
    }
  }
}
