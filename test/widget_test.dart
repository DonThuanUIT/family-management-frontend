import 'package:familyfund_app/core/router/app_router.dart';
import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/features/genealogy/data/models/branch_models.dart';
import 'package:familyfund_app/features/genealogy/presentation/providers/genealogy_providers.dart';
import 'package:familyfund_app/features/home/presentation/screens/home_screen.dart';
import 'package:familyfund_app/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _TestClanHeadSessionNotifier extends DualRbacSessionNotifier {
  @override
  DualRbacSession build() => const DualRbacSession(
    accountId: 'ACC_TRUONG_TOC',
    memberId: 'MEM_TRUONG_TOC',
    fullName: 'Nguyễn Trọng Hoàng',
    branchName: 'Chi Gốc (Đại Tôn)',
    managedBranchId: 'BR_ROOT',
    globalRoles: {SystemRole.roleClanHead, SystemRole.roleMember},
  );
}

void main() {
  testWidgets(
    'FamilyFundApp renders Welcome screen by default with all auth options',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [initialLocationProvider.overrideWithValue('/welcome')],
          child: const FamilyFundApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Gia Tộc Việt Nam'), findsOneWidget);
      expect(find.text('Tạo cây gia phả mới'), findsOneWidget);
      expect(find.text('Nhập mã gia phả dòng họ'), findsOneWidget);
      expect(find.text('Đăng nhập ngay'), findsOneWidget);
      expect(
        find.text('Trang nghiêm • Kế thừa • Muôn đời thịnh vượng'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'FamilyFundApp renders HomeScreen with HeritageNavBar for authenticated users',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialLocationProvider.overrideWithValue('/home'),
            dualRbacSessionProvider.overrideWith(
              _TestClanHeadSessionNotifier.new,
            ),
            branchTreeProvider.overrideWith(
              (ref) => Future.value(
                const BranchTreeNodeDto(
                  branchId: 'BR_ROOT',
                  clanId: 'CLAN_NGUYEN',
                  branchName: 'Chi Gốc (Đại Tôn)',
                  clanName: 'Dòng Họ Nguyễn Việt Nam',
                  generationLevel: 1,
                  representativeId: 'MEM_TRUONG_TOC',
                  representativeName: 'Nguyễn Trọng Hoàng',
                  memberCount: 1,
                  children: [],
                ),
              ),
            ),
            branchMembersProvider('BR_ROOT')
                .overrideWith((ref) => Future.value(const [])),
          ],
          child: const FamilyFundApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Sổ Cái'), findsWidgets);
      expect(find.text('Bảo Vật'), findsWidgets);
    },
  );
}
