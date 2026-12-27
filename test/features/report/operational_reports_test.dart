import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:familyfund_app/features/report/data/models/operational_report_models.dart';
import 'package:familyfund_app/features/report/data/datasources/operational_report_remote_datasource.dart';
import 'package:familyfund_app/features/report/data/repositories/operational_report_repository_impl.dart';
import 'package:familyfund_app/features/report/domain/repositories/operational_report_repository.dart';
import 'package:familyfund_app/features/report/presentation/screens/operational_report_screens.dart';
import 'package:familyfund_app/features/report/presentation/providers/report_integration_providers.dart';
import 'package:familyfund_app/features/event/data/models/event_models.dart';

const person = ReportPerson(
  'M1',
  'Thành viên thử nghiệm',
  'Nhánh con',
  'Deceased',
  3,
);
const child = ReportBranch('B2', 'Nhánh con', 2, [person], []);
const branch = ReportBranch('B1', 'Nhánh gốc', 1, [], [child]);
const report = GenealogyReportModel(
  1,
  0,
  1,
  [branch],
  [
    ReportMemberGroup('Đời 3', 1, 0, 1, [person]),
  ],
);
const query = (
  kind: 'genealogy',
  branchId: null as String?,
  groupBy: 'generation',
  eventId: null as String?,
  status: null as String?,
);

class FakeOperationalRepo implements OperationalReportRepository {
  bool fail = false, failExport = false, empty = false;
  int reads = 0;
  bool revoked = false;
  Completer<GenealogyReportModel>? pending;
  ReportQuery? last, exported;
  String? format;
  @override
  Future<GenealogyReportModel> genealogy(ReportQuery q) async {
    reads++;
    last = q;
    if (pending != null) return pending!.future;
    if (fail) throw Exception('Synthetic denied');
    return empty ? const GenealogyReportModel(0, 0, 0, [], []) : report;
  }

  @override
  Future<TaskProgressReportModel> tasks(ReportQuery q) async {
    reads++;
    last = q;
    if (fail) throw Exception('Synthetic denied');
    return TaskProgressReportModel(
      'Sự kiện thử',
      empty ? 0 : 1,
      empty ? 0 : 1,
      0,
      empty ? 0 : 1,
      empty ? null : 100,
      empty
          ? []
          : [
              const ProgressReportTask(
                'Công việc cũ',
                'Completed',
                'Nhánh con',
                'Ghi chú',
                100,
                null,
                null,
                null,
              ),
            ],
    );
  }

  @override
  Future<Uint8List> export(ReportQuery q, String f) async {
    exported = q;
    format = f;
    if (failExport) throw Exception('Synthetic export error');
    return Uint8List.fromList([1, 2, 3]);
  }
}

Future<void> showReport(
  WidgetTester t,
  FakeOperationalRepo repo, {
  String kind = 'genealogy',
  double width = 840,
  SaveOperationalReport? save,
  PrintOperationalReport? print,
}) async {
  t.view.physicalSize = Size(width, 1200);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        operationalReportRepositoryProvider.overrideWithValue(repo),
        taskProgressReportEventsProvider.overrideWith(
          (ref) => ref.watch(reportEventsProvider.future),
        ),
        reportEventsProvider.overrideWith(
          (ref) async => repo.revoked
              ? []
              : [
                  EventModel(
                    eventId: 'E1',
                    eventName: 'Sự kiện thử',
                    eventDatetime: DateTime(2026),
                    location: 'Synthetic',
                    status: 'RegistrationOpen',
                    createdAt: DateTime(2026),
                    updatedAt: DateTime(2026),
                  ),
                ],
        ),
      ],
      child: MaterialApp(
        home: OperationalReportScreen(
          kind: kind,
          onSave: save ?? (_, _, _) async => true,
          onPrint: print ?? (_, _) async => true,
        ),
      ),
    ),
  );
  await t.pump();
  await t.pump();
}

