import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/error/failures.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/repositories/event_repository.dart';
import '../datasources/event_remote_datasource.dart';
import '../models/event_budget_models.dart';
import '../models/event_models.dart';

import '../../../../core/l10n/app_translator.dart';

class EventRepositoryImpl implements EventRepository {
  final EventRemoteDataSource _remoteDataSource;

  EventRepositoryImpl(this._remoteDataSource);

  @override
  Future<List<EventModel>> getEvents() => _remoteDataSource.getEvents();

  @override
  Future<EventModel> getEventDetail(String eventId) =>
      _remoteDataSource.getEventDetail(eventId);

  @override
  Future<EventModel> createEvent(CreateEventRequestDto request) =>
      _remoteDataSource.createEvent(request);

  @override
  Future<EventModel> updateEvent(
    String eventId,
    UpdateEventRequestDto request,
  ) => _remoteDataSource.updateEvent(eventId, request);

  @override
  Future<EventModel> updateEventStatus(String eventId, String newStatus) =>
      _remoteDataSource.updateEventStatus(eventId, newStatus);

  @override
  Future<List<EventPersonnelModel>> assignPersonnel(
    String eventId,
    AssignPersonnelRequestDto request,
  ) => _remoteDataSource.assignPersonnel(eventId, request);

  @override
  Future<List<EventNotificationModel>> getEventNotifications(String eventId) =>
      _remoteDataSource.getEventNotifications(eventId);

  @override
  Future<RegistrationModel> submitRegistrationChange(
    String eventId,
    String registrationId,
    RegistrationChange change,
  ) => _registrationAction(
    () => _remoteDataSource.submitRegistrationChange(
      eventId,
      registrationId,
      change,
    ),
  );

  @override
  Future<List<RegistrationModel>> pendingRegistrations(String eventId) =>
      _registrationAction(
        () => _remoteDataSource.pendingRegistrations(eventId),
      );

  @override
  Future<RegistrationModel?> getMyRegistration(String eventId) =>
      _remoteDataSource.getMyRegistration(eventId);

  @override
  Future<RegistrationModel> registerAttendees(
    String eventId,
    RegisterAttendeesRequestDto request,
  ) => _registrationAction(
    () => _remoteDataSource.registerAttendees(eventId, request),
  );

  @override
  Future<RegistrationModel> updateRegistration(
    String registrationId,
    UpdateRegistrationRequestDto request,
  ) => _registrationAction(
    () => _remoteDataSource.updateRegistration(registrationId, request),
  );

  @override
  Future<RegistrationModel> cancelRegistration(String registrationId) =>
      _registrationAction(
        () => _remoteDataSource.cancelRegistration(registrationId),
      );

  Future<T> _registrationAction<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on DioException catch (error) {
      if (error.response == null) throw const NetworkFailure();
      final body = error.response?.data;
      final message = body is Map && body['message'] is String
          ? body['message'] as String
          : appTr('Không thể cập nhật đăng ký. Vui lòng thử lại.');
      final status = error.response?.statusCode;
      if (status == 401) throw UnauthorizedFailure(message: message);
      if (status == 403) throw ForbiddenFailure(message: message);
      if (status == 400 || status == 409) {
        throw BusinessInvariantFailure(message: message, statusCode: status);
      }
      throw ServerFailure(message: message, statusCode: status);
    }
  }

  @override
  Future<EventLogisticsSummaryModel> getEventRegistrationSummary(
    String eventId, {
    String? branchId,
  }) => _remoteDataSource.getEventRegistrationSummary(
    eventId,
    branchId: branchId,
  );

  @override
  Future<Uint8List> exportEventRegistrationSummary(
    String eventId, {
    String? branchId,
    String format = 'xlsx',
  }) => _remoteDataSource.exportEventRegistrationSummary(
    eventId,
    branchId: branchId,
    format: format,
  );

  @override
  Future<EventBudgetSummaryModel> getEventBudgetSummary(String eventId) =>
      _remoteDataSource.getEventBudgetSummary(eventId);
}

final eventRepositoryProvider = Provider<EventRepository>((ref) {
  final remoteDataSource = ref.watch(eventRemoteDataSourceProvider);
  return EventRepositoryImpl(remoteDataSource);
});
