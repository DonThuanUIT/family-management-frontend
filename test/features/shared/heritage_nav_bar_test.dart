import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/features/shared/presentation/widgets/heritage_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _NavRbacNotifier extends DualRbacSessionNotifier {
  final DualRbacSession _fixed;
  _NavRbacNotifier(this._fixed);

  @override
  DualRbacSession build() => _fixed;
}

const _kClanHeadNavSession = DualRbacSession(
  accountId: 'ACC_TRUONG_TOC',
  memberId: 'MEM_TRUONG_TOC',
  fullName: 'Nguyễn Trọng Hoàng',
  branchName: 'Chi Gốc (Đại Tôn)',
  globalRoles: {SystemRole.roleClanHead, SystemRole.roleMember},
);

const _kMemberNavSession = DualRbacSession(
  accountId: 'ACC_MAI_ANH',
  memberId: 'MEM_MAI_ANH',
  fullName: 'Nguyễn Thị Mai Anh',
  branchName: 'Chi 2 - Nhánh Giáp',
  globalRoles: {SystemRole.roleMember},
);

void main() {
  Widget buildNavBar({
    required String currentRoute,
    DualRbacSession session = _kClanHeadNavSession,
  }) {
    return ProviderScope(
      overrides: [
        dualRbacSessionProvider.overrideWith(() => _NavRbacNotifier(session)),
      ],
      child: MaterialApp(
        home: Scaffold(
          appBar: HeritageNavBar(currentRoute: currentRoute),
          body: const SizedBox.expand(),
        ),
      ),
    );
  }

  testWidgets(
    'HeritageNavBar renders all 5 nav options without clipping on 1280px desktop',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildNavBar(currentRoute: '/clan-invites'));
      await tester.pumpAndSettle();

      // Verify all 5 nav items are visible and rendered
      expect(find.text('Sổ Cái Tài Chính'), findsOneWidget);
      expect(find.text('Kho Bảo Vật'), findsOneWidget);
      expect(find.text('Sự Kiện Giỗ Tổ'), findsOneWidget);
      expect(find.text('Cây Phả Hệ'), findsOneWidget);
      expect(find.text('Cấp Mã Mời'), findsOneWidget);

      // Static Niêm Phong 2026 badge removed (#271)
      expect(find.text('Niêm Phong 2026'), findsNothing);
    },
  );

  testWidgets(
    'HeritageNavBar adapts cleanly on 1150px laptop without covering Cấp Mã Mời',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1150, 750);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildNavBar(currentRoute: '/clan-invites'));
      await tester.pumpAndSettle();

      // All 5 options are present
      expect(find.text('Sổ Cái Tài Chính'), findsOneWidget);
      expect(find.text('Kho Bảo Vật'), findsOneWidget);
      expect(find.text('Sự Kiện Giỗ Tổ'), findsOneWidget);
      expect(find.text('Cây Phả Hệ'), findsOneWidget);
      expect(find.text('Cấp Mã Mời'), findsOneWidget);

      // Verify no RenderFlex overflow
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HeritageNavBar uses short labels smoothly on 1000px tablet viewport',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1000, 750);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildNavBar(currentRoute: '/clan-invites'));
      await tester.pumpAndSettle();

      // Uses short labels on < 1100px
      expect(find.text('Sổ Cái'), findsOneWidget);
      expect(find.text('Bảo Vật'), findsOneWidget);
      expect(find.text('Sự Kiện'), findsOneWidget);
      expect(find.text('Phả Hệ'), findsOneWidget);
      expect(find.text('Mã Mời'), findsOneWidget);

      // Static 2026 badge removed (#271)
      expect(find.text('2026'), findsNothing);

      // Verify no RenderFlex overflow
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HeritageNavBar on mobile 390px hides top nav items for bottom nav bar',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dualRbacSessionProvider.overrideWith(
              () => _NavRbacNotifier(_kClanHeadNavSession),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              appBar: const HeritageNavBar(currentRoute: '/clan-invites'),
              bottomNavigationBar: const HeritageBottomNavBar(
                currentRoute: '/clan-invites',
              ),
              body: const SizedBox.expand(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // On mobile top bar: Brand + Profile avatar only
      expect(find.text('FamilyFund'), findsOneWidget);
      // Bottom bar has Mã Mời
      expect(find.text('Mã Mời'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HeritageNavBar and HeritageBottomNavBar hide restricted items for plain ROLE_MEMBER',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        buildNavBar(
          currentRoute: '/contributions/my-history',
          session: _kMemberNavSession,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Lịch Sử Đóng Góp'), findsOneWidget);
      expect(find.text('Đóng Góp VietQR'), findsOneWidget);
      expect(find.text('Sổ Cái Tài Chính'), findsNothing);
      expect(find.text('Cấp Mã Mời'), findsNothing);

      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            dualRbacSessionProvider.overrideWith(
              () => _NavRbacNotifier(_kMemberNavSession),
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              appBar: const HeritageNavBar(
                currentRoute: '/contributions/online',
              ),
              bottomNavigationBar: const HeritageBottomNavBar(
                currentRoute: '/contributions/online',
              ),
              body: const SizedBox.expand(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Lịch Sử'), findsOneWidget);
      expect(find.text('Đóng Góp'), findsOneWidget);
      expect(find.text('Mã Mời'), findsNothing);
      expect(find.text('Sổ Cái'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HeritageNavBar handles whitespace fullName safely and resolves /reports/* titles (#271)',
    (WidgetTester tester) async {
      expect(resolveHeritageRouteTitle('/reports'), 'Trung Tâm Báo Cáo');
      expect(
        resolveHeritageRouteTitle('/reports/genealogy'),
        'Báo Cáo Cây Phả Hệ',
      );
      expect(
        resolveHeritageRouteTitle('/reports/members'),
        'Báo Cáo Danh Sách Thành Viên',
      );
      expect(
        resolveHeritageRouteTitle('/reports/task-progress'),
        'Báo Cáo Tiến Độ Công Việc',
      );
      expect(
        resolveHeritageRouteTitle('/reports/attendance'),
        'Báo Cáo Tham Dự Sự Kiện',
      );

      await tester.pumpWidget(
        buildNavBar(
          currentRoute: '/reports/members',
          session: const DualRbacSession(
            accountId: 'ACC_WS',
            memberId: 'MEM_WS',
            fullName: '   ',
            branchName: 'Chi Gốc',
            globalRoles: {SystemRole.roleMember},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('T'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
