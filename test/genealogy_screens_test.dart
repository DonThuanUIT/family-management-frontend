import 'features/auth/my_profile_screen_test.dart'
    show FakeProfileRemoteDataSource;

import 'package:familyfund_app/features/auth/data/datasources/profile_remote_datasource.dart';

import 'dart:async';

import 'package:familyfund_app/features/genealogy/data/models/member_demographics_models.dart';
import 'package:familyfund_app/core/router/app_router.dart';
import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/features/auth/data/models/auth_models.dart';
import 'package:familyfund_app/features/auth/presentation/providers/auth_state_provider.dart';
import 'package:familyfund_app/features/genealogy/data/models/branch_models.dart';
import 'package:familyfund_app/features/genealogy/data/models/privacy_setting_models.dart';
import 'package:familyfund_app/features/genealogy/data/repositories/genealogy_repository_impl.dart';
import 'package:familyfund_app/features/genealogy/domain/entities/family_branch.dart';
import 'package:familyfund_app/features/genealogy/domain/repositories/genealogy_repository.dart';
import 'package:familyfund_app/features/genealogy/presentation/providers/genealogy_providers.dart';
import 'package:familyfund_app/features/genealogy/presentation/screens/edit_root_branch_screen.dart';
import 'package:familyfund_app/features/genealogy/presentation/screens/privacy_settings_screen.dart';
import 'package:familyfund_app/features/home/presentation/screens/home_screen.dart';
import 'package:familyfund_app/features/home/presentation/widgets/genealogy_tree_skeleton.dart';
import 'package:familyfund_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class MockAuthNotifier extends AuthNotifier {
  final AuthState _initial;
  MockAuthNotifier(this._initial);

  @override
  AuthState build() => _initial;
}

class _ClanHeadSession extends DualRbacSessionNotifier {
  @override
  DualRbacSession build() => const DualRbacSession(
    accountId: 'ACC_TRUONG_TOC',
    memberId: 'MEM_TRUONG_TOC',
    fullName: 'Nguyễn Trọng Hoàng',
    branchName: 'Chi Gốc',
    globalRoles: {SystemRole.roleClanHead},
  );
}

final kTestRootBranch = FamilyBranchDetail(
  branchId: 'BR_ROOT',
  clanId: 'CLAN_DEFAULT',
  clanName: 'Dòng Họ Nguyễn Việt Nam',
  branchName: 'Chi Gốc (Đại Tôn)',
  generationLevel: 1,
  representativeId: 'MEM_TRUONG_TOC',
  representativeName: 'Nguyễn Trọng Hoàng',
  description:
      'Chi nhánh gốc khởi lập gia phả dòng họ, nơi quy tụ toàn thể con cháu.',
  createdAt: DateTime(2026, 1, 1),
);

class FakeGenealogyRepository implements GenealogyRepository {
  @override
  Future<void> updateContact(String id, MemberContactRequest request) async =>
      throw UnimplementedError('Contact writes not used by this fixture');
  @override
  Future<void> createMember(
    String id,
    CreateMemberProfileRequest request,
  ) async =>
      throw UnimplementedError('Member creation not used by this fixture');

  @override
  Future<void> updateDemographics(
    String memberId,
    MemberDemographicsRequest request,
  ) async {
    throw UnimplementedError();
  }

  @override
  Future<void> updateLifeStatus({
    required String memberId,
    required UpdateLifeStatusRequestDto request,
  }) async {
    throw UnimplementedError(
      'This fixture does not exercise life status updates.',
    );
  }

  MemberPrivacySettingDto _privacySettings = const MemberPrivacySettingDto(
    memberId: 'MEM_TRUONG_TOC',
    shareDateOfBirth: false,
    sharePhoneNumber: false,
    shareEmail: false,
  );

  @override
  Future<FamilyBranchDetail> getRootBranch() async => kTestRootBranch;

  @override
  Future<FamilyBranchDetail> updateRootBranch(
    UpdateRootBranchRequestDto request,
  ) async => kTestRootBranch;

