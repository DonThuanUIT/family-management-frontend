import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:familyfund_app/features/event/data/models/event_models.dart';
import 'package:familyfund_app/features/event/data/repositories/event_repository_impl.dart';
import 'package:familyfund_app/features/event/domain/repositories/event_repository.dart';
import 'package:familyfund_app/features/event/presentation/screens/event_logistics_dashboard_screen.dart';
import 'package:familyfund_app/features/report/presentation/screens/attendance_report_screen.dart';
import 'package:familyfund_app/features/report/presentation/providers/report_integration_providers.dart';

class ReportRepo implements EventRepository {
  bool failSummary = false,
      failExport = false,
      failEvents = false,
      empty = false;
  int summaryReads = 0;
  String? branch, exportBranch, selectedEvent;
  Completer<EventLogisticsSummaryModel>? pending;
  @override
  Future<List<EventModel>> getEvents() async {
    if (failEvents) throw Exception('Synthetic event failure');
    return ['E1', 'E2']
        .map(
          (id) => EventModel(
            eventId: id,
            eventName: 'Sự kiện $id',
            eventDatetime: DateTime(2026),
            location: 'Test',
            status: 'RegistrationOpen',
            createdAt: DateTime(2026),
            updatedAt: DateTime(2026),
          ),
        )
        .toList();
  }

  @override
  Future<EventLogisticsSummaryModel> getEventRegistrationSummary(
    String eventId, {
    String? branchId,
  }) async {
    summaryReads++;
    branch = branchId;
    selectedEvent = eventId;
    if (pending != null) return pending!.future;
    if (failSummary) {
      final request = RequestOptions(path: 'registration-summary');
      throw DioException.badResponse(
        statusCode: 403,
        requestOptions: request,
        response: Response<void>(requestOptions: request, statusCode: 403),
      );
    }
    return EventLogisticsSummaryModel(
      eventId: eventId,
      eventName: 'Sự kiện $eventId',
      branchId: branchId,
      totalRegistrations: empty ? 0 : 1,
      totalAttendees: empty ? 0 : 3,
      totalSavoryMeals: empty ? 0 : 2,
      totalVegetarianMeals: empty ? 0 : 1,
      totalShuttleSeats: empty ? 0 : 2,
      availableBranches: const [
        LogisticsBranchOptionModel(branchId: 'B1', branchName: 'Nhánh Một'),
      ],
      registrations: empty
          ? const []
          : const [
              HouseholdLogisticsItemModel(
                registrationId: 'R1',
                representativeMemberId: 'M1',
                representativeName: 'Đại diện tổng hợp',
                branchId: 'B1',
                branchName: 'Nhánh Một',
                totalAttendees: 3,
                savoryMeals: 2,
                vegetarianMeals: 1,
                shuttleSeats: 2,
                status: 'Confirmed',
                attendingMembers: [
                  RegisteredAttendeeModel(
                    memberId: 'M2',
                    fullName: 'Người đi kèm tổng hợp',
                  ),
                ],
                unnamedAttendees: 2,
              ),
            ],
    );
  }

  @override
  Future<Uint8List> exportEventRegistrationSummary(
    String eventId, {
    String? branchId,
    String format = 'xlsx',
  }) async {
    exportBranch = branchId;
    if (failExport) throw Exception('Xuất thất bại');
    return Uint8List.fromList([80, 75, 3, 4]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> mount(
  WidgetTester t,
  ReportRepo repo, {
  bool report = false,
  double width = 1280,
  Future<void> Function(Uint8List, String, String, dynamic)? save,
}) async {
  t.view.physicalSize = Size(width, 1100);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        eventRepositoryProvider.overrideWithValue(repo),
        attendanceReportEventsProvider.overrideWith(
          (ref) => ref.watch(reportEventsProvider.future),
        ),
      ],
      child: MaterialApp(
        home: report
            ? AttendanceReportScreen(onSaveFile: save)
            : EventLogisticsDashboardScreen(eventId: 'E1', onSaveFile: save),
      ),
    ),
  );
  await t.pump();
}

