import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../models/death_anniversary_models.dart';

import '../../../../core/l10n/app_translator.dart';

class DeathAnniversaryRemoteDataSource {
  DeathAnniversaryRemoteDataSource(this._dio);

  final Dio _dio;

  T _readData<T>(Response<dynamic> response, T Function(Object?) parse) {
    final body = response.data;
    if (body is! Map<String, dynamic> || body['success'] != true) {
      throw FormatException(
        appTr('Máy chủ trả về dữ liệu ngày giỗ âm lịch không hợp lệ'),
      );
    }
    return parse(body['data']);
  }

  Future<List<DeathAnniversaryDto>> getUpcomingAnniversaries({
    String? from,
    int? days,
  }) async {
    final response = await _dio.get(
      'events/death-anniversaries',
      queryParameters: {
        if (from != null && from.trim().isNotEmpty) 'from': from.trim(),
        if (days != null && days > 0) 'days': days,
      },
    );
    return _readData(response, (data) {
      if (data is! List) {
        throw FormatException(appTr('Danh sách ngày giỗ không hợp lệ'));
      }
      return data
          .whereType<Map<String, dynamic>>()
          .map(DeathAnniversaryDto.fromJson)
          .toList();
    });
  }

  Future<List<DeathAnniversaryReminderDto>> getRemindersOfMember(
    String memberId,
  ) async {
    final response = await _dio.get(
      'events/death-anniversaries/${Uri.encodeComponent(memberId)}/reminders',
    );
    return _readData(response, (data) {
      if (data is! List) {
        throw FormatException(appTr('Lịch sử nhắc giỗ không hợp lệ'));
      }
      return data
          .whereType<Map<String, dynamic>>()
          .map(DeathAnniversaryReminderDto.fromJson)
          .toList();
    });
  }

  Future<DeathAnniversaryScanResultDto> triggerScan({String? date}) async {
    final response = await _dio.post(
      'events/death-anniversaries/scan',
      queryParameters: {
        if (date != null && date.trim().isNotEmpty) 'date': date.trim(),
      },
    );
    return _readData(response, (data) {
      if (data is! Map<String, dynamic>) {
        throw FormatException(appTr('Kết quả đối chiếu ngày giỗ không hợp lệ'));
      }
      return DeathAnniversaryScanResultDto.fromJson(data);
    });
  }
}

final deathAnniversaryRemoteDataSourceProvider =
    Provider<DeathAnniversaryRemoteDataSource>((ref) {
      return DeathAnniversaryRemoteDataSource(ref.watch(dioClientProvider));
    });
