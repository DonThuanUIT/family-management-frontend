import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/features/admin/data/models/admin_portal_models.dart';
import 'package:familyfund_app/features/admin/data/repositories/admin_portal_repository_impl.dart';
import 'package:familyfund_app/features/admin/domain/repositories/admin_portal_repository.dart';
import 'package:familyfund_app/features/admin/presentation/providers/admin_portal_providers.dart';
import 'package:familyfund_app/features/admin/presentation/screens/admin_accounts_screen.dart';
import 'package:familyfund_app/features/admin/presentation/screens/admin_clans_screen.dart';
import 'package:familyfund_app/features/admin/presentation/screens/admin_dashboard_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FixedSessionNotifier extends DualRbacSessionNotifier {
  final DualRbacSession _fixed;
  _FixedSessionNotifier(this._fixed);

  @override
  DualRbacSession build() => _fixed;
}

class _FakeSelectedClanNotifier extends AdminSelectedClanIdNotifier {
  @override
  String? build() => null;

  @override
  Future<void> selectClan(String? clanId) async {
    state = clanId;
  }
}

class _FakeAdminPortalRepository implements AdminPortalRepository {
  String? lastUpdatedClanId;
  String? lastUpdatedClanStatus;
  String? lastUpdatedAccountId;
  String? lastUpdatedAccountStatus;
  String? lastGrantedAdminAccountId;
  String? lastRevokedAdminAccountId;

  final AdminClanSummaryModel sampleClan = AdminClanSummaryModel(
    clanId: 'CLAN_1',
    clanName: 'Dòng họ Nguyễn',
    ancestorName: 'Thủy Tổ',
    originLocation: 'Hà Nội',
    establishedYear: 1900,
    clanStatus: 'Active',
    memberCount: 25,
    branchCount: 3,
    accountCount: 10,
    eventCount: 4,
    currentFundBalance: 120000000,
    createdAt: DateTime(2026, 1, 1),
  );

  late final List<AdminAccountSummaryModel> sampleAccounts = [
    AdminAccountSummaryModel(
      accountId: 'ACC_GLOBAL_ADMIN',
      fullName: 'Quản trị viên Hệ thống',
      phoneNumber: '0900000001',
      email: 'admin@gtvn.vn',
      accountStatus: 'Active',
      roles: const ['ROLE_ADMIN'],
      globalAdmin: true,
      createdAt: DateTime(2026, 1, 1),
    ),
    AdminAccountSummaryModel(
      accountId: 'ACC_CLAN_HEAD',
      memberId: 'MEM_1',
      fullName: 'Nguyễn Trọng Hoàng',
      phoneNumber: '0901234567',
      email: 'truongtoc@gtvn.vn',
      clanId: 'CLAN_1',
      clanName: 'Dòng họ Nguyễn',
      accountStatus: 'Active',
      roles: const ['ROLE_CLAN_HEAD', 'ROLE_MEMBER'],
      globalAdmin: false,
      createdAt: DateTime(2026, 1, 2),
    ),
  ];

  @override
  Future<AdminDashboardSummaryModel> getDashboardSummary() async {
    return AdminDashboardSummaryModel(
      totalClans: 2,
      activeClans: 2,
      suspendedClans: 0,
      totalAccounts: 2,
      activeAccounts: 2,
      totalGlobalAdmins: 1,
      totalMembers: 25,
      totalEvents: 4,
      totalAuditLogs: 88,
      totalCommonFundBalance: 120000000,
      recentClans: [sampleClan],
    );
  }

  @override
  Future<AdminClanPageModel> listClans(AdminClansQuery query) async {
    return AdminClanPageModel(
      items: [sampleClan],
      page: query.page,
      size: query.size,
      totalElements: 1,
      totalPages: 1,
    );
  }

  @override
  Future<AdminClanSummaryModel> updateClanStatus(
    String clanId,
    String status,
  ) async {
    lastUpdatedClanId = clanId;
    lastUpdatedClanStatus = status;
    return AdminClanSummaryModel(
      clanId: clanId,
      clanName: sampleClan.clanName,
      clanStatus: status,
      memberCount: sampleClan.memberCount,
      branchCount: sampleClan.branchCount,
      accountCount: sampleClan.accountCount,
      eventCount: sampleClan.eventCount,
      currentFundBalance: sampleClan.currentFundBalance,
    );
  }

