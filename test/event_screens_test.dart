import 'package:dio/dio.dart';
import 'package:familyfund_app/core/network/dio_client.dart';
import 'package:familyfund_app/core/router/app_router.dart';
import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/features/event/presentation/screens/event_list_screen.dart';
import 'package:familyfund_app/features/event/presentation/widgets/create_event_sheet.dart';
import 'package:familyfund_app/features/genealogy/data/models/branch_models.dart';
import 'package:familyfund_app/features/genealogy/presentation/providers/genealogy_providers.dart';
import 'package:familyfund_app/features/shared/presentation/widgets/heritage_nav_bar.dart';
import 'package:familyfund_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/event_fixtures.dart';

class _EventTestSession extends DualRbacSessionNotifier {
  @override
  DualRbacSession build() => const DualRbacSession(
    accountId: 'ACC_TEST',
    memberId: 'MEM_TEST',
    fullName: 'Người kiểm thử',
    branchName: 'Chi kiểm thử',
    globalRoles: {SystemRole.roleClanHead},
  );
}

Dio _eventTestDio() => Dio()
  ..interceptors.add(
    InterceptorsWrapper(
      onRequest: (request, handler) {
        final path = request.path;
        final Object? data;
        if (path == 'events') {
          data = testEvents.map((event) => event.toJson()).toList();
        } else if (path == 'branches/tree') {
          data = {
            'branchId': 'BR_TEST',
            'clanName': 'Vũ Tộc Tiên Lạc',
            'children': [],
          };
        } else if (path.endsWith('/notifications')) {
          data = [];
        } else if (path.startsWith('events/') &&
            !path.endsWith('/registrations/me')) {
          final eventId = path.split('/').last;
          final event = testEvents.firstWhere(
            (event) => event.eventId == eventId,
          );
          data = {
            ...event.toJson(),
            'personnel': event.personnel
                .map((member) => member.toJson())
                .toList(),
          };
        } else {
          data = null;
        }
        handler.resolve(
          Response(
            requestOptions: request,
            data: {'success': true, 'data': data},
          ),
        );
      },
    ),
  );

