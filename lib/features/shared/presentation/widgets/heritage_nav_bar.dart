import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_translator.dart';
import '../../../../core/security/rbac_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/heritage_shell_scope.dart';
import '../../../auth/presentation/providers/auth_state_provider.dart';
import '../../../event/presentation/providers/event_providers.dart';
import '../../../notification/presentation/providers/notification_providers.dart';
import '../../../notification/presentation/widgets/notification_center_dialog.dart';

/// Item trong thanh điều hướng chuẩn Di Sản & Gia Tộc
class HeritageNavItem {
  final String label;
  final String shortLabel;
  final String route;
  final IconData icon;
  final IconData activeIcon;

  const HeritageNavItem({
    required this.label,
    required this.shortLabel,
    required this.route,
    required this.icon,
    required this.activeIcon,
  });
}

/// Danh sách 5 phân hệ điều hướng cốt lõi cho Mobile Bottom Bar & chế độ standalone
const List<HeritageNavItem> kHeritageNavItems = [
  HeritageNavItem(
    label: 'Tiếp nhận đóng góp',
    shortLabel: 'Thu quỹ',
    route: '/contributions',
    icon: Icons.receipt_long_outlined,
    activeIcon: Icons.receipt_long,
  ),
  HeritageNavItem(
    label: 'Tài sản chung',
    shortLabel: 'Tài sản',
    route: '/clan-assets',
    icon: Icons.inventory_2_outlined,
    activeIcon: Icons.inventory_2,
  ),
  HeritageNavItem(
    label: 'Sự kiện dòng họ',
    shortLabel: 'Sự kiện',
    route: '/events',
    icon: Icons.celebration_outlined,
    activeIcon: Icons.celebration,
  ),
  HeritageNavItem(
    label: 'Cây gia phả',
    shortLabel: 'Gia phả',
    route: '/home',
    icon: Icons.account_tree_outlined,
    activeIcon: Icons.account_tree,
  ),
  HeritageNavItem(
    label: 'Cấp mã mời',
    shortLabel: 'Mã mời',
    route: '/clan-invites',
    icon: Icons.qr_code_2_outlined,
    activeIcon: Icons.qr_code_2,
  ),
];

bool _hasEventContributionDeskRole(DualRbacSession session, WidgetRef ref) {
  if (session.memberId.isEmpty) return false;
  return ref
      .watch(eventListProvider)
      .events
      .any(
        (event) => event.personnel.any(
          (p) =>
              p.memberId == session.memberId &&
              (p.roleEnum == EventContextualRole.eventTreasurer ||
                  p.roleEnum == EventContextualRole.headOfOrganizer),
        ),
      );
}

bool _hasEventTreasurerRole(DualRbacSession session, WidgetRef ref) {
  if (session.memberId.isEmpty) return false;
  return ref
      .watch(eventListProvider)
      .events
      .any(
        (event) => event.personnel.any(
          (p) =>
              p.memberId == session.memberId &&
              p.roleEnum == EventContextualRole.eventTreasurer,
        ),
      );
}

bool _hasEventOverdueAdvanceRole(DualRbacSession session, WidgetRef ref) {
  if (session.memberId.isEmpty) return false;
  return ref
      .watch(eventListProvider)
      .events
      .any(
        (event) => event.personnel.any(
          (p) =>
              p.memberId == session.memberId &&
              (p.roleEnum == EventContextualRole.eventTreasurer ||
                  p.roleEnum == EventContextualRole.headOfOrganizer ||
                  p.roleEnum == EventContextualRole.organizerMember),
        ),
      );
}

/// Trả về 5 mục điều hướng chính phù hợp theo quyền của tài khoản hiện tại.
List<HeritageNavItem> resolveHeritageNavItems(
  DualRbacSession session, {
  bool hasEventContributionRole = false,
}) {
  final canReceive =
      session.canAccessContributionDesk || hasEventContributionRole;
  return [
    if (canReceive)
      kHeritageNavItems[0]
    else
      const HeritageNavItem(
        label: 'Lịch sử đóng góp',
        shortLabel: 'Lịch sử',
        route: '/contributions/my-history',
        icon: Icons.history_edu_outlined,
        activeIcon: Icons.history_edu,
      ),
    kHeritageNavItems[1],
    kHeritageNavItems[2],
    kHeritageNavItems[3],
    if (session.canManageInvitations)
      kHeritageNavItems[4]
    else
      const HeritageNavItem(
        label: 'Đóng góp VietQR',
        shortLabel: 'Đóng góp',
        route: '/contributions/online',
        icon: Icons.qr_code_scanner_outlined,
        activeIcon: Icons.qr_code_scanner,
      ),
  ];
}

