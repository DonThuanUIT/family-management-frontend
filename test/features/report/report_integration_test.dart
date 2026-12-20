import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:familyfund_app/core/network/dio_client.dart';
import 'package:familyfund_app/core/widgets/heritage_shell_scope.dart';
import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/features/event/data/models/event_models.dart';
import 'package:familyfund_app/features/event/data/repositories/event_repository_impl.dart';
import 'package:familyfund_app/features/event/presentation/screens/event_logistics_dashboard_screen.dart';
import 'package:familyfund_app/features/report/presentation/models/report_catalog.dart';
import 'package:familyfund_app/features/report/presentation/routes/report_routes.dart';
import 'package:familyfund_app/features/report/presentation/providers/report_integration_providers.dart';
import 'package:familyfund_app/features/report/presentation/screens/report_hub_screen.dart';
import 'package:familyfund_app/features/report/presentation/screens/transparency_report_entry_screen.dart';
import 'package:familyfund_app/features/report/presentation/screens/event_transparency_report_screen.dart';
import 'package:familyfund_app/features/report/presentation/screens/operational_report_screens.dart';
import 'package:familyfund_app/features/report/presentation/screens/attendance_report_screen.dart';
import 'package:familyfund_app/features/report/presentation/screens/contributions_list_report_screen.dart';
import 'package:familyfund_app/features/report/presentation/screens/branch_contributions_report_screen.dart';
import 'package:familyfund_app/features/report/presentation/screens/financial_vouchers_report_screen.dart';
import 'package:familyfund_app/features/report/presentation/screens/annual_fund_flow_report_screen.dart';

import '../event/feature04_attendance_report_test.dart' show ReportRepo;

DualRbacSession session(SystemRole role) => DualRbacSession(
  accountId: 'A',
  memberId: 'M',
  fullName: 'Synthetic',
  branchName: 'Test',
  globalRoles: {role},
);
EventModel event(
  String id, {
  String status = 'Closed',
  String? role,
}) => EventModel(
  eventId: id,
  eventName: 'Sự kiện $id',
  eventDatetime: DateTime(2026),
  location: 'Synthetic',
  status: status,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
  personnel: role == null
      ? []
      : [EventPersonnelModel(memberId: 'M', eventRole: role, isReadOnly: true)],
);

class IntegrationEvents extends ReportRepo {
  int details = 0, lists = 0;
  bool emptyEvents = false;
  Completer<List<EventModel>>? pendingEvents;
  @override
  Future<List<EventModel>> getEvents() async {
    lists++;
    if (pendingEvents != null) return pendingEvents!.future;
    if (failEvents) throw Exception('Synthetic events error');
    return emptyEvents
        ? []
        : [event('E1'), event('E2', status: 'RegistrationOpen')];
  }

  @override
  Future<EventModel> getEventDetail(String id) async {
    details++;
    return event(
      id,
      role: 'OrganizerMember',
      status: id == 'E1' ? 'Closed' : 'RegistrationOpen',
    );
  }
}

Dio failingDio() {
  final dio = Dio();
  dio.interceptors.add(
    InterceptorsWrapper(
      onRequest: (o, h) => h.reject(
        DioException(
          requestOptions: o,
          response: Response(requestOptions: o, statusCode: 503),
          type: DioExceptionType.badResponse,
        ),
      ),
    ),
  );
  return dio;
}

Future<GoRouter> mount(
  WidgetTester t,
  IntegrationEvents repo, {
  SystemRole role = SystemRole.roleClanHead,
  double width = 840,
  String path = '/reports',
  Widget? screen,
}) async {
  t.view.physicalSize = Size(width, 1100);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  final router = GoRouter(initialLocation: path, routes: buildReportRoutes());
  addTearDown(router.dispose);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        dualRbacSessionProvider.overrideWith(() => TestSession(session(role))),
        eventRepositoryProvider.overrideWithValue(repo),
        dioClientProvider.overrideWithValue(failingDio()),
      ],
      child: screen == null
          ? MaterialApp.router(routerConfig: router)
          : MaterialApp(home: screen),
    ),
  );
  await t.pump();
  await t.pump();
  return router;
}

class TestSession extends DualRbacSessionNotifier {
  final DualRbacSession initial;
  TestSession(this.initial);
  @override
  DualRbacSession build() => initial;
}