  @override
  Future<AdminAccountPageModel> listAccounts(AdminAccountsQuery query) async {
    return AdminAccountPageModel(
      items: sampleAccounts,
      page: query.page,
      size: query.size,
      totalElements: sampleAccounts.length,
      totalPages: 1,
    );
  }

  @override
  Future<AdminAccountSummaryModel> updateAccountStatus(
    String accountId,
    String status,
  ) async {
    lastUpdatedAccountId = accountId;
    lastUpdatedAccountStatus = status;
    return sampleAccounts.last;
  }

  @override
  Future<AdminAccountSummaryModel> grantAdminRole(String accountId) async {
    lastGrantedAdminAccountId = accountId;
    return sampleAccounts.last;
  }

  @override
  Future<AdminAccountSummaryModel> revokeAdminRole(String accountId) async {
    lastRevokedAdminAccountId = accountId;
    return sampleAccounts.last;
  }
}

void main() {
  const globalAdminSession = DualRbacSession(
    accountId: 'ACC_GLOBAL_ADMIN',
    memberId: '',
    fullName: 'Quản trị viên Hệ thống',
    branchName: '',
    globalRoles: {SystemRole.roleAdmin},
  );

  for (final width in [390.0, 1040.0, 1180.0]) {
    testWidgets('ADMIN-01/02/06: account actions and filters at $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final repo = _FakeAdminPortalRepository();
      repo.sampleAccounts.insert(
        0,
        AdminAccountSummaryModel(
          accountId: 'QA_BLOCKED',
          fullName: 'Nguyễn Thị Minh Anh Nguyễn Thị Minh Anh',
          email: 'long.address.for.regression@example.test',
          phoneNumber: '0991234567',
          clanId: 'QA_C1',
          clanName: 'Dòng họ Nguyễn chi trưởng miền Trung',
          accountStatus: 'Suspended',
          roles: const ['ROLE_MEMBER'],
          globalAdmin: false,
          createdAt: DateTime(2026),
        ),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adminPortalRepositoryProvider.overrideWithValue(repo),
            dualRbacSessionProvider.overrideWith(
              () => _FixedSessionNotifier(globalAdminSession),
            ),
          ],
          child: const MaterialApp(home: AdminAccountsScreen()),
        ),
      );
      await tester.pumpAndSettle();
      final button = find.byKey(const Key('account_admin_role_btn_QA_BLOCKED'));
      expect(tester.widget<ElevatedButton>(button).onPressed, isNull);
      expect(tester.getRect(button).right, lessThanOrEqualTo(width));
      for (final chip in tester.widgetList<ChoiceChip>(
        find.byType(ChoiceChip),
      )) {
        expect(
          tester.getRect(find.byWidget(chip)).right,
          lessThanOrEqualTo(width),
        );
      }
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'S4-06: AdminDashboardScreen renders KPI cards, quick actions, and recent clans',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final repo = _FakeAdminPortalRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adminPortalRepositoryProvider.overrideWithValue(repo),
            adminSelectedClanIdProvider.overrideWith(
              _FakeSelectedClanNotifier.new,
            ),
            dualRbacSessionProvider.overrideWith(
              () => _FixedSessionNotifier(globalAdminSession),
            ),
          ],
          child: const MaterialApp(home: AdminDashboardScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Cổng Quản Trị Hệ Thống'), findsOneWidget);
      expect(find.text('Quản trị hệ thống'), findsOneWidget);
      expect(find.text('Sao lưu & khôi phục dữ liệu'), findsOneWidget);
      expect(find.text('Dòng họ Nguyễn'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'S4-06: AdminClansScreen lists clans and toggles status after confirmation',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final repo = _FakeAdminPortalRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adminPortalRepositoryProvider.overrideWithValue(repo),
            adminSelectedClanIdProvider.overrideWith(
              _FakeSelectedClanNotifier.new,
            ),
            dualRbacSessionProvider.overrideWith(
              () => _FixedSessionNotifier(globalAdminSession),
            ),
          ],
          child: const MaterialApp(home: AdminClansScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Dòng họ Nguyễn'), findsOneWidget);
      final clanToggleBtn = find.widgetWithText(OutlinedButton, 'Tạm ngưng');
      // ADMIN-02: ensureVisible must not be needed to reach the action column.
      expect(tester.getRect(clanToggleBtn).right, lessThanOrEqualTo(1280));
      expect(clanToggleBtn.hitTestable(), findsOneWidget);
      await tester.ensureVisible(clanToggleBtn);
      await tester.pumpAndSettle();
      await tester.tap(clanToggleBtn);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Tạm ngưng'));
      await tester.pumpAndSettle();

      expect(repo.lastUpdatedClanId, 'CLAN_1');
      expect(repo.lastUpdatedClanStatus, 'Suspended');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'S4-06: AdminAccountsScreen disables self-lock/self-revoke and grants ROLE_ADMIN on other account',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final repo = _FakeAdminPortalRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            adminPortalRepositoryProvider.overrideWithValue(repo),
            dualRbacSessionProvider.overrideWith(
              () => _FixedSessionNotifier(globalAdminSession),
            ),
          ],
          child: const MaterialApp(home: AdminAccountsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      final selfLockBtn = tester.widget<OutlinedButton>(
        find.byKey(const Key('account_status_btn_ACC_GLOBAL_ADMIN')),
      );
      final selfRevokeBtn = tester.widget<ElevatedButton>(
        find.byKey(const Key('account_admin_role_btn_ACC_GLOBAL_ADMIN')),
      );
      expect(selfLockBtn.onPressed, isNull);
      expect(selfRevokeBtn.onPressed, isNull);

      final grantBtn = find.byKey(
        const Key('account_admin_role_btn_ACC_CLAN_HEAD'),
      );
      await tester.ensureVisible(grantBtn);
      await tester.pumpAndSettle();
      await tester.tap(grantBtn);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, 'Cấp quyền'));
      await tester.pumpAndSettle();

      expect(repo.lastGrantedAdminAccountId, 'ACC_CLAN_HEAD');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AdminClansScreen fetches newly created clans on re-entry and manual refresh without changing filters',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final repo = _MutableClansAdminRepository();
      final container = ProviderContainer(
        overrides: [
          adminPortalRepositoryProvider.overrideWithValue(repo),
          adminSelectedClanIdProvider.overrideWith(
            _FakeSelectedClanNotifier.new,
          ),
          dualRbacSessionProvider.overrideWith(
            () => _FixedSessionNotifier(globalAdminSession),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: AdminClansScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Dòng họ Nguyễn'), findsOneWidget);
      expect(find.text('Dòng họ Mới QA'), findsNothing);

      // Leave the screen and simulate a new clan created server-side.
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: Scaffold(body: Text('Dashboard'))),
        ),
      );
      await tester.pumpAndSettle();
      repo.clans.insert(
        0,
        const AdminClanSummaryModel(
          clanId: 'CLAN_NEW_QA',
          clanName: 'Dòng họ Mới QA',
          clanStatus: 'Active',
          memberCount: 1,
          branchCount: 1,
          accountCount: 1,
          eventCount: 0,
          currentFundBalance: 0,
        ),
      );

      // Re-enter AdminClansScreen without touching filters.
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: AdminClansScreen()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Dòng họ Mới QA'), findsOneWidget);

      // Manual refresh button also fetches new clans immediately.
      repo.clans.insert(
        0,
        const AdminClanSummaryModel(
          clanId: 'CLAN_NEW_QA_2',
          clanName: 'Dòng họ Refresh QA',
          clanStatus: 'Active',
          memberCount: 1,
          branchCount: 1,
          accountCount: 1,
          eventCount: 0,
          currentFundBalance: 0,
        ),
      );
      await tester.tap(find.text('Làm mới'));
      await tester.pumpAndSettle();
      expect(find.text('Dòng họ Refresh QA'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

class _MutableClansAdminRepository extends _FakeAdminPortalRepository {
  late final List<AdminClanSummaryModel> clans = [sampleClan];

  @override
  Future<AdminClanPageModel> listClans(AdminClansQuery query) async {
    return AdminClanPageModel(
      items: List.of(clans),
      page: query.page,
      size: query.size,
      totalElements: clans.length,
      totalPages: 1,
    );
  }
}
