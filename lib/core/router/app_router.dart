import '../../features/report/presentation/routes/report_routes.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/data/models/auth_models.dart';
import '../../features/auth/presentation/providers/auth_state_provider.dart';
import '../security/rbac_models.dart';
import '../widgets/heritage_app_shell.dart';
import '../../features/auth/presentation/screens/auth_screen.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/invite_code_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/my_profile_screen.dart';
import '../../features/auth/presentation/screens/pending_approval_screen.dart';
import '../../features/auth/presentation/screens/register_creator_otp_screen.dart';
import '../../features/auth/presentation/screens/register_creator_screen.dart';
import '../../features/auth/presentation/screens/register_member_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/auth/presentation/screens/welcome_screen.dart';
import '../../features/admin/presentation/screens/admin_accounts_screen.dart';
import '../../features/admin/presentation/screens/admin_clans_screen.dart';
import '../../features/admin/presentation/screens/admin_dashboard_screen.dart';
import '../../features/audit/presentation/screens/system_audit_log_screen.dart';
import '../../features/backup/presentation/screens/backup_admin_screen.dart';
import '../../features/contribution/presentation/screens/clan_asset_inventory_screen.dart';
import '../../features/contribution/presentation/screens/receive_contribution_screen.dart';
import '../../features/contribution/presentation/screens/my_contribution_history_screen.dart';
import '../../features/contribution/presentation/screens/bank_reconciliation_screen.dart';
import '../../features/contribution/presentation/screens/online_contribution_screen.dart';
import '../../features/event/presentation/screens/death_anniversary_screen.dart';
import '../../features/event/presentation/screens/event_budget_dashboard_screen.dart';
import '../../features/event/presentation/screens/event_list_screen.dart';
import '../../features/event/presentation/screens/event_lock_screen.dart';
import '../../features/event/presentation/screens/event_logistics_dashboard_screen.dart';
import '../../features/finance/presentation/screens/annual_ledger_audit_screen.dart';
import '../../features/finance/presentation/screens/immutable_ledger_screen.dart';
import '../../features/finance/presentation/screens/overdue_advance_vouchers_screen.dart';
import '../../features/finance/presentation/screens/propose_common_fund_disbursement_screen.dart';
import '../../features/finance/presentation/screens/propose_ledger_adjustment_screen.dart';
import '../../features/finance/presentation/screens/review_common_fund_disbursement_screen.dart';
import '../../features/finance/presentation/screens/review_ledger_adjustment_screen.dart';
import '../../features/finance/presentation/screens/settlement_audit_screen.dart';
import '../../features/genealogy/presentation/screens/clan_information_screen.dart';
import '../../features/genealogy/presentation/screens/edit_root_branch_screen.dart';
import '../../features/genealogy/presentation/screens/member_import_screen.dart';
import '../../features/genealogy/presentation/screens/privacy_settings_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/invitation/presentation/screens/clan_invites_screen.dart';
import '../../features/invitation/presentation/screens/join_requests_management_screen.dart';
import '../../features/member_media/presentation/screens/member_detail_screen.dart';
import '../../features/notification/presentation/screens/notification_center_screen.dart';
import '../../features/report/presentation/screens/branch_contributions_report_screen.dart';
import '../../features/report/presentation/screens/contributions_list_report_screen.dart';
import '../../features/report/presentation/screens/event_transparency_report_screen.dart';
import '../../features/report/presentation/screens/financial_vouchers_report_screen.dart';
import '../../features/role/presentation/screens/role_management_screen.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/task/presentation/screens/event_task_list_screen.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

/// Provider xác định vị trí khởi đầu của ứng dụng (mặc định là Login Screen '/login').
final initialLocationProvider = Provider<String>((ref) => '/login');

