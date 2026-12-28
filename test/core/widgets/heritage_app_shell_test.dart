import 'dart:typed_data';

import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/features/report/presentation/screens/report_scaffold.dart';
import 'package:familyfund_app/core/storage/secure_token_storage.dart';
import 'package:familyfund_app/core/widgets/heritage_app_shell.dart';
import 'package:familyfund_app/core/widgets/heritage_card.dart';
import 'package:familyfund_app/core/widgets/heritage_empty_state.dart';
import 'package:familyfund_app/core/widgets/heritage_filter_bar.dart';
import 'package:familyfund_app/core/widgets/heritage_page_header.dart';
import 'package:familyfund_app/core/widgets/heritage_shell_scope.dart';
import 'package:familyfund_app/core/widgets/heritage_status_badge.dart';
import 'package:familyfund_app/features/auth/data/datasources/profile_remote_datasource.dart';
import 'package:familyfund_app/features/auth/data/models/auth_models.dart';
import 'package:familyfund_app/features/auth/data/models/profile_models.dart';
import 'package:familyfund_app/features/auth/presentation/providers/auth_state_provider.dart';
import 'package:familyfund_app/features/event/data/models/event_budget_models.dart';
import 'package:familyfund_app/features/event/data/models/event_models.dart';
import 'package:familyfund_app/features/event/data/repositories/event_repository_impl.dart';
import 'package:familyfund_app/features/event/domain/repositories/event_repository.dart';
import 'package:familyfund_app/features/shared/presentation/widgets/heritage_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

class _StubTokenStorage extends SecureTokenStorage {
  _StubTokenStorage() : super(const FlutterSecureStorage());

  @override
  Future<String?> getAccessToken() async => 'stored-jwt-token';

  @override
  Future<String?> getActiveClanId() async => 'CLAN_NGUYEN';
}

class _StubProfileDataSource implements ProfileRemoteDataSource {
  @override
  Future<UserProfileDto> getMyProfile() async {
    return const UserProfileDto(
      accountId: 'ACC_TRUONG_TOC',
      memberId: 'MEM_TRUONG_TOC',
      clanId: 'CLAN_NGUYEN',
      accountStatus: 'Active',
      roles: ['ROLE_CLAN_HEAD', 'ROLE_MEMBER'],
      phoneNumber: '0901234567',
      email: 'truongtoc@gtvn.vn',
      fullName: 'Nguyễn Trọng Hoàng',
      generation: 1,
      branchId: 'BR_ROOT',
      branchName: 'Chi Gốc (Đại Tôn)',
    );
  }

  @override
  Future<UserProfileDto> updateContactProfile(
    UpdateContactProfileRequestDto request,
  ) => throw UnimplementedError();

  @override
  Future<void> changePassword(ChangePasswordRequestDto request) =>
      throw UnimplementedError();
}

class _FixedSessionNotifier extends DualRbacSessionNotifier {
  final DualRbacSession _fixed;
  _FixedSessionNotifier(this._fixed);

  @override
  DualRbacSession build() => _fixed;
}

class _FixedAuthNotifier extends AuthNotifier {
  final AuthState _fixed;
  _FixedAuthNotifier(this._fixed);

  @override
  AuthState build() => _fixed;
}

class _StubEventRepository implements EventRepository {
  final List<EventModel> events;
  _StubEventRepository(this.events);

  @override
  Future<List<EventModel>> getEvents() async => events;

  @override
  Future<EventModel> getEventDetail(String eventId) =>
      throw UnimplementedError();

  @override
  Future<EventModel> createEvent(CreateEventRequestDto request) =>
      throw UnimplementedError();

  @override
  Future<EventModel> updateEvent(
    String eventId,
    UpdateEventRequestDto request,
  ) => throw UnimplementedError();

  @override
  Future<EventModel> updateEventStatus(String eventId, String newStatus) =>
      throw UnimplementedError();

  @override
  Future<List<EventPersonnelModel>> assignPersonnel(
    String eventId,
    AssignPersonnelRequestDto request,
  ) => throw UnimplementedError();

  @override
  Future<List<EventNotificationModel>> getEventNotifications(String eventId) =>
      throw UnimplementedError();

  @override
  Future<RegistrationModel> submitRegistrationChange(
    String eventId,
    String registrationId,
    RegistrationChange change,
  ) => throw UnimplementedError();

  @override
  Future<List<RegistrationModel>> pendingRegistrations(String eventId) =>
      throw UnimplementedError();

