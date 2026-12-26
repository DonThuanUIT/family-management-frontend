import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../../finance/data/models/ledger_adjustment_models.dart';
import '../models/event_budget_models.dart';
import '../models/event_lock_precheck_models.dart';
import '../models/event_models.dart';

import '../../../../core/l10n/app_translator.dart';

class EventRemoteDataSource {
  EventRemoteDataSource(this._dio);

  final Dio _dio;

  T _readData<T>(Response<dynamic> response, T Function(Object?) parse) {
    final body = response.data;
    if (body is! Map<String, dynamic> || body['success'] != true) {
      throw FormatException(
        appTr('Máy chủ trả về dữ liệu sự kiện không hợp lệ'),
      );
    }
    return parse(body['data']);
  }

  List<T> _readList<T>(Object? data, T Function(Map<String, dynamic>) parse) {
    return (data as List)
        .map((item) => parse(item as Map<String, dynamic>))
        .toList();
  }

  Future<List<EventModel>> getEvents() async {
    final response = await _dio.get('events');
    return _readData(response, (data) => _readList(data, EventModel.fromJson));
  }

  Future<EventModel> getEventDetail(String eventId) async {
    final response = await _dio.get('events/$eventId');
    return _readData(response, (data) {
      if (data is! Map<String, dynamic> ||
          data['eventId'] != eventId ||
          data['personnel'] is! List) {
        throw FormatException(appTr('Chi tiết sự kiện không hợp lệ'));
      }
      return EventModel.fromJson(data);
    });
  }

