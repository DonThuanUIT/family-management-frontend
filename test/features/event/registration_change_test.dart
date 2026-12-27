import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:familyfund_app/core/security/rbac_models.dart';
import 'package:familyfund_app/features/event/data/datasources/event_remote_datasource.dart';
import 'package:familyfund_app/features/event/data/models/event_models.dart';
import 'package:familyfund_app/features/event/data/repositories/event_repository_impl.dart';
import 'package:familyfund_app/features/event/presentation/widgets/event_registration_section.dart';
import 'package:familyfund_app/features/event/presentation/widgets/registration_review_dialog.dart';

const member = DualRbacSession(
  accountId: 'A',
  memberId: 'M',
  fullName: 'Test',
  branchName: 'Branch',
  managedBranchId: '',
  globalRoles: {SystemRole.roleMember},
);

class Session extends DualRbacSessionNotifier {
  @override
  DualRbacSession build() => member;
}

class Repository extends EventRepositoryImpl {
  Repository() : super(EventRemoteDataSource(Dio()));
  String status = 'RegistrationClosed';
  String role = 'OrganizerMember';
  String state = 'Confirmed';
  bool fail = false;
  RegistrationChange? sent;
  @override
  Future<EventModel> getEventDetail(String id) async => event;
  @override
  Future<List<EventModel>> getEvents() async => [event];
  EventModel get event => EventModel(
    eventId: 'E',
    eventName: 'Test',
    eventDatetime: DateTime(2030),
    location: 'Test',
    status: status,
    registrationDeadline: DateTime(2020),
    createdAt: DateTime(2020),
    updatedAt: DateTime(2020),
    personnel: [EventPersonnelModel(memberId: 'M', eventRole: role)],
  );
  RegistrationModel get row => RegistrationModel.fromJson({
    'eventId': 'E',
    'registrationId': 'R',
    'representativeMemberId': 'M',
    'representativeMemberName': 'Test',
    'totalAttendees': 2,
    'vegetarianMeals': 1,
    'savoryMeals': 1,
    'status': state,
    'proposedTotalAttendees': 3,
    'proposedVegetarianMeals': 2,
    'proposedSavoryMeals': 1,
    'modificationReason': 'Change',
  });
  @override
  Future<RegistrationModel?> getMyRegistration(String id) async => row;
  @override
  Future<List<RegistrationModel>> pendingRegistrations(String id) async =>
      row.pending ? [row] : [];
  @override
  Future<RegistrationModel> submitRegistrationChange(
    String id,
    String reg,
    RegistrationChange change,
  ) async {
    if (fail) throw StateError('sensitive detail');
    sent = change;
    state = switch (change.action) {
      'request-modification' => 'PendingModification',
      'request-cancellation' => 'PendingCancellation',
      _ => 'Confirmed',
    };
    return row;
  }
}

