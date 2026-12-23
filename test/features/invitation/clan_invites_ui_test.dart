import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/features/genealogy/data/models/branch_models.dart';
import 'package:familyfund_app/features/genealogy/presentation/providers/genealogy_providers.dart';
import 'package:familyfund_app/features/invitation/data/models/invitation_management_models.dart';
import 'package:familyfund_app/features/invitation/data/models/position_link_models.dart';
import 'package:familyfund_app/features/invitation/data/repositories/position_link_repository_impl.dart';
import 'package:familyfund_app/features/invitation/domain/repositories/position_link_repository.dart';
import 'package:familyfund_app/features/invitation/presentation/providers/position_link_providers.dart';
import 'package:familyfund_app/features/invitation/presentation/screens/clan_invites_screen.dart';
import 'package:familyfund_app/features/invitation/presentation/widgets/create_general_invite_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/invitation_fixtures.dart';

class MockPositionLinkRepository implements PositionLinkRepository {
  List<PositionLinkItemModel> mockItems = [
    PositionLinkItemModel(
      code: 'LE-CHI2-DOI5-9821',
      branchId: 'chi-2',
      branchName: 'Chi 2',
      generation: 5,
      fullName: 'Lê Hữu Tuấn',
      issuedBy: 'Lê Văn Hùng (Trưởng Chi)',
      createdAt: DateTime(2026, 3, 12),
      isActivated: true,
      shareableUrl: 'https://familyfund.app/join?clan=LE&code=CHI2-DOI5-9821',
    ),
    PositionLinkItemModel(
      code: 'LE-CHI2-DOI5-7731',
      branchId: 'chi-2',
      branchName: 'Chi 2',
      generation: 5,
      fullName: 'Lê Thu Trang',
      issuedBy: 'Lê Văn Hùng',
      createdAt: DateTime(2026, 3, 14),
      isActivated: false,
      shareableUrl: 'https://familyfund.app/join?clan=LE&code=CHI2-DOI5-7731',
    ),
  ];

  @override
  Future<CreateVirtualMemberResponseDto> createVirtualMember({
    required String branchId,
    required CreateVirtualMemberRequestDto request,
  }) async {
    const newCode = 'LE-TEST-DOI5-1234';
    return const CreateVirtualMemberResponseDto(
      member: VirtualMemberDto(
        memberId: 'MEM-TEST',
        fullName: 'Thành viên Test',
        gender: 'Male',
        generation: 5,
        status: 'Living',
        branchId: 'chi-2',
        branchName: 'Chi 2',
        clanId: 'LE',
        isPlaceholder: true,
      ),
      positionLinkCode: PositionLinkCodeDto(
        inviteCode: newCode,
        clanId: 'LE',
        shareableUrl: 'https://familyfund.app/join?clan=LE&code=$newCode',
        targetBranchId: 'chi-2',
        targetMemberId: 'MEM-TEST',
      ),
    );
  }

  @override
  Future<List<PositionLinkItemModel>> getIssuedPositionLinks() async {
    return mockItems;
  }

  @override
  Future<PositionLinkPreviewDto> getPositionLinkPreview(
    String inviteCode,
  ) async {
    return PositionLinkPreviewDto(
      inviteCode: inviteCode,
      clanId: 'LE',
      clanName: 'Dòng Họ Lê',
      branchId: 'chi-2',
      branchName: 'Chi 2',
      memberId: 'MEM-002',
      fullName: 'Lê Thu Trang',
      generation: 5,
    );
  }

  @override
  Future<ClaimPositionResponseDto> claimPosition({
    required String inviteCode,
    required ClaimPositionRequestDto request,
  }) async {
    return ClaimPositionResponseDto(
      accountId: 'ACC-002',
      memberId: 'MEM-002',
      clanId: 'LE',
      clanName: 'Dòng Họ Lê',
      branchId: 'chi-2',
      branchName: 'Chi 2',
      phoneNumber: request.phoneNumber,
      fullName: 'Lê Thu Trang',
      generation: 5,
      roles: const ['ROLE_MEMBER'],
      accountStatus: 'Active',
      inviteCode: inviteCode,
    );
  }

  @override
  Future<PositionLinkItemModel> createGeneralInvite(
    CreateGeneralInviteRequestDto request,
  ) async {
    throw UnimplementedError();
  }

  @override
  Future<void> deactivateInvite(String inviteCode) async {}

  @override
  Future<PositionLinkItemModel> updateInvite(
    String inviteCode,
    UpdateInvitationRequestDto request,
  ) async {
    throw UnimplementedError();
  }

  @override
  Future<PositionLinkItemModel> regenerateInvite(
    String inviteCode, {
    UpdateInvitationRequestDto? request,
  }) async {
    throw UnimplementedError();
  }
}