  @override
  Future<RegistrationModel?> getMyRegistration(String eventId) =>
      throw UnimplementedError();

  @override
  Future<RegistrationModel> registerAttendees(
    String eventId,
    RegisterAttendeesRequestDto request,
  ) => throw UnimplementedError();

  @override
  Future<RegistrationModel> updateRegistration(
    String registrationId,
    UpdateRegistrationRequestDto request,
  ) => throw UnimplementedError();

  @override
  Future<RegistrationModel> cancelRegistration(String registrationId) =>
      throw UnimplementedError();

  @override
  Future<EventLogisticsSummaryModel> getEventRegistrationSummary(
    String eventId, {
    String? branchId,
  }) => throw UnimplementedError();

  @override
  Future<Uint8List> exportEventRegistrationSummary(
    String eventId, {
    String? branchId,
    String format = 'xlsx',
  }) => throw UnimplementedError();

  @override
  Future<EventBudgetSummaryModel> getEventBudgetSummary(String eventId) =>
      throw UnimplementedError();
}

const _kMemberAuthState = AuthState(
  status: AuthStatus.authenticated,
  user: AuthTokenResponseDto(
    accessToken: 'jwt-member',
    refreshToken: 'ref-member',
    tokenType: 'Bearer',
    expiresIn: 3600,
    accountId: 'ACC_MAI_ANH',
    memberId: 'MEM_MAI_ANH',
    phoneNumber: '0903888999',
    fullName: 'Nguyễn Thị Mai Anh',
    clanId: 'CLAN_NGUYEN',
    roles: ['ROLE_MEMBER'],
  ),
);

const _kClanHeadSession = DualRbacSession(
  accountId: 'ACC_TRUONG_TOC',
  memberId: 'MEM_TRUONG_TOC',
  fullName: 'Nguyễn Trọng Hoàng',
  branchName: 'Chi Gốc (Đại Tôn)',
  managedBranchId: 'BR_ROOT',
  globalRoles: {SystemRole.roleClanHead, SystemRole.roleMember},
);

const _kMemberSession = DualRbacSession(
  accountId: 'ACC_MAI_ANH',
  memberId: 'MEM_MAI_ANH',
  fullName: 'Nguyễn Thị Mai Anh',
  branchName: 'Chi 2 - Nhánh Giáp',
  managedBranchId: 'BR_CHI_2',
  globalRoles: {SystemRole.roleMember},
);