  Future<EventModel> createEvent(CreateEventRequestDto request) async {
    final response = await _dio.post('events', data: request.toJson());
    return _readData(
      response,
      (data) => EventModel.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<EventModel> updateEvent(
    String eventId,
    UpdateEventRequestDto request,
  ) async {
    final response = await _dio.put('events/$eventId', data: request.toJson());
    return _readData(
      response,
      (data) => EventModel.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<EventModel> updateEventStatus(String eventId, String newStatus) async {
    final response = await _dio.patch(
      'events/$eventId/status',
      data: UpdateEventStatusRequestDto(newStatus: newStatus).toJson(),
    );
    return _readData(
      response,
      (data) => EventModel.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<List<EventNotificationModel>> getEventNotifications(
    String eventId,
  ) async {
    final response = await _dio.get('events/$eventId/notifications');
    return _readData(
      response,
      (data) => _readList(data, EventNotificationModel.fromJson),
    );
  }

  Future<List<EventPersonnelModel>> assignPersonnel(
    String eventId,
    AssignPersonnelRequestDto request,
  ) async {
    final response = await _dio.post(
      'events/$eventId/personnel',
      data: request.toJson(),
    );
    return _readData(
      response,
      (data) => _readList(data, EventPersonnelModel.fromJson),
    );
  }

  Future<RegistrationModel> submitRegistrationChange(
    String eventId,
    String registrationId,
    RegistrationChange change,
  ) async {
    final response = await _dio.post(
      'events/$eventId/registrations/$registrationId/${change.action}',
      data: change.body,
    );
    return _readData(
      response,
      (data) => RegistrationModel.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<List<RegistrationModel>> pendingRegistrations(String eventId) async {
    final pending = <String, RegistrationModel>{};
    for (var page = 0; ; page++) {
      final response = await _dio.get(
        'events/$eventId/registrations',
        queryParameters: {
          'page': page,
          'size': 50,
          'sort': 'registrationId,asc',
        },
      );
      final data = _readData(response, (raw) => raw as Map<String, dynamic>);
      final meta = data['page'] as Map? ?? data;
      final pages = meta['totalPages'] as int;
      if (meta['number'] != page) {
        throw FormatException(appTr('Sai trang đăng ký'));
      }
      for (final row in _readList(
        data['content'],
        RegistrationModel.fromJson,
      )) {
        if (row.pending && row.eventId == eventId) {
          pending[row.registrationId] = row;
        }
      }
      if (page + 1 >= pages) return pending.values.toList();
    }
  }

  Future<RegistrationModel?> getMyRegistration(String eventId) async {
    try {
      final response = await _dio.get('events/$eventId/registrations/me');
      return _readData<RegistrationModel?>(
        response,
        (data) => data == null
            ? null
            : RegistrationModel.fromJson(data as Map<String, dynamic>),
      );
    } on DioException catch (error) {
      final body = error.response?.data;
      if (error.response?.statusCode == 404 &&
          body is Map &&
          body['message'] ==
              appTr('Hộ gia đình của bạn chưa đăng ký tham gia sự kiện này')) {
        return null;
      }
      rethrow;
    }
  }

  Future<RegistrationModel> registerAttendees(
    String eventId,
    RegisterAttendeesRequestDto request,
  ) async {
    final response = await _dio.post(
      'events/$eventId/registrations',
      data: request.toJson(),
    );
    return _readData(
      response,
      (data) => RegistrationModel.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<RegistrationModel> updateRegistration(
    String registrationId,
    UpdateRegistrationRequestDto request,
  ) async {
    final response = await _dio.put(
      'registrations/$registrationId',
      data: request.toJson(),
    );
    return _readData(
      response,
      (data) => RegistrationModel.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<RegistrationModel> cancelRegistration(String registrationId) async {
    final response = await _dio.delete('registrations/$registrationId');
    return _readData(
      response,
      (data) => RegistrationModel.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<EventLogisticsSummaryModel> getEventRegistrationSummary(
    String eventId, {
    String? branchId,
  }) async {
    final response = await _dio.get(
      'events/$eventId/registration-summary',
      queryParameters: {
        if (branchId != null && branchId.trim().isNotEmpty)
          'branchId': branchId.trim(),
      },
    );
    return _readData(
      response,
      (data) =>
          EventLogisticsSummaryModel.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<Uint8List> exportEventRegistrationSummary(
    String eventId, {
    String? branchId,
    String format = 'xlsx',
  }) async {
    final response = await _dio.get<List<int>>(
      'events/$eventId/registration-summary/export',
      queryParameters: {
        if (branchId != null && branchId.trim().isNotEmpty)
          'branchId': branchId.trim(),
        'format': format,
      },
      options: Options(responseType: ResponseType.bytes),
    );
    final data = response.data;
    if (data == null)
      throw FormatException(appTr('Không nhận được tệp danh sách hậu cần'));
    return Uint8List.fromList(data);
  }

  Future<EventBudgetSummaryModel> getEventBudgetSummary(String eventId) async {
    final response = await _dio.get('events/$eventId/budget-summary');
    return _readData(
      response,
      (data) => EventBudgetSummaryModel.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<EventLockPrecheckModel> getLockPrecheck(String eventId) async {
    final response = await _dio.get('events/$eventId/lock-precheck');
    return _readData(
      response,
      (data) => EventLockPrecheckModel.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<EventModel> closeEvent(String eventId) async {
    final response = await _dio.put('events/$eventId/close');
    return _readData(
      response,
      (data) => EventModel.fromJson(data as Map<String, dynamic>),
    );
  }

  Future<LedgerHistoryItemModel?> getSurplusTransfer(String eventId) async {
    final response = await _dio.get(
      'ledger',
      queryParameters: {
        'eventId': eventId,
        'transactionType': LedgerTransactionTypeEnum.surplusTransfer.code,
        'size': 1,
      },
    );
    return _readData(response, (data) {
      final page = LedgerHistoryPageModel.fromJson(
        data as Map<String, dynamic>,
      );
      return page.items.firstOrNull;
    });
  }
}

final eventRemoteDataSourceProvider = Provider<EventRemoteDataSource>((ref) {
  return EventRemoteDataSource(ref.watch(dioClientProvider));
});
