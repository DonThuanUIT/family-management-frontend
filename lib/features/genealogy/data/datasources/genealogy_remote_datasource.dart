import '../models/member_demographics_models.dart';

import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/network/dio_client.dart';
import '../models/branch_models.dart';
import '../models/member_import_models.dart';
import '../models/privacy_setting_models.dart';

import '../../../../core/l10n/app_translator.dart';

abstract class GenealogyRemoteDataSource {
  Future<void> updateContact(String memberId, MemberContactRequest request);
  Future<void> createMember(
    String branchId,
    CreateMemberProfileRequest request,
  );

  Future<void> updateDemographics(
    String memberId,
    MemberDemographicsRequest request,
  );
  Future<BranchDetailDto> getRootBranch();
  Future<BranchDetailDto> updateRootBranch(UpdateRootBranchRequestDto request);
  Future<BranchTreeNodeDto> getBranchTree();
  Future<List<BranchMemberItem>> getBranchMembers(String branchId);
  Future<List<BranchMemberItem>> getClanMembers();
  Future<BranchDetailDto> updateBranch(
    String branchId,
    UpdateBranchRequestDto request,
  );
  Future<BranchDetailDto> createChildBranch(
    CreateChildBranchRequestDto request,
  );
  Future<void> deleteBranch(String branchId);
  Future<void> assignMemberToBranch(String memberId, String branchId);
  Future<List<MemberSearchDto>> searchMembers({
    String? keyword,
    String? memberId,
    String? fullName,
    int? generation,
    String? branchId,
    String? status,
  });
  Future<MemberPrivacySettingDto> getMyPrivacySettings();
  Future<MemberPrivacySettingDto> updateMyPrivacySettings(
    UpdateMemberPrivacySettingRequestDto request,
  );
  Future<void> updateLifeStatus({
    required String memberId,
    required UpdateLifeStatusRequestDto request,
  });
  Future<Uint8List> downloadImportTemplate();
  Future<ImportMembersPreviewResponseDto> previewMemberImport({
    required Uint8List bytes,
    required String fileName,
  });
  Future<ImportMembersConfirmResponseDto> confirmMemberImport(
    ConfirmMemberImportRequestDto request,
  );
}

class GenealogyRemoteDataSourceImpl implements GenealogyRemoteDataSource {
  final Dio _dio;

  GenealogyRemoteDataSourceImpl(this._dio);

  @override
  Future<BranchDetailDto> createChildBranch(
    CreateChildBranchRequestDto request,
  ) async {
    final response = await _dio.post('branches', data: request.toJson());
    return BranchDetailDto.fromJson(
      response.data['data'] as Map<String, dynamic>,
    );
  }

  @override
  Future<void> deleteBranch(String branchId) async {
    await _dio.delete('branches/${Uri.encodeComponent(branchId)}');
  }

  @override
  Future<void> updateContact(
    String memberId,
    MemberContactRequest request,
  ) async {
    try {
      await _dio.put(
        'members/${Uri.encodeComponent(memberId)}/contact',
        data: request.toJson(),
      );
    } on DioException catch (error) {
      throw _memberWriteError(error);
    }
  }

  @override
  Future<void> createMember(
    String branchId,
    CreateMemberProfileRequest request,
  ) async {
    try {
      await _dio.post(
        'branches/${Uri.encodeComponent(branchId)}/members',
        data: request.toJson(),
      );
    } on DioException catch (error) {
      throw _memberWriteError(error);
    }
  }

  DemographicsException _memberWriteError(
    DioException error, {
    String fallback = 'Không thể lưu hồ sơ. Vui lòng thử lại.',
  }) {
    final status = error.response?.statusCode;
    final body = status != null && status < 500 ? error.response?.data : null;
    final message = body is Map ? body['message'] : null;
    return DemographicsException(
      message is String && message.trim().isNotEmpty
          ? message
          : appTr(fallback),
      const {},
    );
  }

