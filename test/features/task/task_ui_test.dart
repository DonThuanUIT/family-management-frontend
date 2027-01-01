import 'dart:async';

import 'package:dio/dio.dart';
import 'package:familyfund_app/core/network/dio_client.dart';
import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/features/event/data/models/event_models.dart';
import 'package:familyfund_app/features/event/data/repositories/event_repository_impl.dart';
import 'package:familyfund_app/features/event/domain/repositories/event_repository.dart';
import 'package:familyfund_app/features/task/data/models/task_models.dart';
import 'package:familyfund_app/features/task/data/repositories/task_repository_impl.dart';
import 'package:familyfund_app/features/task/domain/repositories/task_repository.dart';
import 'package:familyfund_app/features/task/presentation/providers/task_providers.dart';
import 'package:familyfund_app/features/task/presentation/screens/event_task_list_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeTaskRepository implements TaskRepository {
  @override
  Future<TaskModel> respondTask(
    String eventId,
    String taskId, {
    String? rejectionReason,
  }) async => throw UnimplementedError('Not used by this fixture');
  @override
  Future<TaskModel> updateProgress(
    String eventId,
    String taskId,
    int percent,
    String? note,
  ) async => throw UnimplementedError('Not used by this fixture');

  List<TaskModel> mockTasks;

  FakeTaskRepository({required this.mockTasks});

  @override
  Future<TaskModel> completeTask(String eventId, String taskId) async {
    final index = mockTasks.indexWhere(
      (task) => task.eventId == eventId && task.taskId == taskId,
    );
    final completed = mockTasks[index].copyWith(
      status: TaskStatusEnum.completed,
    );
    mockTasks[index] = completed;
    return completed;
  }

  @override
  Future<List<TaskModel>> getTasks(
    String eventId, {
    TaskStatusEnum? status,
    String? assignedMemberId,
    String? assignedBranchId,
  }) async {
    return mockTasks;
  }

  @override
  Future<TaskModel> getTaskDetail(String eventId, String taskId) async {
    return mockTasks.firstWhere((t) => t.taskId == taskId);
  }

  @override
  Future<TaskModel> createTask(
    String eventId,
    CreateTaskRequestDto request,
  ) async {
    final newTask = TaskModel(
      taskId: 'T-${mockTasks.length + 1}',
      eventId: eventId,
      taskName: request.taskName,
      details: request.details,
      advanceBudget: request.advanceBudget,
      deadline: request.deadline,
      status:
          (request.assignedMemberId != null || request.assignedBranchId != null)
          ? TaskStatusEnum.inProgress
          : TaskStatusEnum.unassigned,
      assignedMemberId: request.assignedMemberId,
      assignedBranchId: request.assignedBranchId,
      createdBy: 'USER-TEST',
    );
    mockTasks.add(newTask);
    return newTask;
  }

  @override
  Future<TaskModel> assignTask(
    String eventId,
    String taskId,
    AssignTaskRequestDto request,
  ) async {
    final index = mockTasks.indexWhere((t) => t.taskId == taskId);
    final old = mockTasks[index];
    final updated = old.copyWith(
      assignedMemberId: request.assignedMemberId,
      assignedBranchId: request.assignedBranchId,
      status: TaskStatusEnum.inProgress,
    );
    mockTasks[index] = updated;
    return updated;
  }
}

class FakeEventRepository implements EventRepository {
  final EventModel mockEvent;

  FakeEventRepository({required this.mockEvent});

  @override
  Future<List<EventModel>> getEvents() async => [mockEvent];

  @override
  Future<EventModel> getEventDetail(String eventId) async => mockEvent;

  @override
  Future<EventModel> createEvent(CreateEventRequestDto request) async =>
      mockEvent;

  @override
  Future<EventModel> updateEvent(
    String eventId,
    UpdateEventRequestDto request,
  ) async => mockEvent;

