import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_response.dart';
import '../../../../core/network/dio_client.dart';
import '../../../auth/data/models/auth_models.dart';
import '../models/join_request_management_models.dart';

final joinRequestRemoteDataSourceProvider =
    Provider<JoinRequestRemoteDataSource>((ref) {
      final dio = ref.watch(dioClientProvider);
      return JoinRequestRemoteDataSourceImpl(dio);
    });

abstract class JoinRequestRemoteDataSource {
  Future<JoinRequestPageDto> getJoinRequests({
    JoinRequestApprovalStatus? status,
    String? branchId,
    int page = 0,
    int size = 20,
  });

  Future<JoinRequestResponseDto> approveJoinRequest(
    String requestId, {
    ApproveJoinRequestDto? request,
  });

  Future<JoinRequestResponseDto> rejectJoinRequest(
    String requestId,
    RejectJoinRequestDto request,
  );
}

class JoinRequestRemoteDataSourceImpl implements JoinRequestRemoteDataSource {
  final Dio _dio;

  JoinRequestRemoteDataSourceImpl(this._dio);

  @override
  Future<JoinRequestPageDto> getJoinRequests({
    JoinRequestApprovalStatus? status,
    String? branchId,
    int page = 0,
    int size = 20,
  }) async {
    final response = await _dio.get(
      'join-requests',
      queryParameters: {
        'page': page,
        'size': size,
        if (status != null) 'status': status.value,
        if (branchId != null && branchId.trim().isNotEmpty)
          'branchId': branchId.trim(),
      },
    );
    return ApiResponse.requireData(response.data, JoinRequestPageDto.fromJson);
  }

  @override
  Future<JoinRequestResponseDto> approveJoinRequest(
    String requestId, {
    ApproveJoinRequestDto? request,
  }) async {
    return _review('join-requests/$requestId/approve', request?.toJson());
  }

  @override
  Future<JoinRequestResponseDto> rejectJoinRequest(
    String requestId,
    RejectJoinRequestDto request,
  ) async {
    return _review('join-requests/$requestId/reject', request.toJson());
  }

  Future<JoinRequestResponseDto> _review(
    String path,
    Map<String, dynamic>? payload,
  ) async {
    try {
      final response = await _dio.post(path, data: payload);
      return ApiResponse.requireData<JoinRequestResponseDto>(
        response.data,
        JoinRequestResponseDto.fromJson,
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
