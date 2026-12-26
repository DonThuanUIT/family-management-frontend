import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_response.dart';
import '../../../../core/network/dio_client.dart';
import '../models/invitation_management_models.dart';
import '../models/position_link_models.dart';

import '../../../../core/l10n/app_translator.dart';

final positionLinkRemoteDataSourceProvider =
    Provider<PositionLinkRemoteDataSource>((ref) {
      final dio = ref.watch(dioClientProvider);
      return PositionLinkRemoteDataSourceImpl(dio);
    });

abstract class PositionLinkRemoteDataSource {
  Future<CreateVirtualMemberResponseDto> createVirtualMember({
    required String branchId,
    required CreateVirtualMemberRequestDto request,
  });

  Future<List<PositionLinkItemModel>> getIssuedPositionLinks();

  Future<PositionLinkPreviewDto> getPositionLinkPreview(String inviteCode);

  Future<ClaimPositionResponseDto> claimPosition({
    required String inviteCode,
    required ClaimPositionRequestDto request,
  });

  Future<PositionLinkItemModel> createGeneralInvite(
    CreateGeneralInviteRequestDto request,
  );

  Future<void> deactivateInvite(String inviteCode);

  Future<PositionLinkItemModel> updateInvite(
    String inviteCode,
    UpdateInvitationRequestDto request,
  );

  Future<PositionLinkItemModel> regenerateInvite(
    String inviteCode, {
    UpdateInvitationRequestDto? request,
  });
}

class PositionLinkRemoteDataSourceImpl implements PositionLinkRemoteDataSource {
  final Dio _dio;

  PositionLinkRemoteDataSourceImpl(this._dio);

