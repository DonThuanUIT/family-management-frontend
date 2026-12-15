import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:familyfund_app/core/error/failures.dart';
import 'package:familyfund_app/features/event/data/models/event_models.dart';
import 'package:familyfund_app/features/event/data/datasources/event_remote_datasource.dart';
import 'package:familyfund_app/features/event/data/repositories/event_repository_impl.dart';
import 'package:familyfund_app/features/event/domain/repositories/event_repository.dart';
import 'package:familyfund_app/features/event/presentation/providers/event_providers.dart';
import 'package:familyfund_app/features/event/presentation/widgets/event_registration_section.dart';

class RegistrationFixture implements EventRepository {
  RegistrationModel? registration;
  int detailReads = 0;
  int listReads = 0;
  int summaryReads = 0;
  bool fail = false;
  DateTime? deadline;
  EventModel get event => EventModel(
    eventId: 'E01',
    eventName: 'Synthetic event',
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
    eventDatetime: DateTime(2030),
    location: 'Synthetic venue',
    estimatedBudget: 0,
    status: 'RegistrationOpen',
    personnel: const [],
    maxCapacity: 3,
    currentAttendees: registration?.isCancelled == false
        ? registration!.totalAttendees
        : 0,
    registrationDeadline: deadline,
  );
  @override
  Future<EventModel> getEventDetail(String id) async {
    detailReads++;
    return event;
  }

  @override
  Future<List<EventModel>> getEvents() async {
    listReads++;
    return [event];
  }

  @override
  Future<RegistrationModel?> getMyRegistration(String id) async => registration;
  RegistrationModel result(
    int total,
    int veg,
    int savory, [
    String status = 'Confirmed',
  ]) => RegistrationModel(
    registrationId: 'R01',
    eventId: 'E01',
    representativeMemberId: 'M01',
    representativeMemberName: 'Synthetic member',
    totalAttendees: total,
    vegetarianMeals: veg,
    savoryMeals: savory,
    status: status,
  );
  @override
  Future<RegistrationModel> registerAttendees(
    String id,
    RegisterAttendeesRequestDto request,
  ) async {
    if (fail) {
      throw const BusinessInvariantFailure(message: 'Đã hết hạn đăng ký.');
    }
    return registration = result(
      request.totalAttendees,
      request.vegetarianMeals,
      request.savoryMeals,
    );
  }

