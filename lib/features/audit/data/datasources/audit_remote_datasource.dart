import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_response.dart';
import '../../../../core/network/dio_client.dart';
import '../models/audit_log_models.dart';

class AuditRemoteDataSource {
  final Dio _dio;

  AuditRemoteDataSource(this._dio);

  Future<AuditLogPageResponse> fetchAuditLogs(AuditLogFilter filter) async {
    final entityType =
        filter.entityType ??
        switch (filter.category) {
          AuditCategory.assign => 'ROLE',
          AuditCategory.join => 'JOIN_REQUEST',
          AuditCategory.genealogy => 'GENEALOGY_BRANCH',
          AuditCategory.event => 'EVENT',
          _ => null,
        };
    final days = switch (filter.datePreset) {
      'today' || '1_day' => 1,
      '7_days' => 7,
      '30_days' => 30,
      _ => null,
    };
    final response = await _dio.get(
      'audit-logs',
      queryParameters: {
        'page': filter.page,
        'size': filter.size,
        if (filter.actionType?.isNotEmpty == true)
          'actionType': filter.actionType,
        if (entityType?.isNotEmpty == true) 'entityType': entityType,
        if (filter.actorAccountId?.isNotEmpty == true)
          'actorId': filter.actorAccountId,
        if (filter.keyword.trim().isNotEmpty) 'entityId': filter.keyword.trim(),
        if (days != null)
          'from': DateTime.now()
              .toUtc()
              .subtract(Duration(days: days))
              .toIso8601String(),
      },
    );
    return ApiResponse.requireData(
      response.data,
      AuditLogPageResponse.fromJson,
    );
  }

  Future<AuditLogDetailModel> fetchAuditLogDetail(String auditId) async {
    final response = await _dio.get('audit-logs/$auditId');
    return ApiResponse.requireData(response.data, AuditLogDetailModel.fromJson);
  }
}

final auditRemoteDataSourceProvider = Provider<AuditRemoteDataSource>((ref) {
  final dio = ref.watch(dioClientProvider);
  return AuditRemoteDataSource(dio);
});