  @override
  Future<BranchTreeNodeDto> getBranchTree() async => kTestBranchTree;

  @override
  Future<List<BranchMemberItem>> getBranchMembers(String branchId) async =>
      kTestChi2Members;

  @override
  Future<List<BranchMemberItem>> getClanMembers() async => kTestChi2Members;

  @override
  Future<MemberPrivacySettingDto> getMyPrivacySettings() async =>
      _privacySettings;

  @override
  Future<MemberPrivacySettingDto> updateMyPrivacySettings(
    UpdateMemberPrivacySettingRequestDto request,
  ) async {
    _privacySettings = _privacySettings.copyWith(
      shareDateOfBirth: request.shareDateOfBirth,
      sharePhoneNumber: request.sharePhoneNumber,
      shareEmail: request.shareEmail,
    );
    return _privacySettings;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const kTestBranchTree = BranchTreeNodeDto(
  branchId: 'BR_ROOT',
  clanId: 'CLAN_DEFAULT',
  branchName: 'Chi Gốc (Đại Tôn)',
  clanName: 'Dòng Họ Nguyễn Việt Nam',
  generationLevel: 1,
  representativeId: 'MEM_TRUONG_TOC',
  representativeName: 'Nguyễn Trọng Hoàng',
  memberCount: 1,
  children: [
    BranchTreeNodeDto(
      branchId: 'BR_CHI_2',
      clanId: 'CLAN_DEFAULT',
      branchName: 'Chi 2 - Nhánh Giáp',
      clanName: 'Dòng Họ Nguyễn Việt Nam',
      generationLevel: 2,
      parentBranchId: 'BR_ROOT',
      representativeId: 'MEM_TRUONG_CHI',
      representativeName: 'Nguyễn Văn An',
      memberCount: 2,
      children: [],
    ),
  ],
);

const kTestChi2Members = [
  BranchMemberItem(
    memberId: 'MEM_TRUONG_CHI',
    fullName: 'Nguyễn Văn An',
    generation: 2,
    birthDeathInfo: 'Sinh 1978',
    roleInBranch: 'Trưởng Chi 2',
    isActivated: true,
  ),
  BranchMemberItem(
    memberId: 'MEM_MAI_ANH',
    fullName: 'Nguyễn Thị Mai Anh',
    generation: 3,
    birthDeathInfo: 'Sinh 1992',
    roleInBranch: 'Thành viên • Đời 3',
    gender: 'female',
    isActivated: true,
  ),
];

void main() {
  testWidgets(
    'EditRootBranchScreen renders correctly with form fields and Task #16 elements',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialLocationProvider.overrideWithValue('/branches/root/edit'),
            dualRbacSessionProvider.overrideWith(_ClanHeadSession.new),
            genealogyRepositoryProvider.overrideWithValue(
              FakeGenealogyRepository(),
            ),
          ],
          child: const FamilyFundApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Kiểm tra màn hình xuất hiện
      expect(find.byType(EditRootBranchScreen), findsOneWidget);

      // Kiểm tra tiêu đề và huy hiệu Thủy tổ Đời 1
      expect(find.text('Biểu Mẫu Chỉnh Sửa Nhánh Gốc'), findsOneWidget);
      expect(find.text('CỤ KHỞI TỔ • ĐỜI 1'), findsOneWidget);
      expect(find.text('Thông tin cố định của chi gốc'), findsOneWidget);

      // Kiểm tra các trường dữ liệu
      expect(find.text('Tên Nhánh Gốc'), findsOneWidget);
      expect(find.text('Mã Khởi Tổ / Người Đại Diện'), findsOneWidget);
      expect(find.text('Lược Sử & Ghi Chú Từ Đường'), findsOneWidget);

      // Kiểm tra nút hành động
      final saveButton = find.text('Lưu Thay Đổi Nhánh Gốc');
      expect(saveButton, findsOneWidget);
      expect(find.text('Hủy Bỏ'), findsOneWidget);

      // Kiểm tra validation khi xóa trống tên nhánh gốc và bấm Lưu
      final textFields = find.byType(TextFormField);
      expect(textFields, findsNWidgets(2));
      expect(find.byType(DropdownButtonFormField<String>), findsOneWidget);

      // Xóa tên nhánh gốc
      await tester.enterText(textFields.at(0), '');
      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(find.text('Tên nhánh gốc không được để trống'), findsOneWidget);
    },
  );