  @override
  Future<void> updateDemographics(
    String memberId,
    MemberDemographicsRequest request,
  ) async {
    try {
      await _dio.put(
        'members/${Uri.encodeComponent(memberId)}/demographics',
        data: request.toJson(),
      );
    } on DioException catch (error) {
      final body = error.response?.data;
      final message = body is Map ? body['message'] : null;
      final errors = body is Map ? body['errors'] : null;
      throw DemographicsException(
        message is String
            ? message
            : appTr('Không thể lưu thành viên. Vui lòng thử lại.'),
        errors is Map
            ? errors.map(
                (key, value) => MapEntry(key.toString(), value.toString()),
              )
            : const {},
      );
    }
  }

  @override
  Future<BranchDetailDto> getRootBranch() async {
    try {
      final response = await _dio.get('branches/root');
      final data = response.data;
      if (data != null && data['data'] != null) {
        return BranchDetailDto.fromJson(data['data'] as Map<String, dynamic>);
      }
      throw Exception(appTr('Không nhận được dữ liệu nhánh gốc từ máy chủ'));
    } on DioException catch (e) {
      final msg =
          e.response?.data?['message'] ??
          e.message ??
          appTr('Lỗi khi tải thông tin nhánh gốc');
      throw Exception(msg);
    }
  }

  @override
  Future<BranchDetailDto> updateRootBranch(
    UpdateRootBranchRequestDto request,
  ) async {
    try {
      final response = await _dio.put('branches/root', data: request.toJson());
      final data = response.data;
      if (data != null && data['data'] != null) {
        return BranchDetailDto.fromJson(data['data'] as Map<String, dynamic>);
      }
      throw Exception(
        appTr('Không nhận được phản hồi sau khi cập nhật nhánh gốc'),
      );
    } on DioException catch (e) {
      final msg =
          e.response?.data?['message'] ??
          e.message ??
          appTr('Lỗi khi cập nhật nhánh gốc');
      throw Exception(msg);
    }
  }

  @override
  Future<BranchTreeNodeDto> getBranchTree() async {
    try {
      final response = await _dio.get('branches/tree');
      final data = response.data;
      if (data != null && data['data'] != null) {
        return BranchTreeNodeDto.fromJson(data['data'] as Map<String, dynamic>);
      }
      throw Exception(appTr('Không nhận được dữ liệu cây phả hệ'));
    } on DioException catch (e) {
      final msg =
          e.response?.data?['message'] ??
          e.message ??
          appTr('Lỗi khi tải cây phả hệ');
      throw Exception(msg);
    }
  }

  @override
  Future<List<BranchMemberItem>> getBranchMembers(String branchId) async {
    try {
      final response = await _dio.get('branches/$branchId/members');
      final data = response.data;
      if (data != null && data['data'] != null && data['data'] is List) {
        return (data['data'] as List)
            .map(
              (item) => BranchMemberItem.fromJson(item as Map<String, dynamic>),
            )
            .toList();
      }
      return [];
    } on DioException catch (e) {
      final msg =
          e.response?.data?['message'] ??
          e.message ??
          appTr('Lỗi khi tải thành viên chi nhánh');
      throw Exception(msg);
    }
  }

  @override
  Future<List<BranchMemberItem>> getClanMembers() async {
    try {
      final response = await _dio.get('members');
      final data = response.data;
      if (data != null && data['data'] != null && data['data'] is List) {
        return (data['data'] as List)
            .map(
              (item) => BranchMemberItem.fromJson(item as Map<String, dynamic>),
            )
            .toList();
      }
      throw FormatException(appTr('Dữ liệu danh sách thành viên không hợp lệ'));
    } on DioException catch (e) {
      final body = e.response?.data;
      final msg =
          (body is Map ? body['message'] : null) ??
          e.message ??
          appTr('Lỗi khi tải danh sách thành viên');
      throw Exception(msg);
    }
  }