Future<void> choose(WidgetTester t, String label, String text) async {
  await t.tap(find.byKey(ValueKey(label)));
  await t.pumpAndSettle();
  await t.tap(find.text(text).last);
  await t.pumpAndSettle();
}

void main() {
  test('task delay retains minutes and distinguishes missing values', () {
    expect(formatTaskDelay(null), 'Chưa rõ thời gian quá hạn');
    expect(formatTaskDelay(0), 'Không quá hạn');
    expect(formatTaskDelay(59), 'Quá hạn 59 phút');
    expect(formatTaskDelay(1440), 'Quá hạn 1 ngày');
    expect(formatTaskDelay(1502), 'Quá hạn 1 ngày 1 giờ 2 phút');
  });
  for (final width in [390.0, 840.0, 1280.0]) {
    testWidgets('tree hierarchy at $width', (t) async {
      await showReport(t, FakeOperationalRepo(), width: width);
      await t.pumpAndSettle();
      expect(find.text('Nhánh gốc → Nhánh con'), findsOneWidget);
      expect(find.text('Thành viên thử nghiệm'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
  testWidgets('branch and group filters follow export', (t) async {
    final repo = FakeOperationalRepo();
    await showReport(t, repo, kind: 'members');
    await t.pumpAndSettle();
    await choose(t, 'Cách nhóm thành viên', 'Theo nhánh');
    await choose(t, 'Chọn nhánh gia đình', 'Nhánh gốc → Nhánh con');
    expect(repo.last?.branchId, 'B2');
    expect(repo.last?.groupBy, 'branch');
    await t.tap(find.text('Tải XLSX'));
    await t.pumpAndSettle();
    expect(repo.exported, repo.last);
    expect(repo.format, 'xlsx');
    expect(find.text('Đã lưu báo cáo xlsx.'), findsOneWidget);
  });
  testWidgets('loading then empty', (t) async {
    final repo = FakeOperationalRepo()..pending = Completer();
    await showReport(t, repo);
    expect(find.byType(CircularProgressIndicator), findsWidgets);
    repo.pending!.complete(const GenealogyReportModel(0, 0, 0, [], []));
    await t.pumpAndSettle();
    expect(
      find.text('Chưa có thông tin gia phả cho các nhánh đã chọn.'),
      findsOneWidget,
    );
  });
  testWidgets('failed query retry then refresh', (t) async {
    final repo = FakeOperationalRepo()..fail = true;
    await showReport(t, repo);
    await t.pumpAndSettle();
    expect(find.textContaining('Không tải được báo cáo'), findsWidgets);
    expect(find.text('Tải PDF'), findsNothing);
    repo.fail = false;
    await t.tap(find.text('Thử lại').first);
    await t.pumpAndSettle();
    expect(find.text('Thành viên thử nghiệm'), findsOneWidget);
    final before = repo.reads;
    await t.tap(find.byTooltip('Làm mới báo cáo'));
    await t.pumpAndSettle();
    expect(repo.reads, greaterThan(before));
  });
  testWidgets('export failure never reports success', (t) async {
    final repo = FakeOperationalRepo()..failExport = true;
    await showReport(t, repo);
    await t.pumpAndSettle();
    await t.tap(find.text('Tải PDF'));
    await t.pumpAndSettle();
    expect(find.textContaining('Không thể xuất'), findsOneWidget);
    expect(find.textContaining('Đã lưu báo cáo'), findsNothing);
  });
  testWidgets('cancelled save and print no success', (t) async {
    await showReport(
      t,
      FakeOperationalRepo(),
      save: (_, _, _) async => false,
      print: (_, _) async => false,
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Tải CSV'));
    await t.pumpAndSettle();
    expect(find.textContaining('Đã lưu báo cáo'), findsNothing);
    await t.tap(find.text('In báo cáo'));
    await t.pumpAndSettle();
    expect(find.textContaining('Đã gửi báo cáo'), findsNothing);
  });
  testWidgets('print uses server pdf', (t) async {
    final repo = FakeOperationalRepo();
    int? count;
    await showReport(
      t,
      repo,
      print: (bytes, name) async {
        count = bytes.length;
        return true;
      },
    );
    await t.pumpAndSettle();
    await t.tap(find.text('In báo cáo'));
    await t.pumpAndSettle();
    expect(count, 3);
    expect(repo.format, 'pdf');
  });
  for (final width in [390.0, 840.0, 1280.0]) {
    testWidgets('task report legacy time and filters at $width', (t) async {
      final repo = FakeOperationalRepo();
      await showReport(t, repo, kind: 'task-progress', width: width);
      await t.pumpAndSettle();
      await choose(t, 'Chọn sự kiện', 'Sự kiện thử');
      expect(find.text('Hoàn thành lúc: Chưa xác định'), findsOneWidget);
      expect(find.text('Chưa rõ thời gian quá hạn'), findsOneWidget);
      expect(t.takeException(), isNull);
      await choose(t, 'Tình trạng công việc', 'Đã hoàn thành');
      expect(repo.last?.status, 'Completed');
      await t.ensureVisible(find.text('Tải CSV'));
      await t.tap(find.text('Tải CSV'));
      await t.pumpAndSettle();
      expect(repo.exported, repo.last);
      expect(repo.exported?.eventId, 'E1');
    });
  }
  testWidgets('refresh checks permission before reloading progress', (t) async {
    final repo = FakeOperationalRepo();
    await showReport(t, repo, kind: 'task-progress');
    await t.pumpAndSettle();
    await choose(t, 'Chọn sự kiện', 'Sự kiện thử');
    expect(repo.reads, 1);
    await t.tap(find.byTooltip('Làm mới báo cáo'));
    await t.pumpAndSettle();
    expect(repo.reads, 2);
    repo.revoked = true;
    await t.tap(find.byTooltip('Làm mới báo cáo'));
    await t.pumpAndSettle();
    expect(repo.reads, 2);
    expect(find.text('Tải CSV'), findsNothing);
    expect(find.text('Sự kiện thử'), findsNothing);
  });
  testWidgets('empty task report', (t) async {
    await showReport(
      t,
      FakeOperationalRepo()..empty = true,
      kind: 'task-progress',
    );
    await t.pumpAndSettle();
    await choose(t, 'Chọn sự kiện', 'Sự kiện thử');
    expect(
      find.text('Chưa có công việc phù hợp với lựa chọn của bạn.'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Chưa có thông tin về tiến độ trung bình.'),
      findsOneWidget,
    );
  });
  test('network failure has no demo report or export', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (o, h) => h.reject(
          DioException(
            requestOptions: o,
            type: DioExceptionType.connectionError,
          ),
        ),
      ),
    );
    final remote = OperationalReportRemoteDataSource(dio);
    await expectLater(remote.genealogy(query), throwsA(isA<DioException>()));
    await expectLater(
      remote.export(query, 'pdf'),
      throwsA(isA<DioException>()),
    );
  });
  test('malformed envelope and empty file fail', () async {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (o, h) => h.resolve(
          Response(
            requestOptions: o,
            statusCode: 200,
            data: o.path.endsWith('export')
                ? <int>[]
                : {'success': false, 'data': {}},
          ),
        ),
      ),
    );
    final remote = OperationalReportRemoteDataSource(dio);
    await expectLater(remote.genealogy(query), throwsFormatException);
    await expectLater(remote.export(query, 'csv'), throwsFormatException);
  });
  test('server query retains all filters', () {
    expect(
      reportParameters((
        kind: 'members',
        branchId: 'B2',
        groupBy: 'branch',
        eventId: null,
        status: null,
      )),
      {'branchId': 'B2', 'groupBy': 'branch'},
    );
    expect(
      reportParameters((
        kind: 'task-progress',
        branchId: null,
        groupBy: 'generation',
        eventId: 'E1',
        status: 'Overdue',
      )),
      {'eventId': 'E1', 'status': 'Overdue'},
    );
  });
}