/// Resolves global authentication and per-route RBAC redirects for GoRouter.
String? resolveAppRouteRedirect({
  required String path,
  required bool isDebugMode,
  required AuthState auth,
  required DualRbacSession session,
}) {
  if (path == '/auth') {
    return isDebugMode ? null : '/login';
  }

  const publicRoutes = <String>{
    '/',
    '/welcome',
    '/login',
    '/claim-position',
    '/join',
    '/position-link',
    '/register-creator',
    '/register-creator/verify-otp',
    '/invite-code',
    '/register-member',
    '/pending-approval',
    '/forgot-password',
  };
  final isPublicRoute = publicRoutes.contains(path);

  final hasActiveSession =
      auth.isAuthenticated ||
      session.accountId.trim().isNotEmpty ||
      session.globalRoles.isNotEmpty;

  if (!hasActiveSession) {
    return isPublicRoute ? null : '/login';
  }

  if (path == '/roles' || path == '/audit-logs') {
    return (session.isClanHead || session.isAdmin) ? null : '/home';
  }
  if (path == '/admin' || path.startsWith('/admin/')) {
    return session.isAdmin ? null : '/home';
  }
  if (path == '/clan-invites' ||
      path == '/join-requests' ||
      path == '/members/import') {
    return session.canReviewBranchJoinRequests ? null : '/home';
  }
  if (path == '/finance/ledger/annual-audit') {
    return session.canPerformAnnualLedgerAudit ? null : '/finance/ledger';
  }
  if (path == '/finance/ledger/review-adjustments') {
    return session.canApproveLedgerAdjustment ? null : '/finance/ledger';
  }
  if (path == '/finance/ledger/propose-adjustment') {
    return session.canAccessLedgerAdjustmentProposal ? null : '/finance/ledger';
  }
  if (path == '/finance/disbursements/propose') {
    return session.canProposeCommonFundDisbursement ? null : '/finance/ledger';
  }
  if (path == '/finance/disbursements/review') {
    return session.canReviewCommonFundDisbursement ? null : '/finance/ledger';
  }
  if (path == '/finance/overdue-advances') {
    return session.canAccessOverdueAdvancesMenu ? null : '/finance/ledger';
  }

  final eventRouteMatch = RegExp(
    r'^/events/([^/]+)/(logistics|lock|close|settlements|advances/overdue)$',
  ).firstMatch(path);
  if (eventRouteMatch != null) {
    final eventId = eventRouteMatch.group(1)!;
    final section = eventRouteMatch.group(2)!;
    switch (section) {
      case 'logistics':
        return session.canViewEventLogistics(eventId: eventId)
            ? null
            : '/events';
      case 'lock':
      case 'close':
        return session.canAccessEventLock(eventId: eventId) ? null : '/events';
      case 'settlements':
        return session.canAccessEventSettlements(eventId: eventId)
            ? null
            : '/events';
      case 'advances/overdue':
        return session.canViewOverdueAdvanceList(eventId: eventId)
            ? null
            : '/events';
    }
  }
  if (path == '/contributions') {
    return session.canAccessContributionDesk
        ? null
        : '/contributions/my-history';
  }
  if (path == '/contributions/reconcile' || path == '/bank-reconciliation') {
    return session.canReconcileBankContributions
        ? null
        : '/contributions/my-history';
  }
  return null;
}

class _RouterRefreshNotifier extends ChangeNotifier {
  void trigger() => notifyListeners();
}