  @override
  Future<BranchDetailDto> updateBranch(
    String branchId,
    UpdateBranchRequestDto request,
  ) async {
    try {
      final response = await _dio.put(
        'branches/$branchId',
        data: request.toJson(),
      );
      final data = response.data;
      if (data != null && data['data'] != null) {
        return BranchDetailDto.fromJson(data['data'] as Map<String, dynamic>);
      }
      throw Exception(
        appTr('Không nhận được phản hồi sau khi cập nhật chi nhánh'),
      );
    } on DioException catch (e) {
      final msg =
          e.response?.data?['message'] ??
          e.message ??
          appTr('Lỗi khi điều chuyển chi nhánh');
      throw Exception(msg);
    }
  }

  @override
  Future<void> assignMemberToBranch(String memberId, String branchId) async {
    try {
      await _dio.put(
        'members/$memberId/assign-branch',
        data: AssignMemberRequestDto(branchId: branchId).toJson(),
      );
    } on DioException catch (e) {
      final msg =
          e.response?.data?['message'] ??
          e.message ??
          appTr('Lỗi khi điều chuyển thành viên');
      throw Exception(msg);
    }
  }

  @override
  Future<List<MemberSearchDto>> searchMembers({
    String? keyword,
    String? memberId,
    String? fullName,
    int? generation,
    String? branchId,
    String? status,
  }) async {
    try {
      final queryParams = <String, dynamic>{};
      if (keyword != null && keyword.trim().isNotEmpty) {
        queryParams['keyword'] = keyword.trim();
      }
      if (memberId != null && memberId.trim().isNotEmpty) {
        queryParams['memberId'] = memberId.trim();
      }
      if (fullName != null && fullName.trim().isNotEmpty) {
        queryParams['fullName'] = fullName.trim();
      }
      if (generation != null) {
        queryParams['generation'] = generation;
      }
      if (branchId != null && branchId.trim().isNotEmpty) {
        queryParams['branchId'] = branchId.trim();
      }
      if (status != null && status.trim().isNotEmpty) {
        queryParams['status'] = status.trim();
      }

      final response = await _dio.get(
        'members/search',
        queryParameters: queryParams,
      );
      final data = response.data;
      if (data != null && data['data'] != null && data['data'] is List) {
        return (data['data'] as List)
            .map(
              (item) => MemberSearchDto.fromJson(item as Map<String, dynamic>),
            )
            .toList();
      }
      return [];
    } on DioException catch (e) {
      final msg =
          e.response?.data?['message'] ??
          e.message ??
          appTr('Lỗi khi tìm kiếm thành viên');
      throw Exception(msg);
    }
  }

  @override
  Future<MemberPrivacySettingDto> getMyPrivacySettings() async {
    try {
      final response = await _dio.get('members/me/privacy-settings');
      final data = response.data;
      if (data != null && data['data'] != null) {
        return MemberPrivacySettingDto.fromJson(
          data['data'] as Map<String, dynamic>,
        );
      }
      throw Exception(appTr('Không nhận được dữ liệu cài đặt quyền riêng tư'));
    } on DioException catch (e) {
      final msg =
          e.response?.data?['message'] ??
          e.message ??
          appTr('Lỗi khi tải cài đặt quyền riêng tư');
      throw Exception(msg);
    }
  }

  @override
  Future<MemberPrivacySettingDto> updateMyPrivacySettings(
    UpdateMemberPrivacySettingRequestDto request,
  ) async {
    try {
      final response = await _dio.put(
        'members/me/privacy-settings',
        data: request.toJson(),
      );
      final data = response.data;
      if (data != null && data['data'] != null) {
        return MemberPrivacySettingDto.fromJson(
          data['data'] as Map<String, dynamic>,
        );
      }
      throw Exception(
        appTr('Không nhận được phản hồi sau khi cập nhật quyền riêng tư'),
      );
    } on DioException catch (e) {
      final msg =
          e.response?.data?['message'] ??
          e.message ??
          appTr('Lỗi khi cập nhật cài đặt quyền riêng tư');
      throw Exception(msg);
    }
  }