void main() {
  for (final screen in <Widget>[
    const ReportHubScreen(),
    const AttendanceReportScreen(),
    const OperationalReportScreen(kind: 'task-progress'),
    const TransparencyReportEntryScreen(),
  ]) {
    testWidgets('mobile shell has one app bar for ${screen.runtimeType}', (
      t,
    ) async {
      await mount(
        t,
        IntegrationEvents(),
        width: 390,
        screen: HeritageShellScope(
          isInsideShell: true,
          child: Scaffold(
            appBar: AppBar(title: const Text('Shell')),
            body: MediaQuery(
              data: const MediaQueryData(
                size: Size(390, 1100),
                textScaler: TextScaler.linear(1.3),
              ),
              child: screen,
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byType(AppBar), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
  for (final role in [
    SystemRole.roleMember,
    SystemRole.roleBranchHead,
    SystemRole.roleAdmin,
    SystemRole.roleClanHead,
  ]) {
    test('Registration and progress scopes for ${role.name}', () async {
      final events = [
        event('A', role: 'OrganizerMember'),
        event('B', role: 'EventTreasurer'),
        event('C'),
        event('D', role: 'HeadOfOrganizer'),
      ];
      final container = ProviderContainer(
        overrides: [
          dualRbacSessionProvider.overrideWith(
            () => TestSession(session(role)),
          ),
          reportEventsProvider.overrideWith((_) async => events),
          reportPermissionsProvider.overrideWith((_) async => events),
        ],
      );
      addTearDown(container.dispose);
      final registrations = await container.read(
        attendanceReportEventsProvider.future,
      );
      final tasks = await container.read(
        taskProgressReportEventsProvider.future,
      );
      final manager =
          role == SystemRole.roleAdmin || role == SystemRole.roleClanHead;
      expect(
        registrations.map((e) => e.eventId),
        manager ? ['A', 'B', 'C', 'D'] : ['A', 'B', 'D'],
      );
      expect(
        tasks.map((e) => e.eventId),
        role == SystemRole.roleMember ? ['A', 'D'] : ['A', 'B', 'C', 'D'],
      );
    });
  }

  testWidgets('Unavailable initial event never loads registration details', (
    t,
  ) async {
    final repo = IntegrationEvents();
    await mount(
      t,
      repo,
      role: SystemRole.roleMember,
      screen: const AttendanceReportScreen(initialEventId: 'OTHER'),
    );
    await t.pumpAndSettle();
    expect(repo.summaryReads, 0);
    expect(find.byType(EventLogisticsDashboardScreen), findsNothing);
  });

  testWidgets('Revoked permission removes selection and report', (t) async {
    final repo = IntegrationEvents();
    await mount(
      t,
      repo,
      role: SystemRole.roleMember,
      screen: const AttendanceReportScreen(initialEventId: 'E1'),
    );
    await t.pumpAndSettle();
    expect(repo.selectedEvent, 'E1');
    final container = ProviderScope.containerOf(
      t.element(find.byType(AttendanceReportScreen)),
      listen: false,
    );
    repo.emptyEvents = true;
    container.invalidate(reportEventsProvider);
    await t.pumpAndSettle();
    expect(find.byType(EventLogisticsDashboardScreen), findsNothing);
    final reads = repo.summaryReads;
    repo.emptyEvents = false;
    container.invalidate(reportEventsProvider);
    await t.pumpAndSettle();
    expect(repo.summaryReads, reads);
    expect(find.byType(EventLogisticsDashboardScreen), findsNothing);
  });

  test('nine original reports have unique routes and correct order', () {
    expect(reportCatalog.map((r) => r.us), [
      'US-64',
      'US-65',
      'US-66',
      'US-67',
      'US-68',
      'US-69',
      'US-70',
      'US-14',
      'US-71',
    ]);
    expect(reportCatalog.map((r) => r.route).toSet(), hasLength(9));
    final routes = buildReportRoutes()
        .whereType<GoRoute>()
        .map((r) => r.path)
        .toSet();
    expect(routes, containsAll(reportCatalog.map((r) => r.route)));
    expect(routes, contains('/reports'));
  });
  test('capabilities preserve current backend policy and organizer scopes', () {
    Set<String> allowed(SystemRole role, List<EventModel> events) =>
        reportCatalog
            .where((r) => r.canOpen(session(role), events))
            .map((r) => r.us)
            .toSet();
    expect(allowed(SystemRole.roleMember, []), {'US-64', 'US-14'});
    expect(allowed(SystemRole.roleClanHead, []), hasLength(9));
    expect(allowed(SystemRole.roleAdmin, []), hasLength(9));
    expect(allowed(SystemRole.roleBranchHead, []), {
      'US-64',
      'US-65',
      'US-67',
      'US-68',
      'US-69',
      'US-70',
      'US-14',
    });
    expect(
      allowed(SystemRole.roleMember, [event('E1', role: 'OrganizerMember')]),
      {'US-64', 'US-66', 'US-67', 'US-14'},
    );
    expect(
      allowed(SystemRole.roleMember, [
        event('E1', role: 'OrganizerMember'),
        event('E2', role: 'HeadOfOrganizer', status: 'RegistrationOpen'),
      ]),
      {'US-64', 'US-65', 'US-66', 'US-67', 'US-14'},
    );
    expect(
      allowed(SystemRole.roleMember, [event('E1', role: 'EventTreasurer')]),
      {'US-64', 'US-66', 'US-14'},
    );
  });
  for (final width in [390.0, 840.0, 1280.0]) {
    testWidgets('catalogue has nine entries without overflow at $width', (
      t,
    ) async {
      await mount(t, IntegrationEvents(), width: width);
      await t.pumpAndSettle();
      for (final r in reportCatalog) {
        expect(find.byKey(ValueKey('open_${r.us}')), findsOneWidget);
      }
      expect(t.takeException(), isNull);
    });
  }
  testWidgets('all nine catalogue actions navigate actual production routes', (
    t,
  ) async {
    final router = await mount(t, IntegrationEvents());
    await t.pumpAndSettle();
    for (final r in reportCatalog) {
      router.go('/reports');
      await t.pumpAndSettle();
      await t.ensureVisible(find.byKey(ValueKey('open_${r.us}')));
      await t.tap(find.byKey(ValueKey('open_${r.us}')));
      await t.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path, r.route);
      expect(find.byType(ReportHubScreen), findsNothing);
      switch (r.us) {
        case 'US-64':
        case 'US-65':
        case 'US-67':
          final target = t.widget<OperationalReportScreen>(
            find.byType(OperationalReportScreen),
          );
          expect(
            target.kind,
            {
              'US-64': 'genealogy',
              'US-65': 'members',
              'US-67': 'task-progress',
            }[r.us],
          );
        case 'US-66':
          expect(find.byType(AttendanceReportScreen), findsOneWidget);
        case 'US-68':
          expect(find.byType(ContributionsListReportScreen), findsOneWidget);
        case 'US-69':
          expect(find.byType(BranchContributionsReportScreen), findsOneWidget);
        case 'US-70':
          expect(find.byType(FinancialVouchersReportScreen), findsOneWidget);
        case 'US-14':
          expect(find.byType(TransparencyReportEntryScreen), findsOneWidget);
        case 'US-71':
          expect(find.byType(AnnualFundFlowReportScreen), findsOneWidget);
      }
      expect(t.takeException(), isNull);
    }
  });
  testWidgets('member organizer permissions come from event detail', (t) async {
    final repo = IntegrationEvents();
    await mount(t, repo, role: SystemRole.roleMember);
    await t.pumpAndSettle();
    expect(repo.details, 2);
    expect(
      t
          .widget<OutlinedButton>(find.byKey(const ValueKey('open_US-65')))
          .onPressed,
      isNotNull,
    );
    expect(
      t
          .widget<OutlinedButton>(find.byKey(const ValueKey('open_US-68')))
          .onPressed,
      isNull,
    );
  });
  testWidgets('event permission loading error retry never grants rights', (
    t,
  ) async {
    final repo = IntegrationEvents()..pendingEvents = Completer();
    await mount(t, repo, role: SystemRole.roleMember);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(
      t
          .widget<OutlinedButton>(find.byKey(const ValueKey('open_US-66')))
          .onPressed,
      isNull,
    );
    repo.pendingEvents!.completeError(Exception('Synthetic'));
    await t.pumpAndSettle();
    expect(
      find.textContaining('Không tải được danh sách sự kiện'),
      findsOneWidget,
    );
    repo.pendingEvents = null;
    await t.tap(find.text('Thử lại'));
    await t.pumpAndSettle();
    expect(
      t
          .widget<OutlinedButton>(find.byKey(const ValueKey('open_US-66')))
          .onPressed,
      isNotNull,
    );
  });
  testWidgets('empty events are distinct from load failure', (t) async {
    await mount(t, IntegrationEvents()..emptyEvents = true);
    await t.pumpAndSettle();
    expect(find.textContaining('Chưa có sự kiện.'), findsOneWidget);
    expect(find.text('Thử lại'), findsNothing);
    expect(find.byKey(const ValueKey('open_US-64')), findsOneWidget);
  });
  testWidgets('direct financial route denies ordinary member', (t) async {
    await mount(
      t,
      IntegrationEvents(),
      role: SystemRole.roleMember,
      path: '/reports/financial-vouchers',
    );
    await t.pumpAndSettle();
    expect(
      find.text('Bạn chưa có quyền truy cập báo cáo này.'),
      findsOneWidget,
    );
    await t.tap(find.text('Về trang Báo cáo'));
    await t.pumpAndSettle();
    expect(find.byType(ReportHubScreen), findsOneWidget);
  });
  testWidgets(
    'transparency selector uses closed events and reuses US14 screen',
    (t) async {
      await mount(t, IntegrationEvents(), path: '/reports/transparency');
      await t.pumpAndSettle();
      await t.tap(find.byType(DropdownButtonFormField<String>));
      await t.pumpAndSettle();
      expect(find.text('Sự kiện E2'), findsNothing);
      await t.tap(find.text('Sự kiện E1').last);
      await t.pumpAndSettle();
      expect(find.byType(EventTransparencyReportScreen), findsOneWidget);
      expect(
        t
            .widget<EventTransparencyReportScreen>(
              find.byType(EventTransparencyReportScreen),
            )
            .eventId,
        'E1',
      );
    },
  );
  testWidgets('no closed event gives honest empty state', (t) async {
    await mount(
      t,
      IntegrationEvents()..emptyEvents = true,
      path: '/reports/transparency',
    );
    await t.pumpAndSettle();
    expect(
      find.text('Chưa có sự kiện đã khóa sổ để xem báo cáo minh bạch.'),
      findsOneWidget,
    );
    expect(find.byType(EventTransparencyReportScreen), findsNothing);
  });
  testWidgets('attendance PDF save uses current source and branch', (t) async {
    final repo = IntegrationEvents();
    String? extension;
    await mount(
      t,
      repo,
      screen: EventLogisticsDashboardScreen(
        eventId: 'E1',
        reportMode: true,
        onSaveFile: (bytes, name, ext, mime) async {
          extension = ext;
        },
      ),
    );
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const Key('export_logistics_pdf_button')));
    await t.tap(find.byKey(const Key('export_logistics_pdf_button')));
    await t.pumpAndSettle();
    expect(extension, 'pdf');
    expect(repo.selectedEvent, 'E1');
  });
  testWidgets('attendance print cancel does not report success', (t) async {
    await mount(
      t,
      IntegrationEvents(),
      screen: EventLogisticsDashboardScreen(
        eventId: 'E1',
        reportMode: true,
        onPrintPdf: (_, _) async => false,
      ),
    );
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const Key('print_logistics_pdf_button')));
    await t.tap(find.byKey(const Key('print_logistics_pdf_button')));
    await t.pumpAndSettle();
    expect(find.text('Đã gửi báo cáo để in.'), findsNothing);
  });
  testWidgets('attendance export failure does not invoke print sink', (
    t,
  ) async {
    bool called = false;
    await mount(
      t,
      IntegrationEvents()..failExport = true,
      screen: EventLogisticsDashboardScreen(
        eventId: 'E1',
        reportMode: true,
        onPrintPdf: (_, _) async {
          called = true;
          return true;
        },
      ),
    );
    await t.pumpAndSettle();
    await t.ensureVisible(find.byKey(const Key('print_logistics_pdf_button')));
    await t.tap(find.byKey(const Key('print_logistics_pdf_button')));
    await t.pumpAndSettle();
    expect(called, isFalse);
    expect(find.text('Đã gửi báo cáo để in.'), findsNothing);
  });
}
