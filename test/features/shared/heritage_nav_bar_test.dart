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
      expect(find.text('Tiếp nhận đóng góp'), findsOneWidget);
      expect(find.text('Tài sản chung'), findsOneWidget);
      expect(find.text('Sự kiện dòng họ'), findsOneWidget);
      expect(find.text('Cây gia phả'), findsOneWidget);
      expect(find.text('Cấp mã mời'), findsOneWidget);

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
      expect(find.text('Tiếp nhận đóng góp'), findsOneWidget);
      expect(find.text('Tài sản chung'), findsOneWidget);
      expect(find.text('Sự kiện dòng họ'), findsOneWidget);
      expect(find.text('Cây gia phả'), findsOneWidget);
      expect(find.text('Cấp mã mời'), findsOneWidget);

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
      expect(find.text('Thu quỹ'), findsOneWidget);
      expect(find.text('Tài sản'), findsOneWidget);
      expect(find.text('Sự kiện'), findsOneWidget);
      expect(find.text('Gia phả'), findsOneWidget);
      expect(find.text('Mã mời'), findsOneWidget);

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
      expect(find.text('Mã mời'), findsOneWidget);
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

      expect(find.text('Lịch sử đóng góp'), findsOneWidget);
      expect(find.text('Đóng góp VietQR'), findsOneWidget);
      expect(find.text('Tiếp nhận đóng góp'), findsNothing);
      expect(find.text('Cấp mã mời'), findsNothing);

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

      expect(find.text('Lịch sử'), findsOneWidget);
      expect(find.text('Đóng góp'), findsOneWidget);
      expect(find.text('Mã mời'), findsNothing);
      expect(find.text('Thu quỹ'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HeritageNavBar handles whitespace fullName safely and resolves /reports/* titles (#271)',
    (WidgetTester tester) async {
      expect(resolveHeritageRouteTitle('/reports'), 'Báo cáo');
      expect(
        resolveHeritageRouteTitle('/reports/genealogy'),
        'Báo cáo cây gia phả',
      );
      expect(
        resolveHeritageRouteTitle('/reports/members'),
        'Báo cáo danh sách thành viên',
      );
      expect(
        resolveHeritageRouteTitle('/reports/task-progress'),
        'Báo cáo tiến độ công việc',
      );
      expect(
        resolveHeritageRouteTitle('/reports/attendance'),
        'Báo cáo đăng ký tham dự',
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

  testWidgets(
    'S4-05 (#312): HeritageNavBar PopupMenu exposes US-59/US-60 finance routes by role on Desktop (1280px) and Mobile (390px)',
    (WidgetTester tester) async {
      const treasurerSession = DualRbacSession(
        accountId: 'ACC_TR_NAV',
        memberId: 'MEM_TR_NAV',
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

      // 1. Desktop (1280x800) with ROLE_CLAN_HEAD renders top nav cleanly without overflow
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        buildNavBar(
          currentRoute: '/finance/disbursements/review?requestId=REQ_1',
          session: _kClanHeadNavSession,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tiếp nhận đóng góp'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 2. Mobile (390x844) with ROLE_CLAN_HEAD on /finance/disbursements/review?requestId=REQ_1
      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpWidget(
        buildNavBar(
          currentRoute: '/finance/disbursements/review?requestId=REQ_1',
          session: _kClanHeadNavSession,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Tài khoản & Điều hướng'));
      await tester.pumpAndSettle();
      expect(find.text('Đề xuất chi quỹ chung'), findsOneWidget);
      expect(find.text('Duyệt chi quỹ chung'), findsOneWidget);
      expect(find.text('Duyệt điều chỉnh sổ quỹ'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Close popup menu
      Navigator.of(tester.element(find.text('Đề xuất chi quỹ chung'))).pop();
      await tester.pumpAndSettle();

      // 3. Mobile (390x844) with EventTreasurer
      await tester.pumpWidget(
        KeyedSubtree(
          key: UniqueKey(),
          child: buildNavBar(
            currentRoute: '/finance/disbursements/propose',
            session: treasurerSession,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Tài khoản & Điều hướng'));
      await tester.pumpAndSettle();
      expect(find.text('Đề xuất chi quỹ chung'), findsOneWidget);
      expect(find.text('Duyệt chi quỹ chung'), findsNothing);
      expect(find.text('Duyệt điều chỉnh sổ quỹ'), findsNothing);
      expect(tester.takeException(), isNull);

      Navigator.of(tester.element(find.text('Đề xuất chi quỹ chung'))).pop();
      await tester.pumpAndSettle();

      // 4. Mobile (390x844) with plain ROLE_MEMBER
      await tester.pumpWidget(
        KeyedSubtree(
          key: UniqueKey(),
          child: buildNavBar(
            currentRoute: '/finance/ledger',
            session: _kMemberNavSession,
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
}