void main() {
  test('parses known and unnamed attendees from backend DTO', () {
    final row = HouseholdLogisticsItemModel.fromJson({
      'registrationId': 'R',
      'totalAttendees': 3,
      'unnamedAttendees': 2,
      'attendingMembers': [
        {'memberId': 'M', 'fullName': 'Tên tổng hợp'},
      ],
    });
    expect(row.attendingMembers.single.fullName, 'Tên tổng hợp');
    expect(row.unnamedAttendees, 2);
  });
  for (final width in [390.0, 840.0, 1280.0]) {
    testWidgets('registered people and unnamed count render at $width', (
      t,
    ) async {
      await mount(t, ReportRepo(), width: width);
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
        find.byKey(const ValueKey('attendees_R1')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await t.tap(find.byKey(const ValueKey('attendees_R1')));
      await t.pumpAndSettle();
      expect(find.text('Người đi kèm tổng hợp'), findsOneWidget);
      expect(find.text('2 người chưa có họ tên'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
  testWidgets(
    'report selects event, reuses branch filter and exports same scope',
    (t) async {
      final repo = ReportRepo();
      int saved = 0;
      await mount(
        t,
        repo,
        report: true,
        save: (_, name, ext, mime) async {
          saved++;
        },
      );
      await t.pumpAndSettle();
      expect(
        find.text('Chọn sự kiện để xem danh sách đăng ký.'),
        findsOneWidget,
      );
      await t.tap(find.byKey(const Key('attendance_event_filter')));
      await t.pumpAndSettle();
      await t.tap(find.text('Sự kiện E2').last);
      await t.pumpAndSettle();
      expect(repo.selectedEvent, 'E2');
      await t.tap(find.byKey(const Key('logistics_branch_filter')));
      await t.pumpAndSettle();
      await t.tap(find.text('Nhánh Một').last);
      await t.pumpAndSettle();
      expect(repo.branch, 'B1');
      await t.tap(find.byKey(const Key('export_logistics_csv_button')));
      await t.pumpAndSettle();
      expect(repo.exportBranch, 'B1');
      expect(saved, 1);
      final before = repo.summaryReads;
      await t.tap(find.text('Làm mới báo cáo'));
      await t.pumpAndSettle();
      expect(repo.summaryReads, greaterThan(before));
    },
  );
  testWidgets('summary error retries and empty state remains truthful', (
    t,
  ) async {
    final repo = ReportRepo()..failSummary = true;
    await mount(t, repo);
    await t.pumpAndSettle();
    expect(
      find.text('Bạn không có quyền xem đăng ký của sự kiện này.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('export_logistics_csv_button')), findsNothing);
    repo
      ..failSummary = false
      ..empty = true;
    await t.tap(find.text('Thử lại'));
    await t.pumpAndSettle();
    expect(find.text('Chưa có người đăng ký.'), findsOneWidget);
  });
  testWidgets('failed export does not save or show success and allows retry', (
    t,
  ) async {
    final repo = ReportRepo()..failExport = true;
    int saved = 0;
    await mount(
      t,
      repo,
      save: (_, name, ext, mime) async {
        saved++;
      },
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('export_logistics_csv_button')));
    await t.pumpAndSettle();
    expect(saved, 0);
    expect(find.text('Không thể tải báo cáo về máy.'), findsOneWidget);
    expect(find.textContaining('Đã xuất'), findsNothing);
    repo.failExport = false;
    await t.tap(find.byKey(const Key('export_logistics_csv_button')));
    await t.pumpAndSettle();
    expect(saved, 1);
  });
  testWidgets('loading waits for response without fake summary', (t) async {
    final repo = ReportRepo()
      ..pending = Completer<EventLogisticsSummaryModel>();
    await mount(t, repo);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byKey(const Key('kpi_total_attendees')), findsNothing);
    repo.pending!.completeError(Exception('Không tải được'));
    await t.pumpAndSettle();
    expect(find.text('Thử lại'), findsOneWidget);
  });
  testWidgets('event list error offers retry', (t) async {
    final repo = ReportRepo()..failEvents = true;
    await mount(t, repo, report: true);
    await t.pumpAndSettle();
    expect(find.text('Không tải được danh sách sự kiện.'), findsOneWidget);
    repo.failEvents = false;
    await t.tap(find.text('Thử lại'));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('attendance_event_filter')), findsOneWidget);
  });
}