  @override
  Future<EventModel> updateEventStatus(
    String eventId,
    String newStatus,
  ) async => mockEvent;

  @override
  Future<List<EventPersonnelModel>> assignPersonnel(
    String eventId,
    AssignPersonnelRequestDto request,
  ) async {
    return [
      for (final item in request.personnel)
        EventPersonnelModel(memberId: item.memberId, eventRole: item.role),
    ];
  }

  @override
  Future<List<EventNotificationModel>> getEventNotifications(
    String eventId,
  ) async => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class FakeDualRbacNotifier extends DualRbacSessionNotifier {
  final DualRbacSession customSession;

  FakeDualRbacNotifier(this.customSession);

  @override
  DualRbacSession build() => customSession;
}

void main() {
  final testTasks = [
    TaskModel(
      taskId: 'T-01',
      eventId: 'EV-01',
      taskName: 'Mua sắm lễ vật hương hoa',
      details: 'Liên hệ chợ đầu mối chuẩn bị hoa cúc vàng',
      advanceBudget: 3500000,
      deadline: DateTime.now().add(const Duration(days: 3)),
      status: TaskStatusEnum.inProgress,
      assignedMemberId: 'M-01',
      assignedMemberName: 'Nguyễn Văn Nam',
      createdBy: 'ADMIN',
    ),
    TaskModel(
      taskId: 'T-02',
      eventId: 'EV-01',
      taskName: 'Dựng rạp sân chính và bàn ghế',
      details: 'Dựng 10 gian rạp và 50 bộ bàn ghế',
      advanceBudget: 8000000,
      deadline: DateTime.now().subtract(const Duration(days: 1)),
      status: TaskStatusEnum.overdue,
      assignedBranchId: 'B-01',
      assignedBranchName: 'Chi Đệ Nhất',
      createdBy: 'ADMIN',
    ),
    TaskModel(
      taskId: 'T-03',
      eventId: 'EV-01',
      taskName: 'Soạn bài văn tế Tổ tiên',
      details: 'Đã hoàn thành duyệt bài cùng các cụ cao niên',
      advanceBudget: 500000,
      deadline: DateTime.now().subtract(const Duration(days: 2)),
      status: TaskStatusEnum.completed,
      assignedMemberId: 'M-02',
      assignedMemberName: 'Vũ Văn B',
      createdBy: 'ADMIN',
    ),
  ];

  final openEvent = EventModel(
    eventId: 'EV-01',
    eventName: 'Đại Lễ Giỗ Tổ Tiên Lạc',
    eventDatetime: DateTime.now().add(const Duration(days: 10)),
    status: 'RegistrationOpen',
    estimatedBudget: 50000000,
    location: 'Từ Đường Vũ Tộc',
    createdAt: DateTime(2026, 1, 1),
    updatedAt: DateTime(2026, 1, 1),
    personnel: const [
      EventPersonnelModel(memberId: 'USER-TEST', eventRole: 'HeadOfOrganizer'),
    ],
  );

  final closedEvent = EventModel(
    eventId: 'EV-02',
    eventName: 'Lễ Hạ Điền Năm Ngoái',
    eventDatetime: DateTime(2025, 10, 1, 8, 0),
    status: 'Closed',
    estimatedBudget: 20000000,
    location: 'Từ Đường',
    createdAt: DateTime(2025, 1, 1),
    updatedAt: DateTime(2025, 10, 2),
    personnel: const [
      EventPersonnelModel(memberId: 'USER-TEST', eventRole: 'HeadOfOrganizer'),
    ],
  );

  const testSession = DualRbacSession(
    accountId: 'ACC-1',
    memberId: 'USER-TEST',
    fullName: 'Trưởng Ban Tổ Chức',
    branchName: 'Chi Đệ Nhất',
    globalRoles: {SystemRole.roleClanHead},
  );

  testWidgets(
    'EventTaskListScreen renders tasks, KPI cards, and status badges',
    (WidgetTester tester) async {
      final fakeTaskRepo = FakeTaskRepository(mockTasks: List.from(testTasks));
      final fakeEventRepo = FakeEventRepository(mockEvent: openEvent);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            taskRepositoryProvider.overrideWithValue(fakeTaskRepo),
            eventRepositoryProvider.overrideWithValue(fakeEventRepo),
            dualRbacSessionProvider.overrideWith(
              () => FakeDualRbacNotifier(testSession),
            ),
          ],
          child: const MaterialApp(home: EventTaskListScreen(eventId: 'EV-01')),
        ),
      );