/// Cấu hình điều hướng tập trung với GoRouter hỗ trợ cả Web URL routing và Mobile Deep Linking.
final appRouterProvider = Provider<GoRouter>((ref) {
  final initialLocation = ref.watch(initialLocationProvider);
  final refreshNotifier = _RouterRefreshNotifier();
  ref.listen<AuthState>(authStateProvider, (_, _) => refreshNotifier.trigger());
  ref.listen<DualRbacSession>(
    dualRbacSessionProvider,
    (_, _) => refreshNotifier.trigger(),
  );
  ref.onDispose(refreshNotifier.dispose);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: initialLocation,
    refreshListenable: refreshNotifier,
    redirect: (context, state) => resolveAppRouteRedirect(
      path: state.uri.path,
      isDebugMode: kDebugMode,
      auth: ref.read(authStateProvider),
      session: ref.read(dualRbacSessionProvider),
    ),
    routes: [
      // 1. Màn hình Khởi động (Splash)
      GoRoute(
        path: '/',
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),

      // 2. Màn hình Mở đầu / Chào mừng (Welcome)
      GoRoute(
        path: '/welcome',
        name: 'welcome',
        builder: (context, state) => const WelcomeScreen(),
      ),

      // 3. Màn hình Đăng Nhập (Login) & Liên kết nhanh mã vị trí (US-19)
      GoRoute(
        path: '/login',
        name: 'login',
        builder: (context, state) {
          final code =
              state.uri.queryParameters['code'] ??
              state.uri.queryParameters['inviteCode'];
          final tabStr = state.uri.queryParameters['tab'];
          final tab = tabStr != null ? int.tryParse(tabStr) : null;
          return LoginScreen(
            initialInviteCode: code,
            initialTabIndex: tab ?? (code != null ? 0 : 1),
          );
        },
      ),

      // Route nhanh cho việc nhận link vị trí / nhập mã liên kết nhanh (US-19)
      GoRoute(
        path: '/claim-position',
        name: 'claim-position',
        builder: (context, state) {
          final code =
              state.uri.queryParameters['code'] ??
              state.uri.queryParameters['inviteCode'];
          return LoginScreen(initialInviteCode: code, initialTabIndex: 0);
        },
      ),
      GoRoute(
        path: '/join',
        name: 'join',
        builder: (context, state) {
          final code =
              state.uri.queryParameters['code'] ??
              state.uri.queryParameters['inviteCode'];
          return InviteCodeScreen(initialCode: code);
        },
      ),
      GoRoute(
        path: '/position-link',
        name: 'position-link',
        builder: (context, state) {
          final code =
              state.uri.queryParameters['code'] ??
              state.uri.queryParameters['inviteCode'];
          return InviteCodeScreen(initialCode: code);
        },
      ),

      // 4. Màn hình Đăng Ký Trưởng Tộc (Register Clan Creator)
      GoRoute(
        path: '/register-creator',
        name: 'register-creator',
        builder: (context, state) => const RegisterCreatorScreen(),
      ),
      GoRoute(
        path: '/register-creator/verify-otp',
        name: 'register-creator-verify-otp',
        builder: (context, state) {
          final draft = state.extra is RegisterCreatorDraft
              ? state.extra as RegisterCreatorDraft
              : null;
          return RegisterCreatorOtpScreen(draft: draft);
        },
      ),

      // 5. Màn hình Nhập / Quét Mã Thư Mời (Invite Code Entry)
      GoRoute(
        path: '/invite-code',
        name: 'invite-code',
        builder: (context, state) {
          final code =
              state.uri.queryParameters['code'] ??
              state.uri.queryParameters['inviteCode'];
          return InviteCodeScreen(initialCode: code);
        },
      ),

      // 6. Màn hình Ghi Tên Vào Gia Phả (Register Member)
      GoRoute(
        path: '/register-member',
        name: 'register-member',
        builder: (context, state) {
          final inviteCode = state.uri.queryParameters['inviteCode'];
          return RegisterMemberScreen(initialInviteCode: inviteCode);
        },
      ),

      // 7. Màn hình Chờ Phê Duyệt (Pending Approval)
      GoRoute(
        path: '/pending-approval',
        name: 'pending-approval',
        builder: (context, state) {
          final request = state.extra is JoinRequestResponseDto
              ? state.extra as JoinRequestResponseDto
              : null;
          return PendingApprovalScreen(joinRequest: request);
        },
      ),

      // 8. Màn hình Quên Mật Khẩu (Forgot Password)
      GoRoute(
        path: '/forgot-password',
        name: 'forgot-password',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),

      // Màn hình Giả lập & Kiểm tra Phân quyền Dual-RBAC
      GoRoute(
        path: '/auth',
        name: 'auth',
        builder: (context, state) => const AuthScreen(),
      ),

      // Khung điều hướng thích ứng (Sidebar Sơn Mài trên Desktop / Drawer + Bottom Bar trên Mobile)
      ShellRoute(
        navigatorKey: _shellNavigatorKey,
        builder: (context, state, child) =>
            HeritageAppShell(location: state.uri.path, child: child),
        routes: [
          // Match the import URL before treating its last segment as a member ID.
          GoRoute(
            path: '/members/import',
            name: 'members-import',
            builder: (context, state) => const MemberImportScreen(),
          ),
          GoRoute(
            path: '/members/:memberId',
            name: 'member-detail',
            builder: (context, state) =>
                MemberDetailScreen(memberId: state.pathParameters['memberId']!),
          ),

          // Màn hình Chính sau khi Đăng Nhập Thành Công (Cây Phả Hệ)
          GoRoute(
            path: '/home',
            name: 'home',
            builder: (context, state) => const HomeScreen(),
          ),

          // 9. Biểu mẫu chỉnh sửa thông tin Nhánh Gốc (Task #16)
          GoRoute(
            path: '/branches/root/edit',
            name: 'edit-root-branch',
            builder: (context, state) => const EditRootBranchScreen(),
            redirect: (context, state) {
              final auth = ref.read(authStateProvider);
              final session = ref.read(dualRbacSessionProvider);
              final isClanHead =
                  session.isClanHead ||
                  session.isAdmin ||
                  auth.user?.roles.contains('ROLE_CLAN_HEAD') == true ||
                  auth.user?.roles.contains('ROLE_ADMIN') == true;
              if (!isClanHead) {
                return '/home';
              }
              return null;
            },
          ),
          GoRoute(
            path: '/genealogy/root/edit',
            name: 'edit-root-branch-alt',
            builder: (context, state) => const EditRootBranchScreen(),
            redirect: (context, state) {
              final auth = ref.read(authStateProvider);
              final session = ref.read(dualRbacSessionProvider);
              final isClanHead =
                  session.isClanHead ||
                  session.isAdmin ||
                  auth.user?.roles.contains('ROLE_CLAN_HEAD') == true ||
                  auth.user?.roles.contains('ROLE_ADMIN') == true;
              if (!isClanHead) {
                return '/home';
              }
              return null;
            },
          ),

          // 10. Phân hệ Quản lý & Khởi tạo Sự Kiện Dòng Họ (US-21 & US-22)
          GoRoute(
            path: '/death-anniversaries',
            name: 'death-anniversaries',
            builder: (context, state) => const DeathAnniversaryScreen(),
          ),
          GoRoute(
            path: '/events',
            name: 'events',
            builder: (context, state) => const EventListScreen(),
            routes: [
              // 10.1. Phân hệ Quản lý Công việc & Phân công Chuẩn bị Sự Kiện (US-07)
              GoRoute(
                path: ':eventId/tasks',
                name: 'event-tasks',
                builder: (context, state) {
                  final eventId = state.pathParameters['eventId'] ?? '';
                  return EventTaskListScreen(eventId: eventId);
                },
              ),
              // 10.2. Dashboard Hậu Cần Sự Kiện cho BTC (US-42)
              GoRoute(
                path: ':eventId/logistics',
                name: 'event-logistics',
                builder: (context, state) {
                  final eventId = state.pathParameters['eventId'] ?? '';
                  return EventLogisticsDashboardScreen(eventId: eventId);
                },
              ),
              // 10.3. Bảng Điều Khiển Ngân Sách Sự Kiện (US-37)
              GoRoute(
                path: ':eventId/budget',
                name: 'event-budget',
                builder: (context, state) {
                  final eventId = state.pathParameters['eventId'] ?? '';
                  return EventBudgetDashboardScreen(eventId: eventId);
                },
              ),
              // 10.4. Theo Dõi Tạm Ứng Quá Hạn Nộp Chứng Từ (US-48)
              GoRoute(
                path: ':eventId/advances/overdue',
                name: 'event-overdue-advances',
                builder: (context, state) {
                  final eventId = state.pathParameters['eventId'] ?? '';
                  final eventName = state.uri.queryParameters['eventName'];
                  return OverdueAdvanceVouchersScreen(
                    eventId: eventId,
                    eventName: eventName,
                  );
                },
              ),
              // 10.5. Đối Soát & Quyết Toán Chi Tiêu Sự Kiện (US-12, US-54, US-55, US-56)
              GoRoute(
                path: ':eventId/settlements',
                name: 'event-settlements',
                builder: (context, state) {
                  final eventId = state.pathParameters['eventId'] ?? '';
                  final eventName = state.uri.queryParameters['eventName'];
                  return SettlementAuditScreen(
                    eventId: eventId,
                    eventName: eventName,
                  );
                },
              ),
              // 10.6. Thẩm Định Điều Kiện & Khóa Sổ Sự Kiện (US-13, US-57, US-58)
              GoRoute(
                path: ':eventId/lock',
                name: 'event-lock',
                builder: (context, state) {
                  final eventId = state.pathParameters['eventId'] ?? '';
                  return EventLockScreen(eventId: eventId);
                },
              ),
              GoRoute(
                path: ':eventId/close',
                name: 'event-close',
                builder: (context, state) {
                  final eventId = state.pathParameters['eventId'] ?? '';
                  return EventLockScreen(eventId: eventId);
                },
              ),
              // 10.7. Báo Cáo Thu Chi Minh Bạch Sau Sự Kiện (US-14 - Read-Only)
              GoRoute(
                path: ':eventId/transparency-report',
                name: 'event-transparency-report',
                builder: (context, state) {
                  final eventId = state.pathParameters['eventId'] ?? '';
                  return EventTransparencyReportScreen(eventId: eventId);
                },
              ),
              GoRoute(
                path: ':eventId/report',
                name: 'event-report',
                builder: (context, state) {
                  final eventId = state.pathParameters['eventId'] ?? '';
                  return EventTransparencyReportScreen(eventId: eventId);
                },
              ),
              // 10.8. Báo cáo Danh sách Đóng góp Sự kiện / Bảng kê công đức (US-68)
              GoRoute(
                path: ':eventId/contributions-report',
                name: 'event-contributions-report',
                builder: (context, state) {
                  final eventId = state.pathParameters['eventId'] ?? '';
                  final branchId = state.uri.queryParameters['branchId'];
                  return ContributionsListReportScreen(
                    initialEventId: eventId,
                    initialBranchId: branchId,
                  );
                },
              ),
              // 10.9. Báo cáo Đóng góp theo Nhánh Gia đình (US-69)
              GoRoute(
                path: ':eventId/branch-contributions',
                name: 'event-branch-contributions-report',
                builder: (context, state) {
                  final eventId = state.pathParameters['eventId'] ?? '';
                  final year = int.tryParse(
                    state.uri.queryParameters['year'] ?? '',
                  );
                  final branchId = state.uri.queryParameters['branchId'];
                  return BranchContributionsReportScreen(
                    initialEventId: eventId,
                    initialYear: year,
                    initialBranchId: branchId,
                  );
                },
              ),
              // 10.10. Báo cáo Chứng từ Tài chính Sự kiện (US-70)
              GoRoute(
                path: ':eventId/financial-vouchers',
                name: 'event-financial-vouchers-report',
                builder: (context, state) {
                  final eventId = state.pathParameters['eventId'] ?? '';
                  final voucherType = state.uri.queryParameters['voucherType'];
                  return FinancialVouchersReportScreen(
                    initialEventId: eventId,
                    initialVoucherType: voucherType,
                  );
                },
              ),
            ],
          ),

          ...buildReportRoutes(),

          // Route theo dõi tạm ứng quá hạn tổng hợp toàn dòng họ (US-48)
          GoRoute(
            path: '/finance/overdue-advances',
            name: 'finance-overdue-advances',
            builder: (context, state) {
              final eventId = state.uri.queryParameters['eventId'];
              final eventName = state.uri.queryParameters['eventName'];
              return OverdueAdvanceVouchersScreen(
                eventId: eventId,
                eventName: eventName,
              );
            },
          ),

          // Route Sổ Cái Quỹ Chung Bất Biến & Kiểm Toán SHA-256 (US-61 / US-62)
          GoRoute(
            path: '/finance/ledger',
            name: 'immutable-ledger',
            builder: (context, state) {
              final transactionId = state.uri.queryParameters['transactionId'];
              return ImmutableLedgerScreen(initialTransactionId: transactionId);
            },
          ),

          // Route Biên Bản Kiểm Kê Quỹ Hằng Năm (AnnualAuditUI)
          GoRoute(
            path: '/finance/ledger/annual-audit',
            name: 'annual-ledger-audit',
            builder: (context, state) {
              final rawYear = state.uri.queryParameters['year'];
              final parsedYear = rawYear != null
                  ? int.tryParse(rawYear.trim())
                  : null;
              return AnnualLedgerAuditScreen(initialYear: parsedYear);
            },
          ),

          // Route Lập Đề Xuất Bù Trừ Sổ Cái Quỹ Chung (US-15)
          GoRoute(
            path: '/finance/ledger/propose-adjustment',
            name: 'propose-ledger-adjustment',
            builder: (context, state) {
              final transactionId = state.uri.queryParameters['transactionId'];
              return ProposeLedgerAdjustmentScreen(
                initialTransactionId: transactionId,
              );
            },
          ),

          // Route Duyệt Đề Xuất Bù Trừ Sổ Cái cho Trưởng tộc (US-59)
          GoRoute(
            path: '/finance/ledger/review-adjustments',
            name: 'review-ledger-adjustments',
            builder: (context, state) {
              final requestId = state.uri.queryParameters['requestId'];
              return ReviewLedgerAdjustmentScreen(initialRequestId: requestId);
            },
          ),

          // Route Đề Xuất Chi Quỹ Chung Cho Việc Lớn (US-60)
          GoRoute(
            path: '/finance/disbursements/propose',
            name: 'propose-common-fund-disbursement',
            builder: (context, state) =>
                const ProposeCommonFundDisbursementScreen(),
          ),

          // Route Trưởng Tộc Ký Duyệt Chi Quỹ Chung Kèm Xác Thực Mật Khẩu (US-60)
          GoRoute(
            path: '/finance/disbursements/review',
            name: 'review-common-fund-disbursements',
            builder: (context, state) {
              final requestId = state.uri.queryParameters['requestId'];
              return ReviewCommonFundDisbursementScreen(
                initialRequestId: requestId,
              );
            },
          ),

          // 11. Phân hệ Quản lý Phân Quyền & Chức Sự Tác Nghiệp (US-03)
          GoRoute(
            path: '/roles',
            name: 'roles',
            builder: (context, state) => const RoleManagementScreen(),
          ),

          // 12. Bàn Tiếp Nhận Đóng Góp & Sổ Cái Thu Chi (Task #71)
          GoRoute(
            path: '/contributions',
            name: 'contributions',
            builder: (context, state) => const ReceiveContributionScreen(),
            routes: [
              // US-49 Task #175: Mục 'Đóng góp của tôi'
              GoRoute(
                path: 'my-history',
                name: 'my-contribution-history',
                builder: (context, state) =>
                    const MyContributionHistoryScreen(),
              ),
              // US-50 Task #178: Màn hình Đối soát Chuyển khoản cho Thủ quỹ
              GoRoute(
                path: 'reconcile',
                name: 'bank-reconciliation',
                builder: (context, state) {
                  final eventId = state.uri.queryParameters['eventId'];
                  return BankReconciliationScreen(eventId: eventId);
                },
              ),
              // US-53 Task #187: Giao diện 'Đóng góp trực tuyến' cho con cháu ở xa
              GoRoute(
                path: 'online',
                name: 'online-contribution',
                builder: (context, state) {
                  final eventId = state.uri.queryParameters['eventId'];
                  return OnlineContributionScreen(initialEventId: eventId);
                },
              ),
            ],
          ),

          // Bug #8 Route Aliases: Cho phép truy cập trực tiếp các URL độc lập
          GoRoute(
            path: '/online-contributions',
            name: 'online-contributions-alias',
            builder: (context, state) {
              final eventId = state.uri.queryParameters['eventId'];
              return OnlineContributionScreen(initialEventId: eventId);
            },
          ),
          GoRoute(
            path: '/my-contributions',
            name: 'my-contributions-alias',
            builder: (context, state) => const MyContributionHistoryScreen(),
          ),
          GoRoute(
            path: '/bank-reconciliation',
            name: 'bank-reconciliation-alias',
            builder: (context, state) {
              final eventId = state.uri.queryParameters['eventId'];
              return BankReconciliationScreen(eventId: eventId);
            },
          ),

          // 13. Kho Hiện Vật & Bảo Vật Từ Đường (Task #74)
          GoRoute(
            path: '/clan-assets',
            name: 'clan-assets',
            builder: (context, state) => const ClanAssetInventoryScreen(),
          ),

          // 14. Phân hệ Cấp Mã Mời & Khởi Tạo Hồ Sơ Gia Phả (US-18)
          GoRoute(
            path: '/clan-invites',
            name: 'clan-invites',
            builder: (context, state) {
              final branchId = state.uri.queryParameters['branchId'];
              return ClanInvitesScreen(initialBranchId: branchId);
            },
          ),

          // 15. Nhật Ký Thao Tác Hệ Thống & So Sánh Diff (Audit Log Viewer)
          GoRoute(
            path: '/audit-logs',
            name: 'audit-logs',
            builder: (context, state) => const SystemAuditLogScreen(),
          ),

          // 15b. Cổng Quản Trị Hệ Thống Toàn Cục (S4-06) & Sao Lưu CSDL (US-74)
          GoRoute(
            path: '/admin/dashboard',
            name: 'admin-dashboard',
            builder: (context, state) => const AdminDashboardScreen(),
          ),
          GoRoute(
            path: '/admin/clans',
            name: 'admin-clans',
            builder: (context, state) => const AdminClansScreen(),
          ),
          GoRoute(
            path: '/admin/accounts',
            name: 'admin-accounts',
            builder: (context, state) => const AdminAccountsScreen(),
          ),
          GoRoute(
            path: '/admin/backups',
            name: 'admin-backups',
            builder: (context, state) => const BackupAdminScreen(),
          ),

          // 16. Cài đặt Quyền riêng tư Cá nhân (US-25)
          GoRoute(
            path: '/privacy-settings',
            name: 'privacy-settings',
            builder: (context, state) => const PrivacySettingsScreen(),
          ),

          // 16b. Cài đặt ứng dụng (chuyển đổi ngôn ngữ VI/EN)
          GoRoute(
            path: '/settings',
            name: 'settings',
            builder: (context, state) => const SettingsScreen(),
          ),

          // 17. Thông Tin Dòng Họ, Ngân Hàng Thụ Hưởng & Định Giá Benchmark Hiện Vật
          GoRoute(
            path: '/clan-info',
            name: 'clan-info',
            builder: (context, state) => const ClanInformationScreen(),
          ),
          GoRoute(
            path: '/clan-settings',
            name: 'clan-settings',
            builder: (context, state) => const ClanInformationScreen(),
          ),
          GoRoute(
            path: '/clan-profile',
            name: 'clan-profile',
            builder: (context, state) => const ClanInformationScreen(),
          ),

          // 17. Hồ sơ cá nhân và đổi mật khẩu (US-22)
          GoRoute(
            path: '/profile',
            name: 'profile',
            builder: (context, state) => const MyProfileScreen(),
          ),

          // 19. Màn hình Quản Lý Yêu Cầu Gia Nhập Cho Trưởng Tộc / Trưởng Chi (US-33)
          GoRoute(
            path: '/join-requests',
            name: 'join-requests',
            builder: (context, state) {
              final branchId = state.uri.queryParameters['branchId'];
              return JoinRequestsManagementScreen(initialBranchId: branchId);
            },
          ),

          // 20. Trung Tâm Thông Báo & Cảnh Báo Tiến Độ (US-08 & US-39)
          GoRoute(
            path: '/notifications',
            name: 'notifications',
            builder: (context, state) => const NotificationCenterScreen(),
          ),
        ],
      ),
    ],
  );
});