  @override
  Future<CreateVirtualMemberResponseDto> createVirtualMember({
    required String branchId,
    required CreateVirtualMemberRequestDto request,
  }) async {
    try {
      final response = await _dio.post(
        'branches/$branchId/virtual-members',
        data: request.toJson(),
      );

      final data = response.data;
      if (data != null && data['data'] != null) {
        return CreateVirtualMemberResponseDto.fromJson(
          data['data'] as Map<String, dynamic>,
        );
      }
      throw Exception(appTr('Không nhận được dữ liệu phản hồi từ máy chủ'));
    } on DioException catch (e) {
      final msg =
          e.response?.data?['message'] ??
          e.response?.data?['error'] ??
          e.message ??
          appTr('Lỗi khi khởi tạo hồ sơ ảo và mã liên kết');
      throw Exception(msg);
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  @override
  Future<List<PositionLinkItemModel>> getIssuedPositionLinks() async {
    final response = await _dio.get('invitations/manage');
    final body = response.data;
    if (body is! Map<String, dynamic> ||
        body['success'] != true ||
        body['data'] is! List) {
      throw FormatException(appTr('Dữ liệu danh sách mã mời không hợp lệ'));
    }
    return (body['data'] as List)
        .map((item) => _parseInvite(item as Map<String, dynamic>))
        .toList();
  }

  @override
  Future<PositionLinkPreviewDto> getPositionLinkPreview(
    String inviteCode,
  ) async {
    try {
      final cleanCode = inviteCode.trim();
      final response = await _dio.get(
        'position-links/${Uri.encodeComponent(cleanCode)}',
      );
      final data = response.data;
      if (data != null) {
        final payload = (data is Map && data['data'] != null)
            ? data['data'] as Map<String, dynamic>
            : data as Map<String, dynamic>;
        return PositionLinkPreviewDto.fromJson(payload);
      }
      throw Exception(appTr('Không nhận được thông tin vị trí phả hệ'));
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      String defaultMsg = appTr('Lỗi khi tra cứu mã liên kết');
      if (status == 404) {
        defaultMsg = appTr(
          'Mã liên kết không tồn tại hoặc không phải mã vị trí hợp lệ',
        );
      } else if (status == 400) {
        defaultMsg = appTr('Mã liên kết đã hết hạn hoặc đã được sử dụng');
      }
      final msg =
          e.response?.data?['message'] ??
          e.response?.data?['error'] ??
          defaultMsg;
      throw Exception(msg);
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  @override
  Future<ClaimPositionResponseDto> claimPosition({
    required String inviteCode,
    required ClaimPositionRequestDto request,
  }) async {
    try {
      final cleanCode = inviteCode.trim();
      final response = await _dio.post(
        'position-links/$cleanCode/claim',
        data: request.toJson(),
      );
      final data = response.data;
      if (data != null) {
        final payload = (data is Map && data['data'] != null)
            ? data['data'] as Map<String, dynamic>
            : data as Map<String, dynamic>;
        return ClaimPositionResponseDto.fromJson(payload);
      }
      throw Exception(
        appTr('Không nhận được dữ liệu phản hồi sau khi nhận vị trí'),
      );
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      String defaultMsg = appTr('Lỗi khi xác nhận gia nhập vị trí');
      if (status == 400) {
        defaultMsg = appTr(
          'Mã liên kết không hợp lệ, đã hết hạn hoặc sai mật khẩu',
        );
      } else if (status == 403) {
        defaultMsg = appTr('Tài khoản đang bị tạm khóa hoặc vô hiệu hóa');
      } else if (status == 404) {
        defaultMsg = appTr('Không tìm thấy vị trí phả hệ tương ứng với mã này');
      } else if (status == 409) {
        defaultMsg = appTr(
          'Tài khoản đã liên kết hồ sơ khác hoặc vị trí đã có người nhận',
        );
      }
      final msg =
          e.response?.data?['message'] ??
          e.response?.data?['error'] ??
          defaultMsg;
      throw Exception(msg);
    } catch (e) {
      throw Exception(e.toString());
    }
  }

  @override
  Future<PositionLinkItemModel> createGeneralInvite(
    CreateGeneralInviteRequestDto request,
  ) async {
    final response = await _dio.post(
      'invitations/general',
      data: request.toJson(),
    );
    return ApiResponse.requireData(response.data, _parseInvite);
  }

  @override
  Future<void> deactivateInvite(String inviteCode) async {
    await _dio.patch('invitations/$inviteCode/deactivate');
  }

  @override
  Future<PositionLinkItemModel> updateInvite(
    String inviteCode,
    UpdateInvitationRequestDto request,
  ) async {
    final response = await _dio.patch(
      'invitations/$inviteCode',
      data: request.toJson(),
    );
    return ApiResponse.requireData(response.data, _parseInvite);
  }

  @override
  Future<PositionLinkItemModel> regenerateInvite(
    String inviteCode, {
    UpdateInvitationRequestDto? request,
  }) async {
    final response = await _dio.post(
      'invitations/$inviteCode/regenerate',
      data: request?.toJson(),
    );
    return ApiResponse.requireData(response.data, _parseInvite);
  }

  PositionLinkItemModel _parseInvite(Map<String, dynamic> json) {
    final inviteType = json['inviteType'] as String? ?? 'GeneralClanInvite';
    final branchId = json['targetBranchId'] as String? ?? '';
    return PositionLinkItemModel(
      code: json['inviteCode'] as String? ?? '',
      branchId: branchId,
      branchName:
          json['targetBranchName'] as String? ??
          (branchId.isEmpty ? appTr('Toàn dòng họ') : branchId),
      generation: (json['generation'] as num?)?.toInt() ?? 0,
      fullName: inviteType == 'PositionLinkCode'
          ? (json['targetMemberName'] as String? ?? appTr('Mã liên kết vị trí'))
          : appTr('Mã mời chung gia phả'),
      issuedBy: json['createdByAccountId'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
      isActivated: ((json['usedCount'] as num?)?.toInt() ?? 0) > 0,
      shareableUrl: json['shareableUrl'] as String? ?? '',
      targetMemberId: json['targetMemberId'] as String?,
      maxUses: (json['maxUses'] as num?)?.toInt() ?? 1,
      usedCount: (json['usedCount'] as num?)?.toInt() ?? 0,
      expiresAt: DateTime.tryParse(json['expiresAt']?.toString() ?? '')
          ?.toLocal(),
      isActive: json['isActive'] as bool? ?? true,
      inviteType: inviteType,
    );
  }
}
