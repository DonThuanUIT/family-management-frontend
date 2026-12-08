import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/features/genealogy/data/models/branch_models.dart';
import 'package:familyfund_app/features/genealogy/data/models/member_demographics_models.dart';
import 'package:familyfund_app/features/genealogy/data/repositories/genealogy_repository_impl.dart';
import 'package:familyfund_app/features/genealogy/domain/repositories/genealogy_repository.dart';
import 'package:familyfund_app/features/genealogy/presentation/widgets/edit_member_demographics_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class DemographicsFake implements GenealogyRepository {
  @override
  Future<void> updateContact(String id, MemberContactRequest request) async =>
      throw UnimplementedError('Contact writes not used by this fixture');
  @override
  Future<void> createMember(
    String id,
    CreateMemberProfileRequest request,
  ) async =>
      throw UnimplementedError('Member creation not used by this fixture');

  int saves = 0;
  bool refreshFails = false;
  MemberDemographicsRequest? lastRequest;
  @override
  Future<void> updateDemographics(
    String memberId,
    MemberDemographicsRequest request,
  ) async {
    saves++;
    lastRequest = request;
  }

  @override
  Future<List<BranchMemberItem>> getBranchMembers(String branchId) async {
    if (saves > 0 && refreshFails) throw Exception('Test refresh failure');
    return [
      BranchMemberItem(
        memberId: 'M',
        fullName: lastRequest?.fullName ?? 'Test Member',
        generation: lastRequest?.generation ?? 3,
        gender: 'other',
        roleInBranch: 'Đời 3',
      ),
    ];
  }

  @override
  Future<List<BranchMemberItem>> getClanMembers() => getBranchMembers('B');
  @override
  Future<BranchTreeNodeDto> getBranchTree() async =>
      BranchTreeNodeDto.fromJson({
        'branchId': 'B',
        'branchName': 'Test Branch',
        'generationLevel': 2,
        'children': [],
      });
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  testWidgets(
    'successful save refreshes data and invokes the HomeScreen callback',
    (tester) async {
      final repo = DemographicsFake();
      var refreshed = false;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [genealogyRepositoryProvider.overrideWithValue(repo)],
          child: MaterialApp(
            home: Scaffold(
              body: EditMemberDemographicsDialog(
                memberId: 'M',
                branchId: 'B',
                branchName: 'Test Branch',
                onUpdated: () async {
                  refreshed = true;
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'Updated');
      await tester.tap(find.text('Lưu'));
      await tester.pumpAndSettle();
      expect(repo.saves, 1);
      expect(repo.lastRequest!.fullName, 'Updated');
      expect(refreshed, true);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('empty name never sends an update', (tester) async {
    final repo = DemographicsFake();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [genealogyRepositoryProvider.overrideWithValue(repo)],
        child: const MaterialApp(
          home: Scaffold(
            body: EditMemberDemographicsDialog(
              memberId: 'M',
              branchId: 'B',
              branchName: 'Test Branch',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '   ');
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(repo.saves, 0);
    expect(find.text('Nhập họ tên từ 1 đến 100 ký tự'), findsOneWidget);
  });

  test('payload has exactly four fields, preserves Other and local date', () {
    final payload = MemberDemographicsRequest(
      fullName: ' Test ',
      dateOfBirth: DateTime(1990, 5, 20),
      gender: 'Other',
      generation: 3,
    ).toJson();
    expect(payload, {
      'fullName': 'Test',
      'dateOfBirth': '1990-05-20',
      'gender': 'Other',
      'generation': 3,
    });
    expect(BranchMemberItem.fromJson({'gender': 'Other'}).gender, 'other');
  });
  test(
    'demographics permission has no ADMIN, name or managed-branch fallback',
    () {
      DualRbacSession session(Set<SystemRole> roles) => DualRbacSession(
        accountId: 'A',
        memberId: 'M',
        fullName: 'Same name',
        branchName: 'B',
        managedBranchId: 'B',
        globalRoles: roles,
      );
      expect(
        session({SystemRole.roleAdmin})
            .canEditMemberDemographics(branchId: 'B', representativeId: 'M'),
        false,
      );
      expect(
        session({SystemRole.roleMember})
            .canEditMemberDemographics(branchId: 'B', representativeId: 'M'),
        false,
      );
      expect(
        session({
          SystemRole.roleBranchHead,
        }).canEditMemberDemographics(branchId: 'B', representativeId: 'OTHER'),
        false,
      );
      expect(
        session({SystemRole.roleBranchHead})
            .canEditMemberDemographics(branchId: 'B', representativeId: 'M'),
        true,
      );
      expect(
        session({SystemRole.roleClanHead})
            .canEditMemberDemographics(branchId: 'B'),
        true,
      );
    },
  );
  for (final width in [390.0, 840.0, 1280.0]) {
    testWidgets(
      'form $width preserves Other and retries refresh without another PUT',
      (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final repo = DemographicsFake()..refreshFails = true;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [genealogyRepositoryProvider.overrideWithValue(repo)],
            child: const MaterialApp(
              home: Scaffold(
                body: EditMemberDemographicsDialog(
                  memberId: 'M',
                  branchId: 'B',
                  branchName: 'Test Branch',
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Khác'), findsOneWidget);
        expect(find.text('Mã thành viên: M'), findsOneWidget);
        await tester.enterText(
          find.byType(TextFormField).first,
          'Changed Member',
        );
        await tester.tap(find.text('Lưu'));
        await tester.pumpAndSettle();
        expect(repo.saves, 1);
        expect(repo.lastRequest!.gender, 'Other');
        expect(find.textContaining('Đã lưu, chưa tải lại'), findsOneWidget);
        await tester.tap(find.text('Tải lại'));
        await tester.pumpAndSettle();
        expect(repo.saves, 1);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