/// Ánh xạ route sang tiêu đề ngắn gọn trên Top Bar của [HeritageAppShell].
String resolveHeritageRouteTitle(String route) {
  if (route == '/home') return 'Cây gia phả trực quan';
  if (route.startsWith('/members/import')) return 'Nhập thành viên hàng loạt';
  if (route.startsWith('/members/')) return 'Hồ sơ thành viên';
  if (route.startsWith('/branches/root/edit') ||
      route.startsWith('/genealogy/root/edit')) {
    return 'Chỉnh sửa chi gốc';
  }
  if (route == '/events') return 'Sự kiện dòng họ';
  if (route.contains('/tasks')) return 'Công việc chuẩn bị sự kiện';
  if (route.contains('/logistics')) return 'Tổng quan hậu cần sự kiện';
  if (route.contains('/budget')) return 'Ngân sách sự kiện';
  if (route.contains('/settlements')) return 'Kiểm tra & quyết toán';
  if (route.contains('/lock') || route.contains('/close')) {
    return 'Kiểm tra & khóa sổ sự kiện';
  }
  if (route.contains('/transparency-report') || route.endsWith('/report')) {
    return 'Báo cáo thu chi minh bạch';
  }
  if (route.startsWith('/reports/transparency')) {
    return 'Báo cáo thu chi minh bạch';
  }
  if (route.startsWith('/reports/genealogy')) {
    return 'Báo cáo cây gia phả';
  }
  if (route.startsWith('/reports/members')) {
    return 'Báo cáo danh sách thành viên';
  }
  if (route.startsWith('/reports/task-progress')) {
    return 'Báo cáo tiến độ công việc';
  }
  if (route.startsWith('/death-anniversaries')) {
    return 'Lịch ngày giỗ âm lịch';
  }
  if (route.startsWith('/reports/attendance')) {
    return 'Báo cáo đăng ký tham dự';
  }
  if (route.contains('/contributions-report') ||
      route.startsWith('/reports/contributions-list')) {
    return 'Bảng kê đóng góp';
  }
  if (route.contains('/branch-contributions') ||
      route.startsWith('/reports/branch-contributions')) {
    return 'Đóng góp theo chi';
  }
  if (route.contains('/financial-vouchers') ||
      route.startsWith('/reports/financial-vouchers')) {
    return 'Chứng từ tài chính sự kiện';
  }
  if (route.startsWith('/reports/annual-fund-flow')) {
    return 'Thu chi quỹ qua các năm';
  }
  if (route == '/reports' || route.startsWith('/reports/')) {
    return 'Báo cáo';
  }
  if (route.startsWith('/finance/ledger/annual-audit')) {
    return 'Kiểm kê quỹ hằng năm';
  }
  if (route.startsWith('/finance/ledger/propose-adjustment')) {
    return 'Đề xuất điều chỉnh sổ quỹ';
  }
  if (route.startsWith('/finance/ledger/review-adjustments')) {
    return 'Duyệt điều chỉnh sổ quỹ';
  }
  if (route.startsWith('/finance/ledger')) {
    return 'Sổ quỹ chung';
  }
  if (route.startsWith('/finance/disbursements/propose')) {
    return 'Đề xuất chi quỹ chung';
  }
  if (route.startsWith('/finance/disbursements/review')) {
    return 'Ký duyệt chi quỹ chung';
  }
  if (route.contains('overdue')) return 'Tạm ứng quá hạn';
  if (route.startsWith('/contributions/online') ||
      route.startsWith('/online-contributions')) {
    return 'Đóng góp trực tuyến VietQR';
  }
  if (route.startsWith('/contributions/reconcile') ||
      route.startsWith('/bank-reconciliation')) {
    return 'Đối soát chuyển khoản';
  }
  if (route.startsWith('/contributions/my-history') ||
      route.startsWith('/my-contributions')) {
    return 'Lịch sử đóng góp cá nhân';
  }
  if (route.startsWith('/contributions')) return 'Tiếp nhận đóng góp';
  if (route.startsWith('/clan-assets')) return 'Tài sản chung';
  if (route.startsWith('/clan-invites')) return 'Cấp mã mời gia phả';
  if (route.startsWith('/join-requests')) return 'Quản lý đơn gia nhập';
  if (route.startsWith('/roles')) return 'Phân quyền & vai trò';
  if (route.startsWith('/notifications')) return 'Trung tâm thông báo';
  if (route.startsWith('/audit-logs')) return 'Nhật Ký Thao Tác';
  if (route.startsWith('/admin/dashboard')) return 'Tổng quan hệ thống';
  if (route.startsWith('/admin/clans')) return 'Quản lý dòng họ';
  if (route.startsWith('/admin/accounts')) return 'Quản lý tài khoản';
  if (route.startsWith('/admin/backups')) return 'Sao lưu & khôi phục dữ liệu';
  if (route.startsWith('/clan-info') ||
      route.startsWith('/clan-settings') ||
      route.startsWith('/clan-profile')) {
    return 'Thông tin dòng họ & ngân hàng';
  }
  if (route.startsWith('/privacy-settings'))
    return appTr('Quyền riêng tư cá nhân');
  if (route.startsWith('/settings')) return appTr('Cài đặt');
  if (route.startsWith('/profile')) return appTr('Hồ sơ cá nhân');
  return appTr('Dòng họ Việt Nam');
}

