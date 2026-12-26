import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_response.dart';
import '../../../../core/network/dio_client.dart';
import '../models/auth_models.dart';

import '../../../../core/l10n/app_translator.dart';

class AuthRemoteDataSource {
  final Dio _dio;

  AuthRemoteDataSource(this._dio);

  Future<AuthTokenResponseDto> refreshSession(String refreshToken) async {
    try {
      final response = await _dio.post(
        'auth/refresh-token',
        data: {'refreshToken': refreshToken},
      );
      return ApiResponse.requireData<AuthTokenResponseDto>(
        response.data,
        AuthTokenResponseDto.fromJson,
      );
    } on DioException catch (error) {
      throw Exception(_extractErrorMessage(error));
    }
  }

  Future<String> issueRecoveryCode(String identifier) async {
    try {
      final response = await _dio.post(
        'auth/password-recovery/issue',
        data: {'identifier': identifier},
      );
      return ApiResponse.requireData<String>(
        response.data,
        (data) => data['code'] as String,
      );
    } on DioException catch (error) {
      throw Exception(_extractErrorMessage(error));
    }
  }

  Future<void> resetPassword(String code, String password) async {
    try {
      final response = await _dio.post(
        'auth/password-recovery/reset',
        data: {'code': code, 'password': password},
      );
      if (response.data case {'success': true}) return;
      throw FormatException(appTr('Máy chủ chưa xác nhận đổi mật khẩu'));
    } on DioException catch (error) {
      throw Exception(_extractErrorMessage(error));
    }
  }

  Future<AuthTokenResponseDto> login(LoginRequestDto request) async {
    try {
      final response = await _dio.post('auth/login', data: request.toJson());

      final apiResponse = ApiResponse.fromJson(
        response.data as Map<String, dynamic>,
        (json) => AuthTokenResponseDto.fromJson(json as Map<String, dynamic>),
      );

      if (apiResponse.data != null) {
        return apiResponse.data!;
      }
      throw Exception(
        apiResponse.message.isNotEmpty
            ? apiResponse.message
            : appTr('Đăng nhập không thành công'),
      );
    } on DioException catch (e) {
      final message = _extractErrorMessage(e);
      throw Exception(message);
    }
  }

  Future<String> sendRegisterEmailOtp({
    required String email,
    required String purpose,
  }) async {
    try {
      final response = await _dio.post(
        'auth/register-otp/send',
        data: {'email': email.trim(), 'purpose': purpose},
      );
      final apiResponse = ApiResponse.fromJson(
        response.data as Map<String, dynamic>,
        (json) => json,
      );
      if (!apiResponse.isSuccess) {
        throw Exception(apiResponse.message);
      }
      return apiResponse.message.isNotEmpty
          ? apiResponse.message
          : appTr('Đã gửi mã OTP 6 số tới email của bạn.');
    } on DioException catch (e) {
      throw Exception(_extractErrorMessage(e));
    }
  }

  Future<void> verifyRegisterEmailOtp({
    required String email,
    required String otpCode,
    required String purpose,
  }) async {
    try {
      final response = await _dio.post(
        'auth/register-otp/verify',
        data: {
          'email': email.trim(),
          'otpCode': otpCode.trim(),
          'purpose': purpose,
        },
      );
      final apiResponse = ApiResponse.fromJson(
        response.data as Map<String, dynamic>,
        (json) => json,
      );
      if (!apiResponse.isSuccess) {
        throw Exception(apiResponse.message);
      }
    } on DioException catch (e) {
      throw Exception(_extractErrorMessage(e));
    }
  }

  Future<void> registerCreator(RegisterCreatorRequestDto request) async {
    try {
      final response = await _dio.post(
        'auth/register-creator',
        data: request.toJson(),
      );

      final apiResponse = ApiResponse.fromJson(
        response.data as Map<String, dynamic>,
        (json) => json,
      );

      if (!apiResponse.isSuccess) {
        throw Exception(apiResponse.message);
      }
    } on DioException catch (e) {
      throw Exception(_extractErrorMessage(e));
    }
  }