  @override
  Future<RegistrationModel> updateRegistration(
    String id,
    UpdateRegistrationRequestDto request,
  ) async => registration = result(
    request.totalAttendees,
    request.vegetarianMeals,
    request.savoryMeals,
  );
  @override
  Future<RegistrationModel> cancelRegistration(String id) async =>
      registration = result(3, 1, 2, 'Cancelled');
  @override
  Future<EventLogisticsSummaryModel> getEventRegistrationSummary(
    String eventId, {
    String? branchId,
  }) async {
    summaryReads++;
    return EventLogisticsSummaryModel.fromJson({
      'eventId': eventId,
      'totalAttendees': event.currentAttendees,
    });
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'mutations refresh registration, event detail, logistics and event list',
    () async {
      final fixture = RegistrationFixture();
      final container = ProviderContainer(
        overrides: [eventRepositoryProvider.overrideWithValue(fixture)],
      );
      addTearDown(container.dispose);
      final subscription = container.listen(
        eventDetailsProvider('E01'),
        (_, _) {},
      );
      addTearDown(subscription.close);
      await container.read(eventDetailsProvider('E01').future);
      const query = (eventId: 'E01', branchId: null);
      final logistics = container.listen(
        eventLogisticsSummaryProvider(query),
        (_, _) {},
      );
      addTearDown(logistics.close);
      await container.read(eventLogisticsSummaryProvider(query).future);
      final actions = container.read(registrationActionProvider.notifier);
      expect(
        await actions.registerAttendees(
          eventId: 'E01',
          request: RegisterAttendeesRequestDto(
            totalAttendees: 3,
            vegetarianMeals: 1,
            savoryMeals: 2,
          ),
        ),
        isNull,
      );
      expect(
        (await container.read(myRegistrationProvider('E01').future))!
            .totalAttendees,
        3,
      );
      expect(
        (await container.read(eventDetailsProvider('E01').future))
            .isCapacityFull,
        isTrue,
      );
      expect(
        await actions.cancelRegistration(eventId: 'E01', registrationId: 'R01'),
        isNull,
      );
      expect(
        (await container.read(eventDetailsProvider('E01').future))
            .isCapacityFull,
        isFalse,
      );
      expect(
        await actions.registerAttendees(
          eventId: 'E01',
          request: RegisterAttendeesRequestDto(
            totalAttendees: 2,
            vegetarianMeals: 1,
            savoryMeals: 1,
          ),
        ),
        isNull,
      );
      expect(fixture.registration!.registrationId, 'R01');
      expect(fixture.detailReads, greaterThanOrEqualTo(3));
      expect(fixture.listReads, 3);
      expect(
        (await container.read(eventLogisticsSummaryProvider(query).future))
            .totalAttendees,
        2,
      );
      expect(fixture.summaryReads, greaterThanOrEqualTo(2));
    },
  );
  test(
    'business failures keep server message and do not pretend success',
    () async {
      final fixture = RegistrationFixture()..fail = true;
      final container = ProviderContainer(
        overrides: [eventRepositoryProvider.overrideWithValue(fixture)],
      );
      addTearDown(container.dispose);
      final error = await container
          .read(registrationActionProvider.notifier)
          .registerAttendees(
            eventId: 'E01',
            request: RegisterAttendeesRequestDto(
              totalAttendees: 1,
              vegetarianMeals: 0,
              savoryMeals: 1,
            ),
          );
      expect(error, 'Đã hết hạn đăng ký.');
      expect(container.read(registrationActionProvider).hasError, isTrue);
      expect(fixture.registration, isNull);
      expect(fixture.listReads, 1);
    },
  );
  testWidgets(
    'full capacity keeps edit and cancel available for an existing household',
    (tester) async {
      final fixture = RegistrationFixture();
      fixture.registration = fixture.result(3, 1, 2);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [eventRepositoryProvider.overrideWithValue(fixture)],
          child: MaterialApp(
            home: Scaffold(
              body: EventRegistrationSection(event: fixture.event),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'Chỉnh sửa đăng ký'),
            )
            .onPressed,
        isNotNull,
      );
      expect(
        tester
            .widget<OutlinedButton>(
              find.widgetWithText(OutlinedButton, 'Hủy đăng ký'),
            )
            .onPressed,
        isNotNull,
      );
    },
  );
  test('repository translates Dio business and network failures to user-facing failures', () async {
    final dio = Dio(BaseOptions(baseUrl: 'http://localhost.invalid/api/v1/'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          handler.reject(
            DioException(
              requestOptions: request,
              response: Response(
                requestOptions: request,
                statusCode: 400,
                data: {'message': 'Sự kiện đã hết chỗ.'},
              ),
              type: DioExceptionType.badResponse,
            ),
          );
        },
      ),
    );
    final repository = EventRepositoryImpl(EventRemoteDataSource(dio));
    await expectLater(
      repository.cancelRegistration('R01'),
      throwsA(
        isA<BusinessInvariantFailure>().having(
          (failure) => failure.message,
          'message',
          'Sự kiện đã hết chỗ.',
        ),
      ),
    );
    dio.close();
  });
  for (final width in [390.0, 840.0, 1280.0]) {
    testWidgets('registration controls fit at $width px', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = Size(width, 900);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final fixture = RegistrationFixture()
        ..registration = RegistrationFixture().result(3, 1, 2);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [eventRepositoryProvider.overrideWithValue(fixture)],
          child: MaterialApp(
            home: Scaffold(
              body: EventRegistrationSection(event: fixture.event),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets(
    'far-future deadline (> 25 days) caps timer delay without rapid rebuilds',
    (tester) async {
      final fixture = RegistrationFixture()
        ..deadline = DateTime.now().add(const Duration(days: 90));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [eventRepositoryProvider.overrideWithValue(fixture)],
          child: MaterialApp(
            home: Scaffold(
              body: EventRegistrationSection(event: fixture.event),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));

      expect(
        tester
            .widget<ElevatedButton>(
              find.widgetWithText(ElevatedButton, 'Đăng Ký Tham Dự'),
            )
            .onPressed,
        isNotNull,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
