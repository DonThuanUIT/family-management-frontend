import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:familyfund_app/features/event/data/datasources/event_remote_datasource.dart';
import 'package:familyfund_app/features/event/data/repositories/event_repository_impl.dart';
import 'package:familyfund_app/features/event/data/models/event_models.dart';

// Local opt-in against the disposable PostgreSQL-backed Spring integration fixture.
// The backend fixture supplies only synthetic credentials through process environment.
void main() {
  final url = Platform.environment['FEATURE01_API_URL'];
  test(
    'Flutter repository -> real HTTP backend -> migrated PostgreSQL registration lifecycle',
    () async {
      final dio = Dio(
        BaseOptions(
          baseUrl: url!,
          headers: {
            'Authorization':
                'Bearer ${Platform.environment['FEATURE01_TOKEN']}',
            'X-Clan-Id': Platform.environment['FEATURE01_CLAN'],
          },
        ),
      );
      addTearDown(() => dio.close());
      final repo = EventRepositoryImpl(EventRemoteDataSource(dio));
      final event = Platform.environment['FEATURE01_EVENT']!;
      final first = await repo.registerAttendees(
        event,
        RegisterAttendeesRequestDto(
          totalAttendees: 3,
          vegetarianMeals: 1,
          savoryMeals: 2,
        ),
      );
      expect(
        (await repo.getMyRegistration(event))!.registrationId,
        first.registrationId,
      );
      expect((await repo.getEventRegistrationSummary(event)).totalAttendees, 3);
      await repo.updateRegistration(
        first.registrationId,
        UpdateRegistrationRequestDto(
          totalAttendees: 2,
          vegetarianMeals: 1,
          savoryMeals: 1,
        ),
      );
      expect((await repo.getEventRegistrationSummary(event)).totalAttendees, 2);
      await repo.cancelRegistration(first.registrationId);
      expect((await repo.getEventRegistrationSummary(event)).totalAttendees, 0);
      final again = await repo.registerAttendees(
        event,
        RegisterAttendeesRequestDto(
          totalAttendees: 4,
          vegetarianMeals: 1,
          savoryMeals: 3,
        ),
      );
      expect(again.registrationId, first.registrationId);
      expect((await repo.getEventDetail(event)).effectiveRemainingSlots, 1);
      final csv = await repo.exportEventRegistrationSummary(
        event,
        format: 'csv',
      );
      expect(String.fromCharCodes(csv), contains(first.registrationId));
      final xlsx = await repo.exportEventRegistrationSummary(
        event,
        format: 'xlsx',
      );
      expect(xlsx.take(2), [0x50, 0x4b]);
      await repo.cancelRegistration(first.registrationId);
    },
    skip: url == null
        ? 'Requires the isolated Feature01 backend HTTP fixture.'
        : false,
  );
}