      await tester.pumpAndSettle();

      // 1. Header & Event Information
      expect(find.text('Công việc cần chuẩn bị'), findsOneWidget);
      expect(find.text('Đại Lễ Giỗ Tổ Tiên Lạc'), findsOneWidget);

      // 2. Action buttons for authorized user in Open event
      expect(find.text('Tạo việc'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Mua sắm lễ vật hương hoa'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      // 3. Task cards rendered
      expect(find.text('Mua sắm lễ vật hương hoa'), findsOneWidget);
      expect(find.text('Dựng rạp sân chính và bàn ghế'), findsOneWidget);
      expect(find.text('Soạn bài văn tế Tổ tiên'), findsOneWidget);

      // 4. Assignee badges
      expect(find.text('Nguyễn Văn Nam'), findsOneWidget);
      expect(find.text('Chi Đệ Nhất'), findsOneWidget);

      // 5. Advance budget display
      expect(find.textContaining('3.500.000'), findsWidgets);
      expect(find.textContaining('8.000.000'), findsWidgets);
    },
  );

  testWidgets(
    'Reassignment shows save errors and keeps the confirmed assignee',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 950);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final original = testTasks.first;
      final newTask = original.copyWith(
        assignedMemberId: 'MEM_NEW',
        assignedMemberName: 'Người phụ trách mới',
      );
      final releaseStaleList = Completer<void>();
      var taskListLoads = 0;
      var saveAttempts = 0;
      final dio = Dio()
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (request, handler) async {
              Object? data;
              switch (request.path) {
                case '/events/EV-01/tasks':
                  if (++taskListLoads > 1) await releaseStaleList.future;
                  data = [original.toJson()];
                case '/events/EV-01/tasks/T-01/assign':
                  expect(request.method, 'POST');
                  expect(request.data, {'assignedMemberId': 'MEM_NEW'});
                  if (++saveAttempts == 1) {
                    handler.reject(
                      DioException.badResponse(
                        statusCode: 400,
                        requestOptions: request,
                        response: Response(
                          requestOptions: request,
                          statusCode: 400,
                          data: {'message': 'Máy chủ từ chối phân công'},
                        ),
                      ),
                    );
                    return;
                  }
                  data = original.toJson();
                case '/events/EV-01/tasks/T-01':
                  data = newTask.toJson();
                case '/advances':
                  data = [];
                case '/branches/tree':
                  data = {'branchId': 'BR_A', 'children': []};
                case 'members':
                  data = [
                    {
                      'memberId': 'MEM_NEW',
                      'fullName': newTask.assignedMemberName,
                    },
                  ];
                default:
                  throw StateError('Unexpected request: ${request.path}');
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
      final container = ProviderContainer(
        overrides: [
          dioClientProvider.overrideWithValue(dio),
          eventRepositoryProvider.overrideWithValue(
            FakeEventRepository(mockEvent: openEvent),
          ),
          dualRbacSessionProvider.overrideWith(
            () => FakeDualRbacNotifier(testSession),
          ),
        ],
      );
      addTearDown(dio.close);
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: EventTaskListScreen(eventId: 'EV-01')),
        ),
      );
      await tester.pumpAndSettle();
      final refresh = container
          .read(taskListProvider('EV-01').notifier)
          .loadTasks();
      await tester.pumpAndSettle();

      final reassign = find.text('Giao lại');
      await tester.ensureVisible(reassign);
      await tester.tap(reassign);
      await tester.pumpAndSettle();
      final save = find.widgetWithText(ElevatedButton, 'Giao việc');
      expect(tester.widget<ElevatedButton>(save).onPressed, isNull);
      await tester.tap(find.text('Chọn lại'));
      await tester.pumpAndSettle();
      expect(find.text('Bỏ chọn người phụ trách'), findsNothing);
      await tester.tap(find.text('Người phụ trách mới'));
      await tester.tap(find.text('Xác nhận'));
      await tester.pumpAndSettle();

      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.text('Máy chủ từ chối phân công'), findsOneWidget);
      await tester.tap(save);
      await tester.pumpAndSettle();
      releaseStaleList.complete();
      await tester.pumpAndSettle();
      await refresh;

      expect(saveAttempts, 2);
      expect(save, findsNothing);
      expect(find.text('Người phụ trách mới'), findsOneWidget);
      expect(find.text(original.assignedMemberName!), findsNothing);
    },
  );

  testWidgets('Completing a task moves it to the Đã xong tab', (tester) async {
    tester.view.physicalSize = const Size(1280, 950);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final task = testTasks.first;
    final taskRepo = FakeTaskRepository(mockTasks: [task]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          taskRepositoryProvider.overrideWithValue(taskRepo),
          eventRepositoryProvider.overrideWithValue(
            FakeEventRepository(mockEvent: openEvent),
          ),
          dualRbacSessionProvider.overrideWith(
            () => FakeDualRbacNotifier(testSession),
          ),
        ],
        child: const MaterialApp(home: EventTaskListScreen(eventId: 'EV-01')),
      ),
    );
    await tester.pumpAndSettle();

    final completeButton = find.text('Đánh dấu hoàn thành');
    await tester.ensureVisible(completeButton);
    await tester.pumpAndSettle();
    await tester.tap(completeButton);
    await tester.pumpAndSettle();
    expect(taskRepo.mockTasks.single.status, TaskStatusEnum.inProgress);
    await tester.tap(find.text('Hoàn thành'));
    await tester.pumpAndSettle();

    expect(taskRepo.mockTasks.single.status, TaskStatusEnum.completed);
    expect(completeButton, findsNothing);
    final completedFilter = find.text('Đã xong (1)');
    await tester.ensureVisible(completedFilter);
    await tester.pumpAndSettle();
    await tester.tap(completedFilter);
    await tester.pumpAndSettle();
    expect(find.text(task.taskName), findsOneWidget);
    expect(find.text('Đã hoàn thành'), findsWidgets);
  });

  testWidgets('EventTaskListScreen filters tasks by status tab', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final fakeTaskRepo = FakeTaskRepository(mockTasks: List.from(testTasks));
    final fakeEventRepo = FakeEventRepository(mockEvent: openEvent);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          taskRepositoryProvider.overrideWithValue(fakeTaskRepo),
          eventRepositoryProvider.overrideWithValue(fakeEventRepo),
          dualRbacSessionProvider.overrideWith(
            () => FakeDualRbacNotifier(testSession),
          ),
        ],
        child: const MaterialApp(home: EventTaskListScreen(eventId: 'EV-01')),
      ),
    );

    await tester.pumpAndSettle();

    // Tap filter "Quá hạn (1)"
    await tester.tap(find.text('Quá hạn (1)'));
    await tester.pumpAndSettle();

    expect(find.text('Dựng rạp sân chính và bàn ghế'), findsOneWidget);
    expect(find.text('Mua sắm lễ vật hương hoa'), findsNothing);
    expect(find.text('Soạn bài văn tế Tổ tiên'), findsNothing);

    // Tap filter "Đã xong (1)"
    await tester.tap(find.text('Đã xong (1)'));
    await tester.pumpAndSettle();

    expect(find.text('Soạn bài văn tế Tổ tiên'), findsOneWidget);
    expect(find.text('Dựng rạp sân chính và bàn ghế'), findsNothing);
  });

  testWidgets(
    'EventTaskListScreen renders Closed banner and blocks creation when event is Closed',
    (WidgetTester tester) async {
      final fakeTaskRepo = FakeTaskRepository(mockTasks: List.from(testTasks));
      final fakeEventRepo = FakeEventRepository(mockEvent: closedEvent);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            taskRepositoryProvider.overrideWithValue(fakeTaskRepo),
            eventRepositoryProvider.overrideWithValue(fakeEventRepo),
            dualRbacSessionProvider.overrideWith(
              () => FakeDualRbacNotifier(testSession),
            ),
          ],
          child: const MaterialApp(home: EventTaskListScreen(eventId: 'EV-02')),
        ),
      );

      await tester.pumpAndSettle();

      // 1. Closed warning banner must be shown
      expect(find.text('Sự kiện đã kết thúc và khóa sổ'), findsOneWidget);

      // 2. Create task floating button must NOT be rendered
      expect(find.text('Tạo việc'), findsNothing);
      expect(find.text('Thêm công việc'), findsNothing);
    },
  );

  testWidgets('EventTaskListScreen renders Empty State when no tasks exist', (
    WidgetTester tester,
  ) async {
    final fakeTaskRepo = FakeTaskRepository(mockTasks: []);
    final fakeEventRepo = FakeEventRepository(mockEvent: openEvent);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          taskRepositoryProvider.overrideWithValue(fakeTaskRepo),
          eventRepositoryProvider.overrideWithValue(fakeEventRepo),
          dualRbacSessionProvider.overrideWith(
            () => FakeDualRbacNotifier(testSession),
          ),
        ],
        child: const MaterialApp(home: EventTaskListScreen(eventId: 'EV-01')),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Chưa có công việc nào'), findsOneWidget);
    expect(find.text('Thêm công việc'), findsOneWidget);
  });

  testWidgets(
    'EventTaskListScreen refreshes automatically when re-entered without manual tap',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final dynamicTasks = <TaskModel>[testTasks.first];
      final fakeTaskRepo = FakeTaskRepository(mockTasks: dynamicTasks);
      final fakeEventRepo = FakeEventRepository(mockEvent: openEvent);
      final addedTask = TaskModel(
        taskId: 'T-NEW',
        eventId: 'EV-01',
        taskName: 'Công việc mới tạo QA',
        details: 'Được tạo từ màn hình khác',
        advanceBudget: 1000000,
        deadline: DateTime.now().add(const Duration(days: 5)),
        status: TaskStatusEnum.inProgress,
        assignedMemberId: 'M-01',
        assignedMemberName: 'Nguyễn Văn Nam',
        createdBy: 'ADMIN',
      );

      final container = ProviderContainer(
        overrides: [
          taskRepositoryProvider.overrideWithValue(fakeTaskRepo),
          eventRepositoryProvider.overrideWithValue(fakeEventRepo),
          dualRbacSessionProvider.overrideWith(
            () => FakeDualRbacNotifier(testSession),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: EventTaskListScreen(eventId: 'EV-01')),
        ),
      );
      await tester.pumpAndSettle();
      expect(container.read(taskListProvider('EV-01')).tasks.length, 1);
      expect(find.text(addedTask.taskName), findsNothing);

      // Leave the screen and simulate a new task created server-side.
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: Scaffold(body: Text('Other Screen'))),
        ),
      );
      await tester.pumpAndSettle();
      dynamicTasks.add(addedTask);

      // Re-enter EventTaskListScreen without tapping manual Refresh.
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: EventTaskListScreen(eventId: 'EV-01')),
        ),
      );
      await tester.pumpAndSettle();
      expect(container.read(taskListProvider('EV-01')).tasks.length, 2);
      expect(find.text(addedTask.taskName), findsOneWidget);
    },
  );
}
