import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_response.dart';
import '../../../../core/network/dio_client.dart';
import '../models/role_models.dart';

import '../../../../core/l10n/app_translator.dart';

class RoleRemoteDataSource {
  final Dio _dio;

  RoleRemoteDataSource(this._dio);

  Future<RoleManagementOverviewModel> getOverview() async {
    final response = await _dio.get('roles/overview');
    return ApiResponse.requireData(
      response.data,
      RoleManagementOverviewModel.fromJson,
    );
  }

  Future<List<AuditLogModel>> getAuditLogs({
    String? memberId,
    String? scopeType,
    String? scopeId,
  }) async {
    final response = await _dio.get(
      'roles/audit-logs',
      queryParameters: {
        if (memberId?.isNotEmpty == true) 'memberId': memberId,
        if (scopeType?.isNotEmpty == true) 'scopeType': scopeType,
        if (scopeId?.isNotEmpty == true) 'scopeId': scopeId,
      },
    );
    final body = response.data;
    if (body is! Map<String, dynamic> ||
        body['success'] != true ||
        body['data'] is! List) {
      throw FormatException(appTr('Dữ liệu nhật ký phân quyền không hợp lệ'));
    }
    return (body['data'] as List)
        .map((item) => AuditLogModel.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<RoleAssignmentResponseDto> assignRole(
    RoleAssignmentRequestDto request,
  ) {
    return _save('roles/assign', request.toJson());
  }

  Future<RoleAssignmentResponseDto> revokeRole(
    RoleRevocationRequestDto request,
  ) {
    return _save('roles/revoke', request.toJson());
  }

  Future<RoleAssignmentResponseDto> _save(
    String path,
    Map<String, dynamic> payload,
  ) async {
    try {
      final response = await _dio.post(path, data: payload);
      return ApiResponse.requireData<RoleAssignmentResponseDto>(
        response.data,
        RoleAssignmentResponseDto.fromJson,
      );
    } on DioException catch (error) {
      final body = error.response?.data;
      if (body is Map && body['message'] is String) {
        throw Exception(body['message']);
      }
      rethrow;
    }
  }
}

final roleRemoteDataSourceProvider = Provider<RoleRemoteDataSource>((ref) {
  final dio = ref.watch(dioClientProvider);
  return RoleRemoteDataSource(dio);
});