void main() {
  testWidgets('ClanInvitesScreen renders desktop elements properly', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final mockRepo = MockPositionLinkRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          positionLinkRepositoryProvider.overrideWithValue(mockRepo),
          branchTreeProvider.overrideWith((ref) async => invitationBranch),
        ],
        child: const MaterialApp(home: ClanInvitesScreen()),
      ),
    );

    await tester.pumpAndSettle();

    // Check header & titles
    expect(find.text('Cấp Mã Mời & Khởi Tạo Hồ Sơ Gia Phả'), findsOneWidget);
    expect(find.text('Tạo Mã Liên Kết Thành Viên Mới'), findsOneWidget);
    expect(find.text('CƠ CẤU VỊ TRÍ CÂY'), findsOneWidget);
    expect(find.text('Danh Sách Mã Liên Kết Đã Phát Hành'), findsOneWidget);

    // Check specific table row contents
    expect(find.text('LE-CHI2-DOI5-9821'), findsOneWidget);
    expect(find.text('Lê Hữu Tuấn'), findsWidgets);
    expect(find.text('✓ Đã Kích Hoạt'), findsWidgets);
    expect(find.text('Chờ Kích Hoạt'), findsWidgets);
  });

  testWidgets('ClanInvitesScreen renders mobile elements properly', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final mockRepo = MockPositionLinkRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          positionLinkRepositoryProvider.overrideWithValue(mockRepo),
          branchTreeProvider.overrideWith((ref) async => invitationBranch),
        ],
        child: const MaterialApp(home: ClanInvitesScreen()),
      ),
    );

    await tester.pumpAndSettle();

    // Check mobile card list renders items
    expect(find.text('Cấp Mã Mời & Khởi Tạo Hồ Sơ Gia Phả'), findsOneWidget);
    expect(find.text('LE-CHI2-DOI5-9821'), findsOneWidget);
    expect(find.text('LE-CHI2-DOI5-7731'), findsOneWidget);
  });

  group('S4-16 (#351): ROLE_BRANCH_HEAD subtree scoping on ClanInvitesScreen', () {
    const branchHeadSession = DualRbacSession(
      accountId: 'ACC_BH_CHI2',
      memberId: 'MEM_BH_CHI2',
      fullName: 'Lê Văn Hùng',
      branchName: 'Chi 2',
      managedBranchId: 'BR_CHI_2',
      globalRoles: {SystemRole.roleBranchHead, SystemRole.roleMember},
    );
    const clanHeadSession = DualRbacSession(
      accountId: 'ACC_CLAN_HEAD',
      memberId: 'MEM_CLAN_HEAD',
      fullName: 'Trưởng Tộc',
      branchName: 'Chi Gốc',
      globalRoles: {SystemRole.roleClanHead, SystemRole.roleMember},
    );
    const adminSession = DualRbacSession(
      accountId: 'ACC_ADMIN',
      memberId: '',
      fullName: 'Admin',
      branchName: '',
      globalRoles: {SystemRole.roleAdmin},
    );
    const memberSession = DualRbacSession(
      accountId: 'ACC_MEMBER',
      memberId: 'MEM_1',
      fullName: 'Thành viên',
      branchName: 'Chi 1',
      globalRoles: {SystemRole.roleMember},
    );

    const fourNodeTree = BranchTreeNodeDto(
      clanId: 'CLAN_1',
      clanName: 'Dòng Họ Lê',
      branchId: 'BR_ROOT',
      branchName: 'Chi Gốc (Đại Tôn)',
      generationLevel: 1,
      memberCount: 10,
      children: [
        BranchTreeNodeDto(
          clanId: 'CLAN_1',
          clanName: 'Dòng Họ Lê',
          branchId: 'BR_CHI_1',
          branchName: 'Chi 1 - Nhánh Giáp',
          generationLevel: 2,
          memberCount: 4,
          parentBranchId: 'BR_ROOT',
        ),
        BranchTreeNodeDto(
          clanId: 'CLAN_1',
          clanName: 'Dòng Họ Lê',
          branchId: 'BR_CHI_2',
          branchName: 'Chi 2 - Nhánh Ất',
          generationLevel: 2,
          memberCount: 6,
          parentBranchId: 'BR_ROOT',
          representativeId: 'MEM_BH_CHI2',
          representativeName: 'Lê Văn Hùng',
          children: [
            BranchTreeNodeDto(
              clanId: 'CLAN_1',
              clanName: 'Dòng Họ Lê',
              branchId: 'BR_CHI_2_SUB',
              branchName: 'Phân Chi 2.1',
              generationLevel: 3,
              memberCount: 3,
              parentBranchId: 'BR_CHI_2',
            ),
          ],
        ),
      ],
    );

    test('DualRbacSession exposes isBranchScopedForInvitations and canCreateClanWideGeneralInvite accurately', () {
      expect(branchHeadSession.isBranchScopedForInvitations, isTrue);
      expect(branchHeadSession.canCreateClanWideGeneralInvite, isFalse);

      expect(clanHeadSession.isBranchScopedForInvitations, isFalse);
      expect(clanHeadSession.canCreateClanWideGeneralInvite, isTrue);

      expect(adminSession.isBranchScopedForInvitations, isFalse);
      expect(adminSession.canCreateClanWideGeneralInvite, isTrue);

      expect(memberSession.isBranchScopedForInvitations, isFalse);
      expect(memberSession.canCreateClanWideGeneralInvite, isFalse);
    });

    test('filterBranchTreeForSession restricts ROLE_BRANCH_HEAD to managed subtree only', () {
      final scoped = filterBranchTreeForSession(
        fourNodeTree,
        branchHeadSession,
      );
      expect(scoped.map((b) => b.id).toList(), ['BR_CHI_2', 'BR_CHI_2_SUB']);

      final full = filterBranchTreeForSession(fourNodeTree, clanHeadSession);
      expect(full.map((b) => b.id).toList(), [
        'BR_ROOT',
        'BR_CHI_1',
        'BR_CHI_2',
        'BR_CHI_2_SUB',
      ]);
    });

    testWidgets(
      'ClanInvitesScreen filters branches, issued codes, and general invite dialog for ROLE_BRANCH_HEAD',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final mockRepo = MockPositionLinkRepository()
          ..mockItems = [
            PositionLinkItemModel(
              code: 'CODE_ROOT_1',
              branchId: 'BR_ROOT',
              branchName: 'Chi Gốc (Đại Tôn)',
              generation: 2,
              fullName: 'Thành Viên Gốc',
              issuedBy: 'Trưởng Tộc',
              createdAt: DateTime(2026, 4, 1),
              isActivated: false,
              shareableUrl: 'https://familyfund.app/join?code=CODE_ROOT_1',
            ),
            PositionLinkItemModel(
              code: 'CODE_CHI1_1',
              branchId: 'BR_CHI_1',
              branchName: 'Chi 1 - Nhánh Giáp',
              generation: 3,
              fullName: 'Thành Viên Chi 1',
              issuedBy: 'Trưởng Chi 1',
              createdAt: DateTime(2026, 4, 2),
              isActivated: false,
              shareableUrl: 'https://familyfund.app/join?code=CODE_CHI1_1',
            ),
            PositionLinkItemModel(
              code: 'CODE_CHI2_1',
              branchId: 'BR_CHI_2',
              branchName: 'Chi 2 - Nhánh Ất',
              generation: 3,
              fullName: 'Thành Viên Chi 2',
              issuedBy: 'Lê Văn Hùng',
              createdAt: DateTime(2026, 4, 3),
              isActivated: false,
              shareableUrl: 'https://familyfund.app/join?code=CODE_CHI2_1',
            ),
            PositionLinkItemModel(
              code: 'CODE_CHI2_SUB_1',
              branchId: 'BR_CHI_2_SUB',
              branchName: 'Phân Chi 2.1',
              generation: 4,
              fullName: 'Thành Viên Phân Chi 2.1',
              issuedBy: 'Lê Văn Hùng',
              createdAt: DateTime(2026, 4, 4),
              isActivated: true,
              shareableUrl: 'https://familyfund.app/join?code=CODE_CHI2_SUB_1',
            ),
          ];

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              dualRbacSessionProvider.overrideWith(
                () => _FixedRbacSessionNotifier(branchHeadSession),
              ),
              positionLinkRepositoryProvider.overrideWithValue(mockRepo),
              branchTreeProvider.overrideWith((ref) async => fourNodeTree),
            ],
            child: const MaterialApp(home: ClanInvitesScreen()),
          ),
        );
        await tester.pumpAndSettle();

        // Only codes in BR_CHI_2 and BR_CHI_2_SUB are shown
        expect(find.text('CODE_CHI2_1'), findsOneWidget);
        expect(find.text('CODE_CHI2_SUB_1'), findsOneWidget);
        expect(find.text('CODE_ROOT_1'), findsNothing);
        expect(find.text('CODE_CHI1_1'), findsNothing);

        // Provider availableBranches only contains BR_CHI_2 and BR_CHI_2_SUB
        final element = tester.element(find.byType(ClanInvitesScreen));
        final container = ProviderScope.containerOf(element);
        expect(
          container
              .read(clanInvitesProvider)
              .availableBranches
              .map((b) => b.id)
              .toList(),
          ['BR_CHI_2', 'BR_CHI_2_SUB'],
        );

        // Open CreateGeneralInviteDialog and verify clan-wide option is omitted
        final createGeneralBtn = find.text('Tạo Mã Mới');
        await tester.ensureVisible(createGeneralBtn);
        await tester.tap(createGeneralBtn);
        await tester.pumpAndSettle();

        expect(find.byType(CreateGeneralInviteDialog), findsOneWidget);
        expect(
          find.text('🏛️ Toàn Tộc (Chi Gốc / Tất cả các nhánh)'),
          findsNothing,
        );
        expect(find.text('🌿 Chi 2 - Nhánh Ất'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });
}

class _FixedRbacSessionNotifier extends DualRbacSessionNotifier {
  final DualRbacSession _session;

  _FixedRbacSessionNotifier(this._session);

  @override
  DualRbacSession build() => _session;
}