  Future<SendRegistrationOtpResponseDto> sendRegistrationOtp(
    SendRegistrationOtpRequestDto request,
  ) async {
    try {
      final response = await _dio.post(
        'auth/register-creator/send-otp',
        data: request.toJson(),
      );
      return ApiResponse.requireData<SendRegistrationOtpResponseDto>(
        response.data,
        SendRegistrationOtpResponseDto.fromJson,
      );
    } on DioException catch (e) {
      throw Exception(_extractErrorMessage(e));
    }
  }

  Future<void> logout() async {
    await _dio.post('auth/logout');
  }

  Future<InviteCodePreviewDto> previewInvite(String inviteCode) async {
    try {
      final response = await _dio.get(
        'invitations/${Uri.encodeComponent(inviteCode.trim())}',
      );

      final apiResponse = ApiResponse.fromJson(
        response.data as Map<String, dynamic>,
        (json) => InviteCodePreviewDto.fromJson(json as Map<String, dynamic>),
      );

      if (apiResponse.data != null) {
        return apiResponse.data!;
      }
      throw Exception(
        apiResponse.message.isNotEmpty
            ? apiResponse.message
            : appTr('Không tìm thấy thông tin mã mời'),
      );
    } on DioException catch (e) {
      throw Exception(_extractErrorMessage(e));
    }
  }

  Future<OnboardingBranchTreeNodeDto> getOnboardingBranchTree(
    String inviteCode,
  ) async {
    try {
      final response = await _dio.get(
        'invitations/${Uri.encodeComponent(inviteCode.trim())}/tree',
      );

      final apiResponse = ApiResponse.fromJson(
        response.data as Map<String, dynamic>,
        (json) =>
            OnboardingBranchTreeNodeDto.fromJson(json as Map<String, dynamic>),
      );

      if (apiResponse.data != null) {
        return apiResponse.data!;
      }
      throw Exception(
        apiResponse.message.isNotEmpty
            ? apiResponse.message
            : appTr('Không tìm thấy thông tin cây gia phả thu gọn'),
      );
    } on DioException catch (e) {
      throw Exception(_extractErrorMessage(e));
    }
  }

  Future<JoinRequestResponseDto> registerMember(
    RegisterMemberRequestDto request,
  ) async {
    try {
      final response = await _dio.post(
        'invitations/${Uri.encodeComponent(request.inviteCode.trim())}/join',
        data: request.toJson(),
      );

      final apiResponse = ApiResponse.fromJson(
        response.data as Map<String, dynamic>,
        (json) => JoinRequestResponseDto.fromJson(json as Map<String, dynamic>),
      );

      if (apiResponse.data != null) {
        return apiResponse.data!;
      }
      throw Exception(
        apiResponse.message.isNotEmpty
            ? apiResponse.message
            : appTr('Gửi đề xuất gia nhập dòng họ không thành công'),
      );
    } on DioException catch (e) {
      throw Exception(_extractErrorMessage(e));
    }
  }

  String _extractErrorMessage(DioException e) {
    if (e.response?.data != null && e.response?.data is Map) {
      final map = e.response!.data as Map;
      if (map['errors'] != null && map['errors'] is Map) {
        final errors = map['errors'] as Map;
        if (errors.isNotEmpty) {
          return errors.values.first.toString();
        }
      }
      if (map['message'] != null && map['message'].toString().isNotEmpty) {
        return map['message'].toString();
      }
      if (map['error'] != null) {
        return map['error'].toString();
      }
    }
    if (e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout ||
        e.response == null) {
      return appTr(
        'Không thể kết nối đến máy chủ Backend (cổng 8080). Vui lòng đảm bảo Backend đang chạy.',
      );
    }
    return e.message ?? appTr('Đã có lỗi xảy ra trong quá trình kết nối');
  }
}

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  final dio = ref.watch(dioClientProvider);
  return AuthRemoteDataSource(dio);
});
