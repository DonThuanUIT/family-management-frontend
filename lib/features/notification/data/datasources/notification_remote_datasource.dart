import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_response.dart';
import '../../../../core/network/dio_client.dart';
import '../models/notification_models.dart';

abstract class NotificationRemoteDataSource {
  Future<List<NotificationModel>> getNotifications({
    NotificationCategoryEnum? category,
    bool? isRead,
    int page = 0,
    int size = 20,
  });

  Future<UnreadCountModel> getUnreadSummary();

  Future<NotificationModel> markAsRead(String notificationId);

  Future<int> markAllAsRead({NotificationCategoryEnum? category});
}

final notificationRemoteDataSourceProvider =
    Provider<NotificationRemoteDataSource>((ref) {
      final dio = ref.watch(dioClientProvider);
      return NotificationRemoteDataSourceImpl(dio);
    });

class NotificationRemoteDataSourceImpl implements NotificationRemoteDataSource {
  final Dio _dio;

  NotificationRemoteDataSourceImpl(this._dio);

  @override
  Future<List<NotificationModel>> getNotifications({
    NotificationCategoryEnum? category,
    bool? isRead,
    int page = 0,
    int size = 20,
  }) async {
    final response = await _dio.get(
      'notifications',
      queryParameters: {
        'page': page,
        'size': size,
        if (category != null) 'category': category.code,
        if (isRead != null) 'isRead': isRead,
      },
    );
    return ApiResponse.requireData(
      response.data,
      (json) => (json['content'] as List)
          .map(
            (item) => NotificationModel.fromJson(item as Map<String, dynamic>),
          )
          .toList(),
    );
  }

  @override
  Future<UnreadCountModel> getUnreadSummary() async {
    final response = await _dio.get('notifications/unread-count');
    return ApiResponse.requireData(response.data, UnreadCountModel.fromJson);
  }

  @override
  Future<NotificationModel> markAsRead(String notificationId) async {
    final response = await _dio.patch('notifications/$notificationId/read');
    return ApiResponse.requireData(response.data, NotificationModel.fromJson);
  }

  @override
  Future<int> markAllAsRead({NotificationCategoryEnum? category}) async {
    final response = await _dio.patch(
      'notifications/read-all',
      queryParameters: {if (category != null) 'category': category.code},
    );
    return ApiResponse.requireData(
      response.data,
      (json) => (json['markedCount'] as num).toInt(),
    );
  }
}