void main() {
  late Dio dio;
  setUp(() => dio = _eventTestDio());
  tearDown(() => dio.close());
  testWidgets(
    'EventListScreen renders HeritageNavBar, hero KPI bar, search bar and event cards',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialLocationProvider.overrideWithValue('/events'),
            dioClientProvider.overrideWithValue(dio),
            dualRbacSessionProvider.overrideWith(_EventTestSession.new),
          ],
          child: const FamilyFundApp(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Navigation & Clan Header
      expect(find.byType(EventListScreen), findsOneWidget);
      expect(find.byType(HeritageNavBar), findsOneWidget);
      expect(find.text('Thu quỹ'), findsWidgets);
      expect(find.text('Tài sản'), findsWidgets);
      expect(find.text('SỰ KIỆN DÒNG HỌ'), findsOneWidget);
      expect(find.text('Vũ Tộc Tiên Lạc'), findsOneWidget);

      // 2. Hero KPI metrics
      expect(find.text('Kế hoạch sự kiện'), findsOneWidget);
      expect(find.text('• 2026'), findsOneWidget);
      expect(find.text('Đang Mở'), findsOneWidget);
      expect(find.text('Dự Toán'), findsWidgets);
      expect(find.text('Hoàn Thành Việc'), findsOneWidget);
      expect(find.text('94.8%'), findsNothing);

      // 3. Search & Quick Action Bar
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('Tạo Sự Kiện Mới'), findsWidgets);
      expect(find.textContaining('Tất cả'), findsOneWidget);
      expect(find.text('Đang mở đăng ký'), findsWidgets);

      // 4. Events Feed
      expect(find.text('Đại Lễ Giỗ Tiền Tổ & Thượng Điền'), findsOneWidget);
      expect(find.text('Khánh Thành Nhà Bia Tiên Liệt'), findsOneWidget);
      expect(find.text('Lễ Mừng Thọ & Khen Thưởng Khuyến Học'), findsOneWidget);

      // 5. Dual Calendar (Lịch Âm + Dương)
      expect(find.text('10/03'), findsOneWidget);
      expect(find.text('ÂM LỊCH'), findsWidgets);

      // Static charter card removed (#271)
      expect(
        find.text('Quy ước dòng họ Điều 7: Về Sự kiện Dòng họ'),
        findsNothing,
      );
    },
  );

  testWidgets('EventListScreen filters events when status tab is tapped', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialLocationProvider.overrideWithValue('/events'),
          dioClientProvider.overrideWithValue(dio),
          dualRbacSessionProvider.overrideWith(_EventTestSession.new),
        ],
        child: const FamilyFundApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Tap on "Đang mở ghi danh" tab
    await tester.tap(find.text('Đang mở đăng ký').first);
    await tester.pumpAndSettle();

    // Only "Đại Lễ Giỗ Tiền Tổ" should be visible
    expect(find.text('Đại Lễ Giỗ Tiền Tổ & Thượng Điền'), findsOneWidget);
    expect(find.text('Khánh Thành Nhà Bia Tiên Liệt'), findsNothing);
    expect(find.text('Lễ Mừng Thọ & Khen Thưởng Khuyến Học'), findsNothing);

    // Tap on "Đang diễn ra" tab
    await tester.tap(find.text('Đang diễn ra'));
    await tester.pumpAndSettle();

    expect(find.text('Khánh Thành Nhà Bia Tiên Liệt'), findsOneWidget);
    expect(find.text('Đại Lễ Giỗ Tiền Tổ & Thượng Điền'), findsNothing);

    // Tap back to "Tất cả"
    await tester.tap(find.textContaining('Tất cả'));
    await tester.pumpAndSettle();

    expect(find.text('Đại Lễ Giỗ Tiền Tổ & Thượng Điền'), findsOneWidget);
    expect(find.text('Khánh Thành Nhà Bia Tiên Liệt'), findsOneWidget);
  });

  testWidgets('EventListScreen opens CreateEventSheet when button is tapped', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          initialLocationProvider.overrideWithValue('/events'),
          dioClientProvider.overrideWithValue(dio),
          dualRbacSessionProvider.overrideWith(_EventTestSession.new),
          clanMembersProvider.overrideWith((ref) async => []),
        ],
        child: const FamilyFundApp(),
      ),
    );
    await tester.pumpAndSettle();

    // Tap "Tạo Sự Kiện Mới" button
    await tester.tap(find.text('Tạo Sự Kiện Mới').first);
    await tester.pumpAndSettle();

    expect(find.byType(CreateEventSheet), findsOneWidget);
    expect(find.text('Tạo kế hoạch sự kiện'), findsOneWidget);
    expect(find.text('Tên sự kiện *'), findsOneWidget);
    expect(find.text('Ngày Dương *'), findsOneWidget);
    expect(find.text('Giờ bắt đầu *'), findsOneWidget);
    expect(find.text('Địa Điểm Tổ Chức *'), findsOneWidget);
    expect(find.text('Lưu kế hoạch sự kiện'), findsOneWidget);
  });

  testWidgets(
    'EventListScreen opens EventNotificationsDialog when notification bell is tapped',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialLocationProvider.overrideWithValue('/events'),
            dioClientProvider.overrideWithValue(dio),
            dualRbacSessionProvider.overrideWith(_EventTestSession.new),
          ],
          child: const FamilyFundApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Thông báo sự kiện'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Thông Báo Sự kiện Đã Phát'), findsOneWidget);
      expect(find.text('Lịch sử phát tin đến bà con dòng họ'), findsOneWidget);
    },
  );

  testWidgets(
    'EventListScreen opens EventDetailDialog when event card is tapped',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialLocationProvider.overrideWithValue('/events'),
            dioClientProvider.overrideWithValue(dio),
            dualRbacSessionProvider.overrideWith(_EventTestSession.new),
          ],
          child: const FamilyFundApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Đại Lễ Giỗ Tiền Tổ & Thượng Điền'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        find.text('Mã sự kiện: EVT_2026_GIOTO • Trạng thái: Đang mở đăng ký'),
        findsOneWidget,
      );
      expect(find.text('Ban Tổ Chức & Thủ Quỹ'), findsOneWidget);
      expect(
        find.text('Ban Tổ Chức & Thủ Quỹ (Contextual RBAC)'),
        findsNothing,
      );
      expect(find.text('Đổi Lịch Trình'), findsOneWidget);
      expect(find.text('Thông Báo'), findsOneWidget);
    },
  );

  testWidgets(
    'EventListScreen opens AssignPersonnelDialog when group icon is tapped',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialLocationProvider.overrideWithValue('/events'),
            dioClientProvider.overrideWithValue(dio),
            dualRbacSessionProvider.overrideWith(_EventTestSession.new),
            clanMembersProvider.overrideWith(
              (ref) async => const [
                BranchMemberItem(
                  memberId: 'MEM_TEST',
                  fullName: 'Thành viên kiểm thử',
                  generation: 1,
                  roleInBranch: 'Thành viên',
                ),
              ],
            ),
          ],
          child: const FamilyFundApp(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.drag(
        find.byType(SingleChildScrollView).first,
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Chỉ định nhân sự BTC').first);
      await tester.pumpAndSettle();

      expect(find.text('Phân Công Nhân Sự Sự Kiện'), findsOneWidget);
      expect(find.text('Trưởng Ban Tổ Chức (Tối đa 1)'), findsOneWidget);
      expect(find.text('Thủ Quỹ Sự Kiện (Tối đa 1)'), findsOneWidget);
      expect(find.text('Lưu Chỉ Định'), findsOneWidget);
    },
  );

  testWidgets(
    'EventListScreen adapts layout between Mobile (390x844) and Desktop (1440x900)',
    (WidgetTester tester) async {
      // 1. Mobile viewport (390x844)
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialLocationProvider.overrideWithValue('/events'),
            dioClientProvider.overrideWithValue(dio),
            dualRbacSessionProvider.overrideWith(_EventTestSession.new),
            clanMembersProvider.overrideWith((ref) async => []),
          ],
          child: const FamilyFundApp(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(FloatingActionButton), findsOneWidget);
      expect(find.byType(BottomNavigationBar), findsOneWidget);

      // 2. Desktop viewport (1440x900)
      tester.view.physicalSize = const Size(1440, 900);
      await tester.pumpAndSettle();

      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.byType(BottomNavigationBar), findsNothing);
      expect(find.text('Sự kiện dòng họ'), findsWidgets);

      // Tap Tạo Sự Kiện Mới on Desktop -> opens centered Dialog instead of BottomSheet
      await tester.tap(find.text('Tạo Sự Kiện Mới').first);
      await tester.pumpAndSettle();

      expect(find.byType(Dialog), findsOneWidget);
      expect(find.byType(CreateEventSheet), findsOneWidget);
    },
  );

  testWidgets(
    'EventListScreen and EventDetailDialog hide admin/operation actions for plain ROLE_MEMBER',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            initialLocationProvider.overrideWithValue('/events'),
            dioClientProvider.overrideWithValue(dio),
            dualRbacSessionProvider.overrideWith(_MemberOnlyRbacNotifier.new),
          ],
          child: const FamilyFundApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Mobile FAB & Tạo Sự Kiện Mới must be hidden for regular ROLE_MEMBER
      expect(find.byType(FloatingActionButton), findsNothing);
      expect(find.text('Tạo Sự Kiện Mới'), findsNothing);
      expect(find.byTooltip('Chỉ định nhân sự BTC'), findsNothing);
      expect(find.text('Chuyển Bước →'), findsNothing);

      // Desktop viewport check too
      tester.view.physicalSize = const Size(1440, 900);
      await tester.pumpAndSettle();
      expect(find.text('Tạo Sự Kiện Mới'), findsNothing);
      expect(find.byTooltip('Chỉ định nhân sự BTC'), findsNothing);
      expect(find.text('Chuyển Bước →'), findsNothing);

      // Open EventDetailDialog and ensure Phân công & Đổi Lịch Trình are hidden
      await tester.tap(find.text('Đại Lễ Giỗ Tiền Tổ & Thượng Điền'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Phân công'), findsNothing);
      expect(find.text('Đổi Lịch Trình'), findsNothing);
      expect(find.text('Thông Báo'), findsOneWidget);
    },
  );
}

class _MemberOnlyRbacNotifier extends DualRbacSessionNotifier {
  @override
  DualRbacSession build() {
    return const DualRbacSession(
      accountId: 'ACC_MEMBER',
      memberId: 'MEM_MAI_ANH',
      fullName: 'Nguyễn Thị Mai Anh',
      branchName: 'Chi 2 - Nhánh Giáp',
      managedBranchId: '',
      globalRoles: {SystemRole.roleMember},
      eventRolesByEventId: {},
      activePortalMode: PortalWorkspaceMode.memberPortal,
    );
  }
}