/// Thanh Navbar điều hướng phía trên chuẩn Sơn Mài & Hoàng Kim.
/// Khi [shellTopBarMode] = true (trong [HeritageAppShell]), hiển thị dạng Top Bar
/// gọn 60px kèm breadcrumb (Desktop) hoặc nút mở Drawer + tiêu đề (Mobile).
class HeritageNavBar extends ConsumerWidget implements PreferredSizeWidget {
  final String currentRoute;
  final String? customTitle;
  final bool shellTopBarMode;

  const HeritageNavBar({
    super.key,
    required this.currentRoute,
    this.customTitle,
    this.shellTopBarMode = false,
  });

  @override
  Size get preferredSize => Size.fromHeight(shellTopBarMode ? 60 : 68);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(dualRbacSessionProvider);
    final authState = ref.watch(authStateProvider);
    final notifState = ref.watch(notificationListProvider);
    final unreadSummary = notifState.unreadSummary;
    final navItems = resolveHeritageNavItems(
      session,
      hasEventContributionRole: _hasEventContributionDeskRole(session, ref),
    );
    final canProposeDisbursement =
        session.canProposeCommonFundDisbursement ||
        _hasEventTreasurerRole(session, ref);
    final canAccessOverdueAdvances =
        session.canAccessOverdueAdvancesMenu ||
        _hasEventOverdueAdvanceRole(session, ref);