  testWidgets(
    'HomeScreen dynamically loads branch tree and real members from Backend API without seed data',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialLocationProvider.overrideWithValue('/home'),
            dualRbacSessionProvider.overrideWith(() => _ClanHeadSession()),
            genealogyRepositoryProvider.overrideWithValue(
              FakeGenealogyRepository(),
            ),
            branchTreeProvider.overrideWith(
              (ref) => Future.value(kTestBranchTree),
            ),
            branchMembersProvider('BR_ROOT')
                .overrideWith((ref) => Future.value(const [])),
            branchMembersProvider('BR_CHI_2')
                .overrideWith((ref) => Future.value(kTestChi2Members)),
          ],
          child: const FamilyFundApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);

      // 1. Kiểm tra danh tính người dùng và dòng họ trên Navbar
      expect(find.text('Nguyễn Trọng Hoàng'), findsWidgets);

      // 2. Kiểm tra Nhánh Gốc (Đời 1) và Chi Nhánh 2 từ Database xuất hiện
      expect(find.text('Chi Gốc (Đại Tôn)'), findsWidgets);
      expect(find.text('Chi 2 - Nhánh Giáp'), findsWidgets);

      // 3. Kiểm tra số lượng con cháu trực thuộc trên thẻ Chi (Chi 2 có 1 con cháu ngoài trưởng chi)
      expect(find.text('1 con cháu'), findsWidgets);
      final collapseButton = find.text('Thu Gọn Sơ Đồ');
      expect(collapseButton, findsOneWidget);
      await tester.tap(collapseButton);
      await tester.pumpAndSettle();

      // 4. Mở rộng cây phả hệ để xem các đời tiếp theo
      final expandButton = find.text('Hiện Đầy Đủ Cây (Tất Cả Đời)');
      expect(expandButton, findsOneWidget);
      await tester.tap(expandButton);
      await tester.pumpAndSettle();

      expect(find.text('Thu Gọn Sơ Đồ'), findsOneWidget);

      // 5. Kiểm tra thành viên thực tế của Chi 2: Nguyễn Thị Mai Anh (Đời 3) xuất hiện
      expect(find.text('Nguyễn Thị Mai Anh'), findsOneWidget);
      expect(find.text('Đời 3'), findsWidgets);

      final canvas = find.byType(InteractiveViewer);
      final root = find.byKey(const ValueKey('genealogy-root-card'));
      expect(
        tester.getCenter(root).dx,
        closeTo(tester.getCenter(canvas).dx, 1),
      );

      final controller = tester
          .widget<InteractiveViewer>(canvas)
          .transformationController!;
      await tester.tap(find.byTooltip('Phóng to (+)'));
      await tester.pump();
      expect(controller.value.getMaxScaleOnAxis(), closeTo(1.25, 0.01));
      await tester.tap(find.byTooltip('Căn giữa cây phả hệ'));
      await tester.pump();
      expect(controller.value.getMaxScaleOnAxis(), closeTo(1, 0.01));

      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      expect(
        tester.getCenter(root).dx,
        closeTo(tester.getCenter(canvas).dx, 1),
      );
      expect(tester.getTopLeft(root).dx, greaterThan(0));
      expect(tester.getTopRight(root).dx, lessThan(390));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HomeScreen dynamically highlights Clan Head and pins position when logged in as Nguyen Trong Hoang',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialLocationProvider.overrideWithValue('/home'),
            dualRbacSessionProvider.overrideWith(() => _ClanHeadSession()),
            genealogyRepositoryProvider.overrideWithValue(
              FakeGenealogyRepository(),
            ),
            branchTreeProvider.overrideWith(
              (ref) => Future.value(kTestBranchTree),
            ),
            branchMembersProvider('BR_ROOT')
                .overrideWith((ref) => Future.value(const [])),
            branchMembersProvider('BR_CHI_2')
                .overrideWith((ref) => Future.value(kTestChi2Members)),
            authStateProvider.overrideWith(
              () => MockAuthNotifier(
                const AuthState(
                  status: AuthStatus.authenticated,
                  user: AuthTokenResponseDto(
                    accessToken: 'mock_token',
                    refreshToken: 'mock_refresh',
                    tokenType: 'Bearer',
                    expiresIn: 86400,
                    accountId: 'ACC_TRUONG_TOC',
                    phoneNumber: '0901234567',
                    email: 'truongtoc@gtvn.vn',
                    fullName: 'Nguyễn Trọng Hoàng',
                    clanId: 'CLAN_DEFAULT',
                    memberId: 'MEM_TRUONG_TOC',
                    roles: ['ROLE_CLAN_HEAD', 'ROLE_MEMBER'],
                  ),
                ),
              ),
            ),
          ],
          child: const FamilyFundApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);

      // 1. Kiểm tra Navbar hiển thị Dòng Họ Nguyễn và tên Trưởng tộc
      expect(find.text('DÒNG HỌ NGUYỄN VIỆT NAM'), findsOneWidget);
      expect(find.text('Nguyễn Trọng Hoàng'), findsWidgets);

      // 2. Kiểm tra Thẻ Cụ Khởi Tổ / Trưởng Tộc được tự động ghim huy hiệu "VỊ TRÍ CỦA BẠN • TRƯỞNG TỘC"
      expect(find.text('★ VỊ TRÍ CỦA BẠN • TRƯỞNG TỘC'), findsWidgets);

      // 4. Kiểm tra thành viên thực tế của Chi 2: Nguyễn Thị Mai Anh
      expect(find.text('Nguyễn Thị Mai Anh'), findsOneWidget);
      expect(find.text('Chi 2 - Nhánh Giáp'), findsWidgets);
    },
  );

  testWidgets(
    '[US-25] Màn hình Cài đặt Quyền riêng tư Cá nhân: tải cấu hình, gạt switch và lưu thay đổi thành công',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 1024);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final fakeRepo = FakeGenealogyRepository();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            genealogyRepositoryProvider.overrideWithValue(fakeRepo),
            profileRemoteDataSourceProvider.overrideWithValue(
              FakeProfileRemoteDataSource(),
            ),
            initialLocationProvider.overrideWithValue('/privacy-settings'),
            authStateProvider.overrideWith(
              () => MockAuthNotifier(
                const AuthState(
                  status: AuthStatus.authenticated,
                  user: AuthTokenResponseDto(
                    accessToken: 'mock_token',
                    refreshToken: 'mock_refresh',
                    tokenType: 'Bearer',
                    expiresIn: 86400,
                    accountId: 'ACC_TRUONG_TOC',
                    phoneNumber: '0901234567',
                    email: 'truongtoc@gtvn.vn',
                    fullName: 'Nguyễn Trọng Hoàng',
                    clanId: 'CLAN_DEFAULT',
                    memberId: 'MEM_TRUONG_TOC',
                    roles: ['ROLE_CLAN_HEAD', 'ROLE_MEMBER'],
                  ),
                ),
              ),
            ),
          ],
          child: const FamilyFundApp(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Kiểm tra màn hình PrivacySettingsScreen được hiển thị
      expect(find.byType(PrivacySettingsScreen), findsOneWidget);
      expect(find.text('Ai có thể xem thông tin của bạn?'), findsOneWidget);
      expect(find.text('Tùy chọn chia sẻ thông tin'), findsOneWidget);

      // 2. Mặc định các thông tin đều ở trạng thái "Riêng tư"
      expect(find.text('Ngày sinh riêng tư'), findsWidgets);
      expect(find.text('Số điện thoại riêng tư'), findsOneWidget);
      expect(find.text('Email riêng tư'), findsOneWidget);

      // 3. Tìm Switch ngày sinh và gạt sang BẬT
      final switches = find.byType(Switch);
      expect(switches, findsNWidgets(3));

      await tester.tap(switches.first);
      await tester.pumpAndSettle();

      // 4. Live preview cập nhật hiển thị ngày sinh mẫu '15/05/1990'
      expect(find.text('15/05/1990'), findsOneWidget);

      // 5. Nút "Lưu thay đổi" xuất hiện và có thể bấm
      final saveButton = find.text('Lưu thay đổi');
      expect(saveButton, findsOneWidget);
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      // 6. Kiểm tra thông báo lưu thành công
      expect(
        find.text('Đã lưu cấu hình quyền riêng tư thành công.'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'HomeScreen displays GenealogyTreeSkeleton while branchTreeProvider or branchMembersProvider is loading, then transitions to real tree',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final treeCompleter = Completer<BranchTreeNodeDto>();
      final rootMembersCompleter = Completer<List<BranchMemberItem>>();
      final chi2MembersCompleter = Completer<List<BranchMemberItem>>();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialLocationProvider.overrideWithValue('/home'),
            dualRbacSessionProvider.overrideWith(() => _ClanHeadSession()),
            genealogyRepositoryProvider.overrideWithValue(
              FakeGenealogyRepository(),
            ),
            branchTreeProvider.overrideWith((ref) => treeCompleter.future),
            branchMembersProvider('BR_ROOT')
                .overrideWith((ref) => rootMembersCompleter.future),
            branchMembersProvider('BR_CHI_2')
                .overrideWith((ref) => chi2MembersCompleter.future),
          ],
          child: const FamilyFundApp(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(
        find.byKey(const ValueKey('genealogy-tree-skeleton')),
        findsOneWidget,
      );
      expect(find.text('Chi Gốc (Chi gốc)'), findsNothing);

      treeCompleter.complete(kTestBranchTree);
      await tester.pump(const Duration(milliseconds: 250));

      expect(
        find.byKey(const ValueKey('genealogy-tree-skeleton')),
        findsOneWidget,
      );
      expect(find.text('Chi Gốc (Chi gốc)'), findsNothing);

      rootMembersCompleter.complete(const []);
      chi2MembersCompleter.complete(kTestChi2Members);
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('genealogy-tree-skeleton')),
        findsNothing,
      );
      expect(find.text('Chi Gốc (Đại Tôn)'), findsWidgets);
      expect(find.text('Nguyễn Thị Mai Anh'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'GenealogyTreeSkeleton renders cleanly on 390x844 mobile viewport without overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: GenealogyTreeSkeleton(isWide: false)),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(
        find.byKey(const ValueKey('genealogy-tree-skeleton')),
        findsOneWidget,
      );
      expect(
        find.text('Đang tải cấu trúc cây phả hệ dòng họ...'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HomeScreen places deceased Gen-1 Thuy To on golden Root card and incumbent Truong Toc in Dai Ton branch',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());
      addTearDown(() => tester.view.resetDevicePixelRatio());

      final rootMembersWithAncestor = [
        BranchMemberItem(
          memberId: 'MEM_KHOI_TO',
          fullName: 'Cụ Nguyễn Đức Minh',
          generation: 1,
          roleInBranch: 'Khởi Tổ / Trưởng Tộc',
          status: 'Deceased',
          dateOfBirth: DateTime(1845, 2, 14),
          deathDate: DateTime(1912, 4, 26),
          deathDateLunar: '10/03',
          isActivated: false,
        ),
        BranchMemberItem(
          memberId: 'MEM_TRUONG_TOC',
          fullName: 'Nguyễn Trọng Hoàng',
          generation: 1,
          roleInBranch: 'Trưởng Tộc',
          status: 'Living',
          dateOfBirth: DateTime(1965, 1, 15),
          birthDeathInfo: 'Sinh 1965',
          isActivated: true,
        ),
        BranchMemberItem(
          memberId: 'MEM_ADMIN',
          fullName: 'Nguyễn Minh Quân',
          generation: 2,
          roleInBranch: 'Thành viên Chi Gốc',
          status: 'Living',
          dateOfBirth: DateTime(1982, 8, 19),
          birthDeathInfo: 'Sinh 1982',
          isActivated: true,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialLocationProvider.overrideWithValue('/home'),
            dualRbacSessionProvider.overrideWith(() => _ClanHeadSession()),
            genealogyRepositoryProvider.overrideWithValue(
              FakeGenealogyRepository(),
            ),
            branchTreeProvider.overrideWith(
              (ref) => Future.value(kTestBranchTree),
            ),
            branchMembersProvider('BR_ROOT')
                .overrideWith((ref) => Future.value(rootMembersWithAncestor)),
            branchMembersProvider('BR_CHI_2')
                .overrideWith((ref) => Future.value(kTestChi2Members)),
          ],
          child: const FamilyFundApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Thủy Tổ'), findsOneWidget);
      expect(find.text('Cụ Nguyễn Đức Minh'), findsOneWidget);
      expect(find.text('1845 – 1912'), findsOneWidget);
      expect(find.text('Đời Thứ 1 • Chi gốc'), findsOneWidget);
      expect(find.text('Nguyễn Minh Quân'), findsOneWidget);
      expect(find.text('★ VỊ TRÍ CỦA BẠN • TRƯỞNG TỘC'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HomeScreen aligns different generations onto strictly separated vertical tiers',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1440, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());
      addTearDown(() => tester.view.resetDevicePixelRatio());

      final mixedGenMembers = [
        ...kTestChi2Members,
        const BranchMemberItem(
          memberId: 'MEM_G4',
          fullName: 'Huỳnh đơn thuần',
          generation: 4,
          roleInBranch: 'Đời 4',
          birthDeathInfo: 'Đương sống',
          isActivated: false,
        ),
        const BranchMemberItem(
          memberId: 'MEM_G5',
          fullName: 'Lê Hữu Trung',
          generation: 5,
          roleInBranch: 'Đời 5',
          birthDeathInfo: 'Đương sống',
          isActivated: true,
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialLocationProvider.overrideWithValue('/home'),
            dualRbacSessionProvider.overrideWith(() => _ClanHeadSession()),
            genealogyRepositoryProvider.overrideWithValue(
              FakeGenealogyRepository(),
            ),
            branchTreeProvider.overrideWith(
              (ref) => Future.value(kTestBranchTree),
            ),
            branchMembersProvider('BR_ROOT')
                .overrideWith((ref) => Future.value(const [])),
            branchMembersProvider('BR_CHI_2')
                .overrideWith((ref) => Future.value(mixedGenMembers)),
          ],
          child: const FamilyFundApp(),
        ),
      );
      await tester.pumpAndSettle();

      final chi2Y = tester.getTopLeft(find.text('Nguyễn Văn An')).dy;
      final gen3Y = tester.getTopLeft(find.text('Nguyễn Thị Mai Anh')).dy;
      final gen4Y = tester.getTopLeft(find.text('Huỳnh đơn thuần')).dy;
      final gen5Y = tester.getTopLeft(find.text('Lê Hữu Trung')).dy;

      // Every deeper generation must sit strictly lower than the previous tier!
      expect(gen3Y, greaterThan(chi2Y + 80));
      expect(gen4Y, greaterThan(gen3Y + 80));
      expect(gen5Y, greaterThan(gen4Y + 80));
      expect(tester.takeException(), isNull);
    },
  );
}