  @override
  Future<void> updateLifeStatus({
    required String memberId,
    required UpdateLifeStatusRequestDto request,
  }) async {
    try {
      final response = await _dio.put(
        'members/$memberId/life-status',
        data: request.toJson(),
      );
      final data = response.data;
      if (data is! Map || data['success'] != true || data['data'] is! Map) {
        throw DemographicsException(
          appTr(
            'Chưa nhận được xác nhận lưu tình trạng thành viên. Hãy tải lại hồ sơ để kiểm tra.',
          ),
        );
      }
    } on DioException catch (e) {
      throw _memberWriteError(
        e,
        fallback: appTr(
          'Không lưu được tình trạng thành viên. Vui lòng thử lại.',
        ),
      );
    }
  }

  @override
  Future<Uint8List> downloadImportTemplate() async {
    try {
      final response = await _dio.get<List<int>>(
        'members/import-template',
        options: Options(responseType: ResponseType.bytes),
      );
      final bytes = response.data;
      if (bytes == null ||
          bytes.length < 4 ||
          bytes[0] != 0x50 ||
          bytes[1] != 0x4b ||
          bytes[2] != 3 ||
          bytes[3] != 4) {
        throw Exception(
          appTr('Không nhận được file Excel mẫu hợp lệ từ máy chủ'),
        );
      }
      return Uint8List.fromList(bytes);
    } on DioException catch (e) {
      final msg = e.response?.data is Map
          ? (e.response?.data['message']?.toString() ??
                appTr('Lỗi khi tải file mẫu'))
          : (e.message ?? appTr('Lỗi khi tải file mẫu'));
      throw Exception(msg);
    }
  }

  @override
  Future<ImportMembersPreviewResponseDto> previewMemberImport({
    required Uint8List bytes,
    required String fileName,
  }) async {
    try {
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(bytes, filename: fileName),
      });
      final response = await _dio.post(
        'members/import-preview',
        data: formData,
      );
      final data = response.data;
      if (data is Map &&
          data['success'] == true &&
          data['data'] is Map<String, dynamic>) {
        return ImportMembersPreviewResponseDto.fromJson(
          data['data'] as Map<String, dynamic>,
        );
      }
      throw Exception(appTr('Không nhận được kết quả xem trước từ máy chủ'));
    } on DioException catch (e) {
      throw _memberImportFailure(e, appTr('Không đọc được tệp thành viên.'));
    }
  }

  @override
  Future<ImportMembersConfirmResponseDto> confirmMemberImport(
    ConfirmMemberImportRequestDto request,
  ) async {
    try {
      final response = await _dio.post(
        'members/import-confirm',
        data: request.toJson(),
      );
      final data = response.data;
      if (data is Map &&
          data['success'] == true &&
          data['data'] is Map<String, dynamic>) {
        return ImportMembersConfirmResponseDto.fromJson(
          data['data'] as Map<String, dynamic>,
        );
      }
      throw Exception(
        appTr('Không nhận được phản hồi xác nhận nhập thành viên'),
      );
    } on DioException catch (e) {
      throw _memberImportFailure(e, appTr('Không thể nhập thành viên.'));
    }
  }

  Failure _memberImportFailure(DioException error, String fallback) {
    final response = error.response;
    if (response == null) return const NetworkFailure();
    final status = response.statusCode;
    if (status == 401) {
      return UnauthorizedFailure(
        message: appTr('Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.'),
      );
    }
    if (status == 403) {
      return ForbiddenFailure(
        message: appTr('Bạn không có quyền nhập thành viên.'),
      );
    }
    if (status == 400 || status == 409 || status == 422) {
      final body = response.data;
      final message = body is Map ? body['message'] : null;
      return BusinessInvariantFailure(
        message: message is String && message.trim().isNotEmpty
            ? message
            : fallback,
        statusCode: status,
      );
    }
    return ServerFailure(message: fallback, statusCode: status);
  }
}

final genealogyRemoteDataSourceProvider = Provider<GenealogyRemoteDataSource>((
  ref,
) {
  final dio = ref.watch(dioClientProvider);
  return GenealogyRemoteDataSourceImpl(dio);
});
