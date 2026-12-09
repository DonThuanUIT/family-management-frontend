import 'package:familyfund_app/core/storage/secure_token_storage.dart';
import 'package:familyfund_app/core/widgets/heritage_app_shell.dart';
import 'package:familyfund_app/core/widgets/heritage_card.dart';
import 'package:familyfund_app/core/widgets/heritage_empty_state.dart';
import 'package:familyfund_app/core/widgets/heritage_filter_bar.dart';
import 'package:familyfund_app/core/widgets/heritage_page_header.dart';
import 'package:familyfund_app/core/widgets/heritage_shell_scope.dart';
import 'package:familyfund_app/core/widgets/heritage_status_badge.dart';
import 'package:familyfund_app/features/auth/data/datasources/profile_remote_datasource.dart';
import 'package:familyfund_app/features/auth/data/models/profile_models.dart';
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

void main() {
  Widget buildShell({required String location, required Widget child}) {
    return ProviderScope(
      child: MaterialApp(
        home: HeritageAppShell(location: location, child: child),
      ),
    );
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
      expect(find.text('Cây Phả Hệ'), findsOneWidget);
      expect(find.text('Sự Kiện Giỗ Tổ'), findsNothing);
      expect(find.text('Sổ Cái Quỹ Chung'), findsNothing);

      // Tap SỰ KIỆN & ĐÓNG GÓP -> expands its 4 items and collapses GIA PHẢ
      await tester.tap(find.text('SỰ KIỆN & ĐÓNG GÓP'));
      await tester.pumpAndSettle();
      expect(find.text('Sự Kiện Giỗ Tổ'), findsOneWidget);
      expect(find.text('Sổ Cái & Tiếp Nhận'), findsOneWidget);
      expect(find.text('Đóng Góp VietQR'), findsOneWidget);
      expect(find.text('Kho Bảo Vật'), findsOneWidget);
      expect(find.text('Cây Phả Hệ'), findsNothing);

      // Tap QUỸ CHUNG & BÁO CÁO -> expands Sổ Cái Quỹ Chung and collapses SỰ KIỆN & ĐÓNG GÓP
      await tester.tap(find.text('QUỸ CHUNG & BÁO CÁO'));
      await tester.pumpAndSettle();
      expect(find.text('Sổ Cái Quỹ Chung'), findsOneWidget);
      expect(find.text('Sự Kiện Giỗ Tổ'), findsNothing);

      // Tap QUỸ CHUNG & BÁO CÁO again -> collapses cleanly
      await tester.tap(find.text('QUỸ CHUNG & BÁO CÁO'));
      await tester.pumpAndSettle();
      expect(find.text('Sổ Cái Quỹ Chung'), findsNothing);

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
      expect(find.text('Sổ Cái'), findsOneWidget);
      expect(find.text('Bảo Vật'), findsOneWidget);
      expect(find.text('Sự Kiện'), findsOneWidget);
      expect(find.text('Phả Hệ'), findsOneWidget);
      expect(find.text('Mã Mời'), findsOneWidget);

      // Open drawer via menu icon
      await tester.tap(find.byIcon(Icons.menu_rounded));
      await tester.pumpAndSettle();
      expect(find.text('GIA PHẢ'), findsOneWidget);
      expect(find.text('SỰ KIỆN & ĐÓNG GÓP'), findsOneWidget);
      expect(find.text('QUỸ CHUNG & BÁO CÁO'), findsOneWidget);
      expect(find.text('QUẢN TRỊ & CÁ NHÂN'), findsOneWidget);
      expect(find.text('Sự Kiện Giỗ Tổ'), findsOneWidget);
      expect(find.text('Sổ Cái Quỹ Chung'), findsNothing);

      await tester.tap(find.text('QUỸ CHUNG & BÁO CÁO'));
      await tester.pumpAndSettle();
      expect(find.text('Sổ Cái Quỹ Chung'), findsOneWidget);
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

      expect(find.text('Cây Phả Hệ'), findsOneWidget);
      expect(find.text('Sổ Cái Quỹ Chung'), findsNothing);

      await tester.pumpWidget(
        buildShell(
          location: '/reports/members',
          child: const Center(child: Text('Member report')),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Chín Báo Cáo'), findsOneWidget);
      expect(find.text('Cây Phả Hệ'), findsNothing);

      await tester.pumpWidget(
        buildShell(
          location: '/finance/ledger',
          child: const Center(child: Text('Ledger')),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sổ Cái Quỹ Chung'), findsOneWidget);
      expect(find.text('Cây Phả Hệ'), findsNothing);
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
                  title: 'Sổ Cái Quỹ Chung',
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

    expect(find.text('Sổ Cái Quỹ Chung'), findsOneWidget);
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
}
