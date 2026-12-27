import 'dart:async';

import 'package:familyfund_app/core/error/failures.dart';
import 'package:familyfund_app/features/task/data/models/task_models.dart';
import 'package:familyfund_app/features/task/data/repositories/task_repository_impl.dart';
import 'package:familyfund_app/features/task/presentation/providers/task_providers.dart';
import 'package:familyfund_app/features/task/presentation/widgets/task_workflow_actions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'task_ui_test.dart' show FakeTaskRepository;

TaskModel task({bool allowed = true}) => TaskModel.fromJson({
  'taskId': 'T',
  'eventId': 'E',
  'taskName': 'Synthetic preparation',
  'deadline': '2027-01-01T00:00:00Z',
  'status': 'InProgress',
  'assignmentResponse': 'Pending',
  'assignedMemberId': 'M',
  'canRespond': allowed,
  'canUpdateProgress': allowed,
  'assignedToMe': allowed,
});

class WorkflowRepo extends FakeTaskRepository {
  WorkflowRepo() : super(mockTasks: [task()]);
  bool fail = false;
  Completer<void>? pending;
  int writes = 0;
  String? reason;
  String? note;
  TaskModel change(Map<String, dynamic> fields) {
    final next = TaskModel.fromJson({...mockTasks.first.toJson(), ...fields});
    mockTasks[0] = next;
    return next;
  }

  @override
  Future<TaskModel> respondTask(
    String eventId,
    String taskId, {
    String? rejectionReason,
  }) async {
    writes++;
    await pending?.future;
    if (fail) {
      throw const BusinessInvariantFailure(
        message: 'Công việc đã được phân công lại',
      );
    }
    reason = rejectionReason;
    return change(
      rejectionReason == null
          ? {
              'assignmentResponse': 'Accepted',
              'acceptedAt': '2026-12-08T10:00:00Z',
            }
          : {
              'assignmentResponse': 'Rejected',
              'status': 'Unassigned',
              'assignedToMe': false,
              'rejectionReason': rejectionReason,
              'canRespond': false,
              'canUpdateProgress': false,
            },
    );
  }

  @override
  Future<TaskModel> updateProgress(
    String eventId,
    String taskId,
    int percent,
    String? progressNote,
  ) async {
    writes++;
    note = progressNote;
    return change({'progressPercent': percent, 'progressNote': progressNote});
  }

  @override
  Future<TaskModel> completeTask(String eventId, String taskId) async {
    writes++;
    return change({
      'status': 'Completed',
      'progressPercent': 100,
      'completedAt': '2026-12-08T11:00:00Z',
      'canRespond': false,
      'canUpdateProgress': false,
    });
  }
}