void main() {
  Widget buildShell({
    required String location,
    required Widget child,
    DualRbacSession session = _kClanHeadSession,
  }) {
    return ProviderScope(
      overrides: [
        dualRbacSessionProvider.overrideWith(
          () => _FixedSessionNotifier(session),
        ),
      ],
      child: MaterialApp(
        home: HeritageAppShell(location: location, child: child),
      ),
    );
  }

  for (final width in [390, 840, 899, 900, 1280]) {
    testWidgets('report shell preserves controls at $width', (tester) async {
      tester.view.physicalSize = Size(width.toDouble(), 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var refreshed = false;
      await tester.pumpWidget(
        buildShell(
          location: '/reports/attendance',
          child: ReportScaffold(
            title: const Text('Standalone title'),
            actions: [
              IconButton(
                tooltip: 'Refresh test',
                onPressed: () => refreshed = true,
                icon: const Icon(Icons.refresh),
              ),
            ],
            body: const Text('Report body'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Standalone title'),
        width < 900 ? findsNothing : findsOneWidget,
      );
      expect(find.byType(HeritageNavBar), findsOneWidget);
      expect(find.text('Report body'), findsOneWidget);
      await tester.tap(find.byTooltip('Refresh test'));
      expect(refreshed, isTrue);
      expect(tester.takeException(), isNull);
    });
  }

  for (final role in [
    SystemRole.roleClanHead,
    SystemRole.roleBranchHead,
    SystemRole.roleAdmin,
    SystemRole.roleMember,
  ]) {
    testWidgets('member import menu for ${role.name}', (tester) async {
      final mobile =
          role == SystemRole.roleBranchHead || role == SystemRole.roleMember;
      tester.view.physicalSize = Size(mobile ? 390 : 1280, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        buildShell(
          location: '/home',
          child: const Text('Content'),
          session: DualRbacSession(
            accountId: 'A',
            memberId: 'M',
            fullName: 'Test',
            branchName: 'Test',
            globalRoles: {role},
          ),
        ),
      );
      await tester.pumpAndSettle();
      if (mobile) {
        tester.state<ScaffoldState>(find.byType(Scaffold).first).openDrawer();
        await tester.pumpAndSettle();
      }
      expect(
        find.text('Nhập Excel/CSV'),
        role == SystemRole.roleMember ? findsNothing : findsOneWidget,
      );
    });
  }

  testWidgets(
    'HeritageAppShell renders Mahogany Sidebar, 1 TopBar, and 0 BottomNavigationBar on 1280px desktop',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildShell(
          location: '/home',
          child: Builder(
            builder: (context) => Scaffold(
              appBar: HeritageShellScope.appBarOrNull(
                context,
                const HeritageNavBar(currentRoute: '/home'),
              ),
              bottomNavigationBar: const HeritageBottomNavBar(
                currentRoute: '/home',
              ),
              body: const Center(child: Text('Nội dung Phả Hệ')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Grouped sidebar headers visible; only active group (GIA PHẢ) expanded initially
      expect(find.text('GIA PHẢ'), findsOneWidget);
      expect(find.text('SỰ KIỆN & ĐÓNG GÓP'), findsOneWidget);
      expect(find.text('QUỸ CHUNG & BÁO CÁO'), findsOneWidget);
      expect(find.text('QUẢN TRỊ & CÁ NHÂN'), findsOneWidget);
      expect(find.text('Cây gia phả'), findsOneWidget);
      expect(find.text('Sự kiện dòng họ'), findsNothing);
      expect(find.text('Sổ quỹ chung'), findsNothing);

      // Tap SỰ KIỆN & ĐÓNG GÓP -> expands its 4 items and collapses GIA PHẢ
      await tester.tap(find.text('SỰ KIỆN & ĐÓNG GÓP'));
      await tester.pumpAndSettle();
      expect(find.text('Sự kiện dòng họ'), findsWidgets);
      expect(find.text('Tiếp nhận đóng góp'), findsOneWidget);
      expect(find.text('Đóng góp VietQR'), findsOneWidget);
      expect(find.text('Tài sản chung'), findsOneWidget);
      expect(find.text('Cây gia phả'), findsNothing);

      // Tap QUỸ CHUNG & BÁO CÁO -> expands Sổ Cái Quỹ Chung and collapses SỰ KIỆN & ĐÓNG GÓP
      await tester.tap(find.text('QUỸ CHUNG & BÁO CÁO'));
      await tester.pumpAndSettle();
      expect(find.text('Sổ quỹ chung'), findsWidgets);
      expect(find.text('Sự kiện dòng họ'), findsNothing);

      // Tap QUỸ CHUNG & BÁO CÁO again -> collapses cleanly
      await tester.tap(find.text('QUỸ CHUNG & BÁO CÁO'));
      await tester.pumpAndSettle();
      expect(find.text('Sổ quỹ chung'), findsNothing);

      // Strictly 1 HeritageNavBar (outer top bar), 0 BottomNavigationBar
      expect(find.byType(HeritageNavBar), findsOneWidget);
      expect(find.byType(BottomNavigationBar), findsNothing);
      expect(find.text('Nội dung Phả Hệ'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HeritageAppShell renders compact TopBar, Drawer, and 5-tab BottomNavigationBar on 390px mobile',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildShell(
          location: '/events',
          child: Builder(
            builder: (context) => Scaffold(
              appBar: HeritageShellScope.appBarOrNull(
                context,
                const HeritageNavBar(currentRoute: '/events'),
              ),
              bottomNavigationBar: const HeritageBottomNavBar(
                currentRoute: '/events',
              ),
              body: const Center(child: Text('Nội dung Sự Kiện')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(HeritageNavBar), findsOneWidget);
      expect(find.byType(BottomNavigationBar), findsOneWidget);
      expect(find.text('Thu quỹ'), findsOneWidget);
      expect(find.text('Tài sản'), findsOneWidget);
      expect(find.text('Sự kiện'), findsOneWidget);
      expect(find.text('Gia phả'), findsOneWidget);
      expect(find.text('Mã mời'), findsOneWidget);

      // Open drawer via menu icon
      await tester.tap(find.byIcon(Icons.menu_rounded));
      await tester.pumpAndSettle();
      expect(find.text('GIA PHẢ'), findsOneWidget);
      expect(find.text('SỰ KIỆN & ĐÓNG GÓP'), findsOneWidget);
      expect(find.text('QUỸ CHUNG & BÁO CÁO'), findsOneWidget);
      expect(find.text('QUẢN TRỊ & CÁ NHÂN'), findsOneWidget);
      expect(find.text('Sự kiện dòng họ'), findsWidgets);
      expect(find.text('Sổ quỹ chung'), findsNothing);

      await tester.tap(find.text('QUỸ CHUNG & BÁO CÁO'));
      await tester.pumpAndSettle();
      expect(find.text('Sổ quỹ chung'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HeritageAppShell automatically expands matching section when location changes',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildShell(
          location: '/home',
          child: const Center(child: Text('Home')),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Cây gia phả'), findsOneWidget);
      expect(find.text('Sổ quỹ chung'), findsNothing);

      await tester.pumpWidget(
        buildShell(
          location: '/reports/members',
          child: const Center(child: Text('Member report')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Báo cáo'), findsOneWidget);
      expect(find.text('Cây gia phả'), findsNothing);

      await tester.pumpWidget(
        buildShell(
          location: '/finance/ledger',
          child: const Center(child: Text('Ledger')),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sổ quỹ chung'), findsWidgets);
      expect(find.text('Cây gia phả'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Shared UI kit widgets render cleanly without overflow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final searchCtrl = TextEditingController();
    addTearDown(searchCtrl.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                HeritagePageHeader(
                  title: 'Sổ quỹ chung',
                  subtitle: 'Kiểm toán bất biến SHA-256',
                  badges: const [
                    HeritageStatusBadge(
                      label: 'Đã Tất Toán',
                      tone: HeritageBadgeTone.emerald,
                    ),
                    HeritageGenerationChip(generationLevel: 5),
                  ],
                  actions: [
                    ElevatedButton(
                      onPressed: () {},
                      child: const Text('Xuất PDF'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const HeritageKpiCard(
                  label: 'Tổng Quỹ',
                  value: '148.650.000 ₫',
                  subtitle: '+18.4% so với quý trước',
                  icon: Icons.account_balance_wallet_outlined,
                ),
                const SizedBox(height: 12),
                HeritageFilterBar(
                  searchController: searchCtrl,
                  filters: const [
                    HeritageStatusBadge(
                      label: 'Chi 2',
                      tone: HeritageBadgeTone.gold,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                HeritageEmptyState(
                  icon: Icons.inbox_outlined,
                  title: 'Chưa có dữ liệu',
                  actionLabel: 'Tạo mới',
                  onAction: () {},
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sổ quỹ chung'), findsOneWidget);
    expect(find.text('148.650.000 ₫'), findsOneWidget);
    expect(find.text('Đời thứ 5'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'HeritageAppShell auto-hydrates stored session on direct route entry / F5',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            secureTokenStorageProvider.overrideWithValue(_StubTokenStorage()),
            profileRemoteDataSourceProvider.overrideWithValue(
              _StubProfileDataSource(),
            ),
            eventRepositoryProvider.overrideWithValue(
              _StubEventRepository(const []),
            ),
          ],
          child: const MaterialApp(
            home: HeritageAppShell(
              location: '/home',
              child: Center(child: Text('Direct Home')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Nguyễn Trọng Hoàng'), findsOneWidget);
      expect(find.text('Trưởng Tộc • Chi Gốc'), findsOneWidget);
      expect(find.text('DÒNG HỌ NGUYỄN VIỆT NAM'), findsOneWidget);
      expect(find.text('Lê Hữu Tuấn'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HeritageAppShell hides restricted navigation entries for plain ROLE_MEMBER on 1280px desktop',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildShell(
          location: '/home',
          session: _kMemberSession,
          child: const Center(child: Text('Member Home')),
        ),
      );
      await tester.pumpAndSettle();

      // Section headers reflect member scope
      expect(find.text('GIA PHẢ'), findsOneWidget);
      expect(find.text('SỰ KIỆN & ĐÓNG GÓP'), findsOneWidget);
      expect(find.text('QUỸ CHUNG & BÁO CÁO'), findsOneWidget);
      expect(find.text('CÁ NHÂN'), findsOneWidget);
      expect(find.text('QUẢN TRỊ & CÁ NHÂN'), findsNothing);

      // GIA PHẢ: only Cây Phả Hệ and Thông Tin Dòng Họ
      expect(find.text('Cây gia phả'), findsOneWidget);
      expect(find.text('Thông tin dòng họ'), findsOneWidget);
      expect(find.text('Cấp mã mời'), findsNothing);
      expect(find.text('Đơn gia nhập'), findsNothing);

      // SỰ KIỆN & ĐÓNG GÓP: no Sổ Cái & Tiếp Nhận
      await tester.tap(find.text('SỰ KIỆN & ĐÓNG GÓP'));
      await tester.pumpAndSettle();
      expect(find.text('Sự kiện dòng họ'), findsWidgets);
      expect(find.text('Lịch sử đóng góp'), findsOneWidget);
      expect(find.text('Đóng góp VietQR'), findsOneWidget);
      expect(find.text('Tài sản chung'), findsOneWidget);
      expect(find.text('Tiếp nhận đóng góp'), findsNothing);

      // QUỸ CHUNG & BÁO CÁO: Sổ Cái Quỹ Chung and unified Báo cáo hub
      await tester.tap(find.text('QUỸ CHUNG & BÁO CÁO'));
      await tester.pumpAndSettle();
      expect(find.text('Sổ quỹ chung'), findsWidgets);
      expect(find.text('Báo cáo'), findsOneWidget);
      expect(find.text('Bảng Kê Công Đức'), findsNothing);
      expect(find.text('Đóng Góp Theo Nhánh'), findsNothing);
      expect(find.text('Chứng Từ Sự Kiện'), findsNothing);
      expect(find.text('Tài Chính Nhiều Năm'), findsNothing);

      // CÁ NHÂN: only Notifications, Profile, Privacy
      await tester.tap(find.text('CÁ NHÂN'));
      await tester.pumpAndSettle();
      expect(find.text('Trung tâm thông báo'), findsOneWidget);
      expect(find.text('Hồ sơ cá nhân'), findsOneWidget);
      expect(find.text('Quyền riêng tư'), findsOneWidget);
      expect(find.text('Phân quyền & vai trò'), findsNothing);
      expect(find.text('Lịch sử thao tác'), findsNothing);
      expect(find.text('Sao lưu dữ liệu'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HeritageAppShell hides restricted BottomNav and PopupMenu items for plain ROLE_MEMBER on 390px mobile',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildShell(
          location: '/events',
          session: _kMemberSession,
          child: const Center(child: Text('Member Events')),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(BottomNavigationBar), findsOneWidget);
      expect(find.text('Lịch sử'), findsOneWidget);
      expect(find.text('Tài sản'), findsOneWidget);
      expect(find.text('Sự kiện'), findsOneWidget);
      expect(find.text('Gia phả'), findsOneWidget);
      expect(find.text('Đóng góp'), findsOneWidget);
      expect(find.text('Thu quỹ'), findsNothing);
      expect(find.text('Mã mời'), findsNothing);

      // Open account popup menu on top-right
      await tester.tap(find.byTooltip('Tài khoản & Điều hướng'));
      await tester.pumpAndSettle();

      expect(find.text('Lịch sử đóng góp'), findsOneWidget);
      expect(find.text('Đóng góp VietQR'), findsOneWidget);
      expect(find.text('Thông tin dòng họ & ngân hàng'), findsOneWidget);
      expect(find.text('Hồ sơ cá nhân'), findsOneWidget);
      expect(find.text('Phân quyền & vai trò'), findsNothing);
      expect(find.text('Quản Lý Đơn Gia Nhập'), findsNothing);
      expect(find.text('Nhật Ký Thao Tác'), findsNothing);
      expect(find.text('Cấp mã mời'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HeritageAppShell preloads EventTreasurer role on /home cold login (1280px desktop)',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final now = DateTime(2026, 4, 26, 8);
      final container = ProviderContainer(
        overrides: [
          authStateProvider.overrideWith(
            () => _FixedAuthNotifier(_kMemberAuthState),
          ),
          dualRbacSessionProvider.overrideWith(
            () => _FixedSessionNotifier(_kMemberSession),
          ),
          eventRepositoryProvider.overrideWithValue(
            _StubEventRepository([
              EventModel(
                eventId: 'EVT_TREASURER',
                eventName: 'Lễ Khuyến Học 2027',
                eventDatetime: now,
                location: 'Từ đường',
                status: 'RegistrationOpen',
                createdAt: now,
                updatedAt: now,
                personnel: const [
                  EventPersonnelModel(
                    memberId: 'MEM_MAI_ANH',
                    memberName: 'Nguyễn Thị Mai Anh',
                    eventRole: 'EventTreasurer',
                  ),
                ],
              ),
            ]),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: HeritageAppShell(
              location: '/home',
              child: Center(child: Text('Member Home')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('SỰ KIỆN & ĐÓNG GÓP'));
      await tester.pumpAndSettle();

      expect(find.text('Tiếp nhận đóng góp'), findsOneWidget);
      final session = container.read(dualRbacSessionProvider);
      expect(session.canAccessContributionDesk, isTrue);
      expect(session.canProposeCommonFundDisbursement, isTrue);
      expect(session.canAccessLedgerAdjustmentProposal, isTrue);
      expect(
        session.rolesForEvent('EVT_TREASURER').map((r) => r.role).toList(),
        [EventContextualRole.eventTreasurer],
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HeritageAppShell preloads HeadOfOrganizer role on /home cold login (390px mobile)',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final now = DateTime(2026, 4, 26, 8);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith(
              () => _FixedAuthNotifier(_kMemberAuthState),
            ),
            dualRbacSessionProvider.overrideWith(
              () => _FixedSessionNotifier(_kMemberSession),
            ),
            eventRepositoryProvider.overrideWithValue(
              _StubEventRepository([
                EventModel(
                  eventId: 'EVT_HEAD',
                  eventName: 'Đại Lễ 2027',
                  eventDatetime: now,
                  location: 'Từ đường',
                  status: 'RegistrationOpen',
                  createdAt: now,
                  updatedAt: now,
                  personnel: const [
                    EventPersonnelModel(
                      memberId: 'MEM_MAI_ANH',
                      memberName: 'Nguyễn Thị Mai Anh',
                      eventRole: 'HeadOfOrganizer',
                    ),
                  ],
                ),
              ]),
            ),
          ],
          child: const MaterialApp(
            home: HeritageAppShell(
              location: '/home',
              child: Center(child: Text('Member Mobile Home')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(BottomNavigationBar), findsOneWidget);
      expect(find.text('Thu quỹ'), findsOneWidget);
      expect(find.text('Lịch sử'), findsNothing);
      expect(find.text('Đóng góp'), findsOneWidget);
      expect(find.text('Mã mời'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'S4-05: US-59/US-60 finance entries respect RBAC on Desktop Sidebar and Mobile Navigation',
    (WidgetTester tester) async {
      // 1. ROLE_CLAN_HEAD on Desktop (1280px)
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildShell(
          location: '/finance/ledger',
          session: _kClanHeadSession,
          child: const Center(child: Text('Ledger')),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Đề xuất chi quỹ chung'), findsOneWidget);
      expect(find.text('Duyệt chi quỹ chung'), findsOneWidget);
      expect(find.text('Duyệt điều chỉnh sổ quỹ'), findsOneWidget);

      // 2. ROLE_MEMBER + EventTreasurer on Desktop (1280px)
      const treasurerSession = DualRbacSession(
        accountId: 'ACC_TR',
        memberId: 'MEM_TR',
        fullName: 'Thủ quỹ sự kiện',
        branchName: 'Chi 1',
        globalRoles: {SystemRole.roleMember},
        eventRolesByEventId: {
          'EVT_1': [
            EventPermissionContext(
              eventId: 'EVT_1',
              role: EventContextualRole.eventTreasurer,
              eventStatus: EventLifecycleStatus.ongoing,
            ),
          ],
        },
      );
      await tester.pumpWidget(
        KeyedSubtree(
          key: const ValueKey('s405_treasurer'),
          child: buildShell(
            location: '/finance/ledger',
            session: treasurerSession,
            child: const Center(child: Text('Ledger')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Đề xuất chi quỹ chung'), findsOneWidget);
      expect(find.text('Duyệt chi quỹ chung'), findsNothing);
      expect(find.text('Duyệt điều chỉnh sổ quỹ'), findsNothing);

      // 3. ROLE_CLAN_HEAD on Mobile (390px) — Drawer and PopupMenu both expose US-59/US-60
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpWidget(
        KeyedSubtree(
          key: const ValueKey('s405_clan_head_mobile'),
          child: buildShell(
            location: '/finance/ledger',
            session: _kClanHeadSession,
            child: const Center(child: Text('Ledger Mobile')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Tài khoản & Điều hướng'));
      await tester.pumpAndSettle();
      expect(find.text('Đề xuất chi quỹ chung'), findsOneWidget);
      expect(find.text('Duyệt chi quỹ chung'), findsOneWidget);
      expect(find.text('Duyệt điều chỉnh sổ quỹ'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'S4-06: Global ROLE_ADMIN sees dedicated System Admin sidebar section on Desktop and Mobile Drawer',
    (WidgetTester tester) async {
      const globalAdminSession = DualRbacSession(
        accountId: 'ACC_GLOBAL_ADMIN',
        memberId: '',
        fullName: 'Quản trị viên Hệ thống',
        branchName: '',
        globalRoles: {SystemRole.roleAdmin},
      );

      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildShell(
          location: '/admin/dashboard',
          session: globalAdminSession,
          child: const Center(child: Text('Admin Dashboard')),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('QUẢN TRỊ HỆ THỐNG'), findsOneWidget);
      expect(find.text('CỔNG QUẢN TRỊ HỆ THỐNG'), findsOneWidget);
      expect(find.text('Tổng quan hệ thống'), findsAtLeastNWidgets(1));
      expect(find.text('Quản lý dòng họ'), findsOneWidget);
      expect(find.text('Quản lý tài khoản'), findsOneWidget);
      expect(find.text('Sao lưu dữ liệu'), findsOneWidget);

      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpWidget(
        buildShell(
          location: '/admin/dashboard',
          session: globalAdminSession,
          child: const Center(child: Text('Admin Mobile')),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.menu_rounded));
      await tester.pumpAndSettle();
      expect(find.text('QUẢN TRỊ HỆ THỐNG'), findsOneWidget);
      expect(find.text('Quản lý dòng họ'), findsOneWidget);
      expect(find.text('Quản lý tài khoản'), findsOneWidget);
      expect(find.text('Sao lưu dữ liệu'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'S4-18 (#356/#358): Desktop Sidebar & Mobile Drawer show Lịch Ngày Giỗ Âm Lịch and RBAC-scoped Tạm Ứng Quá Hạn',
    (WidgetTester tester) async {
      const organizerSession = DualRbacSession(
        accountId: 'ACC_ORG_358',
        memberId: 'MEM_ORG_358',
        fullName: 'Thành Viên BTC',
        branchName: 'Chi 1',
        globalRoles: {SystemRole.roleMember},
        eventRolesByEventId: {
          'EVT_1': [
            EventPermissionContext(
              eventId: 'EVT_1',
              role: EventContextualRole.organizerMember,
              eventStatus: EventLifecycleStatus.ongoing,
            ),
          ],
        },
      );

      // 1. Desktop (1280x800) with ROLE_CLAN_HEAD
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildShell(
          location: '/finance/overdue-advances',
          session: _kClanHeadSession,
          child: const Center(child: Text('Overdue Advances')),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tạm ứng quá hạn'), findsAtLeastNWidgets(1));
      await tester.tap(find.text('SỰ KIỆN & ĐÓNG GÓP'));
      await tester.pumpAndSettle();
      expect(find.text('Lịch ngày giỗ âm lịch'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 2. Desktop (1280x800) with OrganizerMember
      await tester.pumpWidget(
        KeyedSubtree(
          key: UniqueKey(),
          child: buildShell(
            location: '/events',
            session: organizerSession,
            child: const Center(child: Text('Events')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Lịch ngày giỗ âm lịch'), findsOneWidget);
      await tester.tap(find.text('QUỸ CHUNG & BÁO CÁO'));
      await tester.pumpAndSettle();
      expect(find.text('Tạm ứng quá hạn'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 3. Mobile (390x844) with plain ROLE_MEMBER hides Tạm Ứng Quá Hạn
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpWidget(
        KeyedSubtree(
          key: UniqueKey(),
          child: buildShell(
            location: '/home',
            session: _kMemberSession,
            child: const Center(child: Text('Home')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.menu_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text('SỰ KIỆN & ĐÓNG GÓP'));
      await tester.pumpAndSettle();
      expect(find.text('Lịch ngày giỗ âm lịch'), findsOneWidget);
      await tester.tap(find.text('QUỸ CHUNG & BÁO CÁO'));
      await tester.pumpAndSettle();
      expect(find.text('Tạm ứng quá hạn'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'S4-05 (#312): Desktop Sidebar and Mobile Drawer/PopupMenu enforce RBAC and zero overflow for ROLE_CLAN_HEAD, EventTreasurer, and ROLE_MEMBER',
    (WidgetTester tester) async {
      const treasurerSession = DualRbacSession(
        accountId: 'ACC_TR_312',
        memberId: 'MEM_TR_312',
        fullName: 'Thủ quỹ sự kiện',
        branchName: 'Chi 1',
        globalRoles: {SystemRole.roleMember},
        eventRolesByEventId: {
          'EVT_1': [
            EventPermissionContext(
              eventId: 'EVT_1',
              role: EventContextualRole.eventTreasurer,
              eventStatus: EventLifecycleStatus.ongoing,
            ),
          ],
        },
      );

      // 1. ROLE_CLAN_HEAD on Mobile (390px) Drawer shows all 5 Finance entries
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        KeyedSubtree(
          key: const ValueKey('s312_clan_head_drawer'),
          child: buildShell(
            location: '/finance/ledger',
            session: _kClanHeadSession,
            child: const Center(child: Text('Ledger Mobile')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.menu_rounded));
      await tester.pumpAndSettle();
      expect(find.text('QUỸ CHUNG & BÁO CÁO'), findsOneWidget);
      expect(find.text('Sổ quỹ chung'), findsWidgets);
      expect(find.text('Đề xuất chi quỹ chung'), findsOneWidget);
      expect(find.text('Duyệt chi quỹ chung'), findsOneWidget);
      expect(find.text('Duyệt điều chỉnh sổ quỹ'), findsOneWidget);
      expect(find.text('Báo cáo'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 2. ROLE_MEMBER + EventTreasurer on Mobile (390px) Drawer & PopupMenu
      await tester.pumpWidget(
        KeyedSubtree(
          key: const ValueKey('s312_treasurer_mobile'),
          child: buildShell(
            location: '/finance/ledger',
            session: treasurerSession,
            child: const Center(child: Text('Treasurer Mobile')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.menu_rounded));
      await tester.pumpAndSettle();
      expect(find.text('Đề xuất chi quỹ chung'), findsOneWidget);
      expect(find.text('Duyệt chi quỹ chung'), findsNothing);
      expect(find.text('Duyệt điều chỉnh sổ quỹ'), findsNothing);

      // Close drawer by tapping outside, then open PopupMenu
      await tester.tapAt(const Offset(360, 400));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Tài khoản & Điều hướng'));
      await tester.pumpAndSettle();
      expect(find.text('Đề xuất chi quỹ chung'), findsOneWidget);
      expect(find.text('Duyệt chi quỹ chung'), findsNothing);
      expect(find.text('Duyệt điều chỉnh sổ quỹ'), findsNothing);
      expect(tester.takeException(), isNull);

      // 3. Plain ROLE_MEMBER on Desktop (1280px) and Mobile (390px) sees none of the 3 restricted entries
      tester.view.physicalSize = const Size(1280, 800);
      await tester.pumpWidget(
        KeyedSubtree(
          key: const ValueKey('s312_member_desktop'),
          child: buildShell(
            location: '/finance/ledger',
            session: _kMemberSession,
            child: const Center(child: Text('Member Desktop')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sổ quỹ chung'), findsWidgets);
      expect(find.text('Báo cáo'), findsOneWidget);
      expect(find.text('Đề xuất chi quỹ chung'), findsNothing);
      expect(find.text('Duyệt chi quỹ chung'), findsNothing);
      expect(find.text('Duyệt điều chỉnh sổ quỹ'), findsNothing);
      expect(tester.takeException(), isNull);

      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpWidget(
        KeyedSubtree(
          key: const ValueKey('s312_member_mobile'),
          child: buildShell(
            location: '/finance/ledger',
            session: _kMemberSession,
            child: const Center(child: Text('Member Mobile')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Tài khoản & Điều hướng'));
      await tester.pumpAndSettle();
      expect(find.text('Đề xuất chi quỹ chung'), findsNothing);
      expect(find.text('Duyệt chi quỹ chung'), findsNothing);
      expect(find.text('Duyệt điều chỉnh sổ quỹ'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HeritageAppShell displays loaded clanName instead of surname fallback',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const tranSession = DualRbacSession(
        accountId: 'ACC_TRAN',
        memberId: 'MEM_TRAN',
        fullName: 'Trần Minh Quân',
        branchName: 'Chi 1',
        clanName: 'Dòng Họ Trần Nam Định',
        globalRoles: {SystemRole.roleClanHead, SystemRole.roleMember},
      );

      await tester.pumpWidget(
        buildShell(
          location: '/home',
          session: tranSession,
          child: const Center(child: Text('Tran Home')),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('DÒNG HỌ TRẦN NAM ĐỊNH'), findsOneWidget);
      expect(find.text('DÒNG HỌ NGUYỄN VIỆT NAM'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