Future<void> mount(WidgetTester t, Repository repo, double width) async {
  t.view.physicalSize = Size(width, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        dualRbacSessionProvider.overrideWith(Session.new),
        eventRepositoryProvider.overrideWithValue(repo),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: EventRegistrationSection(event: repo.event),
          ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> tap(WidgetTester t, String label) async {
  final item = find.text(label).last;
  await t.ensureVisible(item);
  await t.tap(item);
  await t.pumpAndSettle();
}

void main() {
  test('request paths, reason keys and paginated pending list', () async {
    final dio = Dio();
    final calls = <RequestOptions>[];
    final row = {
      'eventId': 'E',
      'registrationId': 'R',
      'status': 'PendingCancellation',
      'modificationReason': 'Test',
    };
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (req, handler) {
          calls.add(req);
          final page = req.queryParameters['page'];
          final data = req.method == 'POST'
              ? row
              : {
                  'content': [
                    page == 0 ? {...row, 'status': 'Confirmed'} : row,
                  ],
                  'page': {'number': page, 'totalPages': 2},
                };
          handler.resolve(
            Response(
              requestOptions: req,
              statusCode: 200,
              data: {'success': true, 'data': data},
            ),
          );
        },
      ),
    );
    final repo = EventRepositoryImpl(EventRemoteDataSource(dio));
    expect((await repo.pendingRegistrations('E')).single.registrationId, 'R');
    expect(calls.length, 2);
    for (final action in [
      RegistrationChange.cancel(' Test '),
      RegistrationChange.review(false, ' Test '),
      RegistrationChange.modify(
        const UpdateRegistrationRequestDto(totalAttendees: 2),
        ' Test ',
      ),
    ]) {
      await repo.submitRegistrationChange('E', 'R', action);
    }
    expect(calls[2].path, 'events/E/registrations/R/request-cancellation');
    expect(calls[2].data, {'cancellationReason': 'Test'});
    expect(calls[3].path, 'events/E/registrations/R/review');
    expect(calls[3].data, {'approved': false, 'rejectionReason': 'Test'});
    expect(calls[4].path, 'events/E/registrations/R/request-modification');
    expect(calls[4].data['modificationReason'], 'Test');
  });
  for (final cancel in [true, false]) {
    testWidgets('late request cancel=$cancel validates before submitting', (
      t,
    ) async {
      final repo = Repository()
        ..status = cancel ? 'RegistrationClosed' : 'RegistrationOpen';
      await mount(t, repo, 390);
      expect(find.text('Yêu cầu thay đổi đăng ký'), findsNothing);
      await tap(t, cancel ? 'Xin hủy đăng ký' : 'Xin sửa đăng ký');
      await tap(t, 'Gửi yêu cầu');
      expect(find.text('Vui lòng nhập lý do.'), findsOneWidget);
      await t.enterText(find.byType(TextFormField).last, 'Change');
      if (!cancel) {
        await t.enterText(find.byType(TextFormField).first, '2147483648');
        await tap(t, 'Gửi yêu cầu');
        expect(
          find.text('Số bạn nhập quá lớn. Vui lòng kiểm tra lại.'),
          findsOneWidget,
        );
        expect(repo.sent, isNull);
        await t.enterText(find.byType(TextFormField).first, '1');
        await tap(t, 'Gửi yêu cầu');
        expect(repo.sent, isNull);
        await t.enterText(find.byType(TextFormField).first, '3');
      }
      await tap(t, 'Gửi yêu cầu');
      expect(
        repo.sent?.action,
        cancel ? 'request-cancellation' : 'request-modification',
      );
      if (!cancel) expect(repo.sent?.body['proposedTotalAttendees'], 3);
      expect(
        find.text(
          cancel
              ? 'Đang chờ Ban tổ chức duyệt yêu cầu hủy'
              : 'Đang chờ Ban tổ chức duyệt thay đổi',
        ),
        findsOneWidget,
      );
      expect(find.text('Gửi yêu cầu'), findsNothing);
    });
  }
  for (final approve in [true, false]) {
    testWidgets('review pending registration approved=$approve', (t) async {
      final repo = Repository()
        ..role = 'HeadOfOrganizer'
        ..state = approve ? 'PendingCancellation' : 'PendingModification';
      await mount(t, repo, approve ? 390 : 1280);
      await tap(t, 'Yêu cầu thay đổi đăng ký');
      if (!approve) expect(find.text('Đề xuất'), findsOneWidget);
      await tap(t, approve ? 'Duyệt' : 'Từ chối');
      if (!approve) {
        await tap(t, 'Xác nhận từ chối');
        expect(repo.sent, isNull);
        await t.enterText(find.byType(TextFormField), 'Full');
      }
      await tap(t, approve ? 'Xác nhận duyệt' : 'Xác nhận từ chối');
      expect(repo.sent?.body, {
        'approved': approve,
        if (!approve) 'rejectionReason': 'Full',
      });
      expect(find.text('Không có yêu cầu chờ duyệt.'), findsOneWidget);
    });
  }
  testWidgets(
    'failed submit keeps dialog open and allows retry without leaking details',
    (t) async {
      final repo = Repository()..fail = true;
      await mount(t, repo, 390);
      await tap(t, 'Xin hủy đăng ký');
      await t.enterText(find.byType(TextFormField), 'Change');
      await tap(t, 'Gửi yêu cầu');
      expect(
        find.textContaining('Không thể thực hiện thay đổi'),
        findsOneWidget,
      );
      expect(find.textContaining('sensitive detail'), findsNothing);
      repo.fail = false;
      await tap(t, 'Gửi yêu cầu');
      expect(repo.sent?.body['cancellationReason'], 'Change');
    },
  );

  test(
    'review requires active head or system manager and correct lifecycle',
    () {
      final repo = Repository();
      expect(canReviewRegistration(member, repo.event), isFalse);
      repo.role = 'HeadOfOrganizer';
      expect(canReviewRegistration(member, repo.event), isTrue);
      for (final status in ['Draft', 'Ongoing', 'Ended', 'Closed']) {
        repo.status = status;
        expect(canReviewRegistration(member, repo.event), isFalse);
      }
    },
  );
}