Future<void> mount(
  WidgetTester tester,
  WorkflowRepo repo, {
  bool closed = false,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [taskRepositoryProvider.overrideWithValue(repo)],
      child: MaterialApp(
        home: Scaffold(
          body: Consumer(
            builder: (context, ref, _) {
              final state = ref.watch(taskListProvider('E'));
              return state.filteredTasks.isEmpty
                  ? const SizedBox()
                  : TaskWorkflowActions(
                      task: state.filteredTasks.first,
                      isClosed: closed,
                    );
            },
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final width in [390.0, 840.0, 1280.0]) {
    testWidgets(
      'assignee workflow at $width saves response, progress and completion',
      (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final repo = WorkflowRepo();
        await mount(tester, repo);
        await tester.tap(find.text('Nhận việc'));
        await tester.pumpAndSettle();
        expect(repo.mockTasks.first.assignmentResponse, 'Accepted');
        expect(find.text('Nhận việc'), findsNothing);
        await tester.tap(find.text('Cập nhật tiến độ'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField).first, '60');
        await tester.enterText(
          find.byType(TextFormField).at(1),
          'Đã chuẩn bị vật tư',
        );
        await tester.tap(find.text('Lưu tiến độ'));
        await tester.pumpAndSettle();
        expect(find.text('Tiến độ: 60%'), findsOneWidget);
        expect(repo.note, 'Đã chuẩn bị vật tư');
        await tester.tap(find.text('Đánh dấu hoàn thành'));
        await tester.pumpAndSettle();
        expect(find.text('Tiến độ: 100%'), findsOneWidget);
        expect(find.textContaining('Hoàn thành lúc:'), findsOneWidget);
        expect(find.text('Cập nhật tiến độ'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets('rejection requires reason and refreshes unassigned state', (
    tester,
  ) async {
    final repo = WorkflowRepo();
    await mount(tester, repo);
    await tester.tap(find.text('Từ chối'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Từ chối nhận việc'));
    await tester.pumpAndSettle();
    expect(
      find.text('Hãy cho Ban tổ chức biết lý do bạn không thể nhận việc.'),
      findsOneWidget,
    );
    expect(repo.writes, 0);
    await tester.enterText(find.byType(TextFormField), 'Không thể tham gia');
    await tester.tap(find.widgetWithText(FilledButton, 'Từ chối nhận việc'));
    await tester.pumpAndSettle();
    expect(repo.reason, 'Không thể tham gia');
    expect(repo.mockTasks.first.status, TaskStatusEnum.unassigned);
    expect(find.text('Lý do từ chối: Không thể tham gia'), findsOneWidget);
    expect(find.text('Nhận việc'), findsNothing);
  });
  testWidgets('failed write keeps confirmed state and displays backend error', (
    tester,
  ) async {
    final repo = WorkflowRepo()..fail = true;
    await mount(tester, repo);
    await tester.tap(find.text('Nhận việc'));
    await tester.pumpAndSettle();
    expect(repo.mockTasks.first.assignmentResponse, 'Pending');
    expect(find.text('Công việc đã được phân công lại'), findsOneWidget);
    repo.fail = false;
    await tester.tap(find.text('Nhận việc'));
    await tester.pumpAndSettle();
    expect(repo.mockTasks.first.assignmentResponse, 'Accepted');
  });
  testWidgets('in-flight response disables duplicate actions', (tester) async {
    final repo = WorkflowRepo()..pending = Completer<void>();
    await mount(tester, repo);
    await tester.tap(find.text('Nhận việc'));
    await tester.pump();
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'Nhận việc'))
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'Từ chối'))
          .onPressed,
      isNull,
    );
    expect(repo.writes, 1);
    repo.pending!.complete();
    await tester.pumpAndSettle();
  });
  testWidgets('closed event hides all assignment actions', (tester) async {
    await mount(tester, WorkflowRepo(), closed: true);
    expect(find.text('Nhận việc'), findsNothing);
    expect(find.text('Từ chối'), findsNothing);
    expect(find.byType(FilledButton), findsNothing);
  });
  testWidgets(
    'rejection still reports success when mine filter removes its card',
    (tester) async {
      final repo = WorkflowRepo();
      await mount(tester, repo);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(TaskWorkflowActions)),
      );
      container.read(taskListProvider('E').notifier).setOnlyMine(true);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Từ chối'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Không thể nhận việc');
      await tester.tap(find.widgetWithText(FilledButton, 'Từ chối nhận việc'));
      await tester.pumpAndSettle();
      expect(find.byType(TaskWorkflowActions), findsNothing);
      expect(find.text('Đã từ chối công việc'), findsOneWidget);
    },
  );
  test('mine filter includes completed assigned tasks and excludes others', () {
    final a = TaskModel.fromJson({
      ...task().toJson(),
      'status': 'Completed',
      'canRespond': false,
      'canUpdateProgress': false,
    });
    final b = task(allowed: false);
    final state = TaskListState(tasks: [a, b], onlyMine: true);
    expect(state.filteredTasks, [a]);
    expect(a.canRespond, false);
    expect(a.assignedToMe, true);
  });
}