    final l10n = context.l10n;
    final fullName = authState.user?.fullName.isNotEmpty == true
        ? authState.user!.fullName
        : (session.fullName.isNotEmpty
              ? session.fullName
              : (authState.isLoading
                    ? context.tr('Đang tải...')
                    : context.tr('Thành viên')));
    final branchRole = (session.isAdmin && session.memberId.isEmpty)
        ? context.tr('Quản trị viên hệ thống')
        : (authState.user?.roles.contains('ROLE_CLAN_HEAD') == true
              ? context.tr('Trưởng Tộc • Chi Gốc')
              : (session.branchName.isNotEmpty
                    ? session.branchName
                    : (authState.isLoading
                          ? context.tr('Đang đồng bộ...')
                          : context.tr('Dòng họ Việt Nam'))));

    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth >= 900;
    final isUltraWide = screenWidth >= 1280;
    final isMediumWide = screenWidth >= 1100;
    final barHeight = shellTopBarMode ? 60.0 : 68.0;

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.25,
      child: Container(
        height: barHeight,
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(bottom: BorderSide(color: AppColors.border, width: 1)),
          boxShadow: [
            BoxShadow(
              color: Color(0x081B1715),
              blurRadius: 4,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: SafeArea(
          bottom: false,
          child: Center(
            child: Container(
              constraints: BoxConstraints(
                maxWidth: shellTopBarMode ? double.infinity : 1360,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  if (shellTopBarMode) ...[
                    if (!isWide) ...[
                      Builder(
                        builder: (scaffoldCtx) {
                          final hasDrawer =
                              Scaffold.maybeOf(scaffoldCtx)?.hasDrawer ?? false;
                          if (!hasDrawer) return const SizedBox.shrink();
                          return IconButton(
                            tooltip: context.tr('Mở danh mục chức năng'),
                            icon: const Icon(
                              Icons.menu_rounded,
                              color: AppColors.ink,
                            ),
                            onPressed: () =>
                                Scaffold.maybeOf(scaffoldCtx)?.openDrawer(),
                          );
                        },
                      ),
                    ],
                    Expanded(
                      child: _ShellTopBarTitle(
                        currentRoute: currentRoute,
                        customTitle: customTitle,
                        isWide: isWide,
                        fullName: fullName,
                        branchRole: branchRole,
                      ),
                    ),
                  ] else ...[
                    // 1. Brand Logo & Name (Standalone Mode)
                    Flexible(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: isWide ? 280 : 170,
                        ),
                        child: InkWell(
                          onTap: () => context.go('/home'),
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 6,
                              horizontal: 4,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _BrandCrestBox(size: 36),
                                const SizedBox(width: 10),
                                Flexible(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        customTitle ?? 'FamilyFund',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontFamily: AppTypography.serif,
                                          fontSize: 16.5,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.ink,
                                          letterSpacing: -0.3,
                                        ),
                                      ),
                                      if (isUltraWide)
                                        Container(
                                          margin: const EdgeInsets.only(
                                            top: 1.5,
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 1.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.surfaceSubtle,
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                            border: Border.all(
                                              color: AppColors.borderStrong,
                                              width: 0.8,
                                            ),
                                          ),
                                          child: Text(
                                            (() {
                                              final resolvedClanName =
                                                  (authState.user?.clanName
                                                          ?.trim()
                                                          .isNotEmpty ==
                                                      true)
                                                  ? authState.user!.clanName!
                                                        .trim()
                                                  : session.clanName.trim();
                                              if (resolvedClanName.isNotEmpty) {
                                                return resolvedClanName
                                                    .toUpperCase();
                                              }
                                              if (fullName.startsWith(
                                                'Nguyễn',
                                              )) {
                                                return '${l10n.navClanSubtitlePrefix} NGUYỄN ${l10n.navClanSubtitleSuffix}';
                                              }
                                              if (fullName.startsWith('Lê')) {
                                                return '${l10n.navClanSubtitlePrefix} LÊ ${l10n.navClanSubtitleSuffix}';
                                              }
                                              return l10n
                                                  .navDefaultClanSubtitle;
                                            })(),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: AppTypography.mono(
                                              fontSize: 9.0,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.primary,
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
                    ),

                    const SizedBox(width: 8),

                    // 2. Navigation items (Standalone Desktop Mode)
                    if (isWide)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.center,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: navItems.map((item) {
                                  final isActive = currentRoute == item.route;
                                  final displayLabel = isMediumWide
                                      ? context.tr(item.label)
                                      : context.tr(item.shortLabel);
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 2,
                                    ),
                                    child: InkWell(
                                      onTap: () {
                                        if (!isActive) {
                                          context.go(item.route);
                                        }
                                      },
                                      borderRadius: BorderRadius.circular(8),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isActive
                                              ? AppColors.primarySoft
                                              : Colors.transparent,
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                          border: isActive
                                              ? Border.all(
                                                  color: AppColors.primary
                                                      .withAlpha(65),
                                                  width: 1,
                                                )
                                              : null,
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              isActive
                                                  ? item.activeIcon
                                                  : item.icon,
                                              size: 15,
                                              color: isActive
                                                  ? AppColors.primary
                                                  : AppColors.inkSecondary,
                                            ),
                                            const SizedBox(width: 5),
                                            Text(
                                              displayLabel,
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: isActive
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                                color: isActive
                                                    ? AppColors.primary
                                                    : AppColors.inkSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                        ),
                      )
                    else
                      const Spacer(),
                  ],

                  const SizedBox(width: 6),

                  // 3. Notification Bell & User Profile
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Notification Bell Button (US-08 & US-39)
                      IconButton(
                        tooltip: l10n.navNotificationsTooltip,
                        icon: Badge(
                          isLabelVisible: unreadSummary.hasUnread,
                          label: Text(
                            '${unreadSummary.total}',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          backgroundColor: AppColors.danger,
                          child: const Icon(
                            Icons.notifications_outlined,
                            size: 21,
                            color: AppColors.inkSecondary,
                          ),
                        ),
                        onPressed: () => NotificationCenterDialog.show(context),
                      ),
                      const SizedBox(width: 4),

                      // User Profile & Logout Popover
                      PopupMenuButton<String>(
                        tooltip: l10n.navAccountTooltip,
                        onSelected: (val) async {
                          if (val == 'logout') {
                            await ref.read(authStateProvider.notifier).logout();
                            if (context.mounted) {
                              context.go('/login');
                            }
                          } else if (val == 'home') {
                            context.go('/home');
                          } else {
                            context.go(val);
                          }
                        },
                        itemBuilder: (context) => [
                          PopupMenuItem(
                            enabled: false,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  fullName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.ink,
                                  ),
                                ),
                                Text(
                                  branchRole,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.inkMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const PopupMenuDivider(),
                          if (!isWide) ...[
                            ...navItems.map(
                              (nav) => PopupMenuItem(
                                value: nav.route,
                                child: _NavPopupRow(
                                  icon: nav.icon,
                                  label: nav.label,
                                  isActive: currentRoute == nav.route,
                                ),
                              ),
                            ),
                            if (canProposeDisbursement ||
                                session.canReviewCommonFundDisbursement ||
                                session.canApproveLedgerAdjustment ||
                                canAccessOverdueAdvances) ...[
                              const PopupMenuDivider(),
                              if (canProposeDisbursement)
                                PopupMenuItem(
                                  value: '/finance/disbursements/propose',
                                  child: _NavPopupRow(
                                    icon: Icons.outbox_outlined,
                                    label: 'Đề xuất chi quỹ chung',
                                    isActive: currentRoute.startsWith(
                                      '/finance/disbursements/propose',
                                    ),
                                  ),
                                ),
                              if (session.canReviewCommonFundDisbursement)
                                PopupMenuItem(
                                  value: '/finance/disbursements/review',
                                  child: _NavPopupRow(
                                    icon: Icons.approval_outlined,
                                    label: 'Duyệt chi quỹ chung',
                                    isActive: currentRoute.startsWith(
                                      '/finance/disbursements/review',
                                    ),
                                  ),
                                ),
                              if (session.canApproveLedgerAdjustment)
                                PopupMenuItem(
                                  value: '/finance/ledger/review-adjustments',
                                  child: _NavPopupRow(
                                    icon: Icons.fact_check_outlined,
                                    label: 'Duyệt điều chỉnh sổ quỹ',
                                    isActive: currentRoute.startsWith(
                                      '/finance/ledger/review-adjustments',
                                    ),
                                  ),
                                ),
                              if (canAccessOverdueAdvances)
                                PopupMenuItem(
                                  value: '/finance/overdue-advances',
                                  child: _NavPopupRow(
                                    icon: Icons.assignment_late_outlined,
                                    label: 'Tạm ứng quá hạn',
                                    isActive: currentRoute.startsWith(
                                      '/finance/overdue-advances',
                                    ),
                                  ),
                                ),
                            ],
                            if (session.isAdmin) ...[
                              const PopupMenuDivider(),
                              PopupMenuItem(
                                value: '/admin/dashboard',
                                child: _NavPopupRow(
                                  icon: Icons.dashboard_outlined,
                                  label: 'Tổng quan hệ thống',
                                  isActive: currentRoute == '/admin/dashboard',
                                ),
                              ),
                              PopupMenuItem(
                                value: '/admin/clans',
                                child: _NavPopupRow(
                                  icon: Icons.assured_workload_outlined,
                                  label: 'Quản Lý Dòng Họ',
                                  isActive: currentRoute == '/admin/clans',
                                ),
                              ),
                              PopupMenuItem(
                                value: '/admin/accounts',
                                child: _NavPopupRow(
                                  icon: Icons.manage_accounts_outlined,
                                  label: 'Quản lý tài khoản',
                                  isActive: currentRoute == '/admin/accounts',
                                ),
                              ),
                              PopupMenuItem(
                                value: '/admin/backups',
                                child: _NavPopupRow(
                                  icon: Icons.backup_outlined,
                                  label: 'Sao lưu dữ liệu',
                                  isActive: currentRoute == '/admin/backups',
                                ),
                              ),
                            ],
                            const PopupMenuDivider(),
                            PopupMenuItem(
                              value: '/clan-info',
                              child: _NavPopupRow(
                                icon: Icons.assured_workload_outlined,
                                label: 'Thông tin dòng họ & ngân hàng',
                                isActive: currentRoute == '/clan-info',
                              ),
                            ),
                          ] else
                            PopupMenuItem(
                              value: '/clan-info',
                              child: _NavPopupRow(
                                icon: Icons.assured_workload_outlined,
                                label: 'Thông Tin Dòng Họ',
                                isActive: currentRoute == '/clan-info',
                              ),
                            ),
                          PopupMenuItem(
                            value: '/profile',
                            child: _NavPopupRow(
                              icon: Icons.person_outline,
                              label: 'Hồ sơ cá nhân',
                              isActive: currentRoute == '/profile',
                            ),
                          ),
                          PopupMenuItem(
                            value: '/privacy-settings',
                            child: _NavPopupRow(
                              icon: Icons.shield_outlined,
                              label: l10n.navPrivacySettingsFull,
                              isActive: currentRoute == '/privacy-settings',
                            ),
                          ),
                          PopupMenuItem(
                            value: '/settings',
                            child: _NavPopupRow(
                              icon: Icons.settings_outlined,
                              label: l10n.navSettings,
                              isActive: currentRoute == '/settings',
                            ),
                          ),
                          if (!shellTopBarMode && session.canManageRoles)
                            PopupMenuItem(
                              value: '/roles',
                              child: _NavPopupRow(
                                icon: Icons.admin_panel_settings_outlined,
                                label: 'Phân Quyền Vai Trò',
                                isActive: currentRoute == '/roles',
                              ),
                            ),
                          if (!shellTopBarMode && session.canViewAuditLogs)
                            PopupMenuItem(
                              value: '/audit-logs',
                              child: _NavPopupRow(
                                icon: Icons.history_edu_outlined,
                                label: 'Lịch sử thao tác',
                                isActive: currentRoute == '/audit-logs',
                              ),
                            ),
                          const PopupMenuDivider(),
                          PopupMenuItem(
                            value: 'logout',
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.logout,
                                  size: 18,
                                  color: AppColors.danger,
                                ),
                                const SizedBox(width: 10),
                                Flexible(
                                  child: Text(
                                    l10n.navLogout,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.danger,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isWide && screenWidth >= 1060) ...[
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    fullName,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.ink,
                                    ),
                                  ),
                                  if (isUltraWide)
                                    Text(
                                      branchRole,
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.inkMuted,
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(width: 8),
                            ],
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: AppColors.goldBright,
                                  width: 1.4,
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  () {
                                    final trimmed = fullName.trim();
                                    if (trimmed.isEmpty) return 'T';
                                    return trimmed
                                        .split(RegExp(r'\s+'))
                                        .last[0]
                                        .toUpperCase();
                                  }(),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14.5,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 3),
                            const Icon(
                              Icons.arrow_drop_down,
                              color: AppColors.inkSecondary,
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ShellTopBarTitle extends StatelessWidget {
  final String currentRoute;
  final String? customTitle;
  final bool isWide;
  final String fullName;
  final String branchRole;

  const _ShellTopBarTitle({
    required this.currentRoute,
    required this.customTitle,
    required this.isWide,
    required this.fullName,
    required this.branchRole,
  });

  @override
  Widget build(BuildContext context) {
    final pageTitle =
        customTitle ?? context.tr(resolveHeritageRouteTitle(currentRoute));

    if (isWide) {
      return Row(
        children: [
          Text(
            context.tr('Dòng họ Việt Nam'),
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.inkMuted,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              '/',
              style: TextStyle(fontSize: 12.5, color: AppColors.inkMuted),
            ),
          ),
          Expanded(
            child: Text(
              pageTitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
          ),
        ],
      );
    }

    return Row(
      children: [
        _BrandCrestBox(size: 30),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                pageTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              Text(
                branchRole,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: AppColors.inkMuted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _BrandCrestBox extends StatelessWidget {
  final double size;

  const _BrandCrestBox({required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryHover],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.goldBright, width: 1.2),
      ),
      child: Center(
        child: Icon(
          Icons.account_balance,
          color: AppColors.goldBright,
          size: size * 0.55,
        ),
      ),
    );
  }
}

class _NavPopupRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;

  const _NavPopupRow({
    required this.icon,
    required this.label,
    required this.isActive,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          size: 18,
          color: isActive ? AppColors.primary : AppColors.inkSecondary,
        ),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              color: isActive ? AppColors.primary : AppColors.ink,
            ),
          ),
        ),
      ],
    );
  }
}

/// Thanh Bottom Navigation Bar trên thiết bị di động (Mobile / Narrow Screens)
class HeritageBottomNavBar extends ConsumerWidget {
  final String currentRoute;
  final bool isShellOwner;

  const HeritageBottomNavBar({
    super.key,
    required this.currentRoute,
    this.isShellOwner = false,
  });

  static int _resolveBottomTabIndex(String route, List<HeritageNavItem> items) {
    if (route == '/contributions/online' ||
        route.startsWith('/online-contributions')) {
      final onlineIdx = items.indexWhere(
        (i) => i.route == '/contributions/online',
      );
      if (onlineIdx >= 0) return onlineIdx;
      return 0;
    }
    if (route == '/contributions/my-history' ||
        route.startsWith('/my-contributions')) {
      final historyIdx = items.indexWhere(
        (i) => i.route == '/contributions/my-history',
      );
      if (historyIdx >= 0) return historyIdx;
      return 0;
    }
    if (route == '/contributions' ||
        route.startsWith('/contributions/') ||
        route.startsWith('/bank-reconciliation') ||
        route.startsWith('/finance/')) {
      return 0;
    }
    if (route == '/clan-assets') return 1;
    if (route == '/events' || route.startsWith('/events/')) return 2;
    if (route == '/home' ||
        route.startsWith('/members/') ||
        route.startsWith('/branches/') ||
        route.startsWith('/genealogy/')) {
      return 3;
    }
    if (route == '/clan-invites') {
      return items.indexWhere((i) => i.route == '/clan-invites');
    }
    return -1;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!isShellOwner && HeritageShellScope.isInside(context)) {
      return const SizedBox.shrink();
    }

    final isMobile = MediaQuery.of(context).size.width < 860;
    if (!isMobile) return const SizedBox.shrink();

    final session = ref.watch(dualRbacSessionProvider);
    final navItems = resolveHeritageNavItems(
      session,
      hasEventContributionRole: _hasEventContributionDeskRole(session, ref),
    );
    final matchedIndex = _resolveBottomTabIndex(currentRoute, navItems);
    final hasMatchedTab = matchedIndex >= 0;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border, width: 1)),
      ),
      child: BottomNavigationBar(
        currentIndex: hasMatchedTab ? matchedIndex : 0,
        onTap: (index) {
          if (matchedIndex != index) {
            context.go(navItems[index].route);
          }
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: AppColors.surface,
        selectedItemColor: hasMatchedTab
            ? AppColors.primary
            : AppColors.inkMuted,
        unselectedItemColor: AppColors.inkMuted,
        selectedFontSize: 11.5,
        unselectedFontSize: 11.5,
        selectedLabelStyle: TextStyle(
          fontWeight: hasMatchedTab ? FontWeight.w700 : FontWeight.w500,
        ),
        elevation: 8,
        items: [
          for (int i = 0; i < navItems.length; i++)
            BottomNavigationBarItem(
              icon: Icon(
                matchedIndex == i ? navItems[i].activeIcon : navItems[i].icon,
                size: 22,
              ),
              label: context.tr(navItems[i].shortLabel),
            ),
        ],
      ),
    );
  }
}
