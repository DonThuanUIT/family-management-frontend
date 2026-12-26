import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../error/failures.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

import '../../core/l10n/app_translator.dart';

/// Chuyển đổi các ngoại lệ hệ thống (Failure, DioException, Exception, Socket...)
/// thành thông điệp cụ thể, rõ ràng, thân thiện với người dùng.
String formatErrorMessage(dynamic error) {
  if (error == null) return appTr('Đã có lỗi không xác định xảy ra.');
  if (error is String) {
    final trimmed = error.trim();
    return trimmed.isEmpty
        ? appTr('Đã có lỗi không xác định xảy ra.')
        : trimmed;
  }
  if (error is Failure) return error.message;

  if (error is DioException) {
    final response = error.response;
    final dynamic rawBody = response?.data;
    dynamic body = rawBody;
    if (rawBody is List<int>) {
      try {
        body = jsonDecode(utf8.decode(rawBody));
      } catch (_) {
        body = null;
      }
    }

    final extracted = _extractBackendMessage(body);
    if (extracted != null) return extracted;

    final statusCode = response?.statusCode;
    if (statusCode != null) {
      return switch (statusCode) {
        400 => appTr(
          'Yêu cầu không hợp lệ (400). Vui lòng kiểm tra lại thông tin đã nhập.',
        ),
        401 => appTr(
          'Phiên đăng nhập đã hết hạn (401). Vui lòng đăng nhập lại.',
        ),
        403 => appTr(
          'Bạn không có quyền thực hiện thao tác này (403). Vui lòng liên hệ Trưởng tộc hoặc Quản trị viên.',
        ),
        404 => appTr('Không tìm thấy dữ liệu yêu cầu trên máy chủ (404).'),
        409 => appTr(
          'Dữ liệu bị xung đột hoặc đã tồn tại (409). Vui lòng tải lại trang và thử lại.',
        ),
        422 => appTr(
          'Dữ liệu nhập vào chưa đáp ứng quy tắc nghiệp vụ (422). Vui lòng kiểm tra lại.',
        ),
        500 => appTr(
          'Máy chủ gặp lỗi nội bộ khi xử lý yêu cầu (500). Vui lòng thử lại sau giây lát.',
        ),
        502 || 503 || 504 => appTr(
          'Hệ thống máy chủ đang tạm bận hoặc bảo trì ($statusCode). Vui lòng thử lại sau.',
        ),
        _ => appTr(
          'Máy chủ không thể xử lý yêu cầu (Mã $statusCode). Vui lòng thử lại.',
        ),
      };
    }

    return switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout => appTr(
        'Kết nối tới máy chủ quá thời gian chờ. Vui lòng kiểm tra mạng và thử lại.',
      ),
      DioExceptionType.connectionError => appTr(
        'Không thể kết nối tới máy chủ. Vui lòng kiểm tra kết nối mạng hoặc trạng thái dịch vụ.',
      ),
      DioExceptionType.badCertificate => appTr(
        'Chứng chỉ bảo mật kết nối máy chủ không hợp lệ.',
      ),
      DioExceptionType.cancel => appTr('Yêu cầu đã bị hủy.'),
      _ => appTr(
        'Không thể liên lạc với máy chủ. Vui lòng kiểm tra kết nối mạng và thử lại.',
      ),
    };
  }

  final str = error.toString().trim();
  if (str.contains('SocketException') ||
      str.contains('Connection refused') ||
      str.contains('Failed host lookup') ||
      str.contains('Network is unreachable')) {
    return appTr(
      'Không thể kết nối đến máy chủ. Vui lòng kiểm tra lại kết nối mạng.',
    );
  }
  if (str.startsWith('Exception: ')) {
    return str.substring('Exception: '.length).trim();
  }
  if (str.startsWith('FormatException: ')) {
    return appTr(
      'Định dạng dữ liệu không hợp lệ: ${str.substring('FormatException: '.length).trim()}',
    );
  }
  return str;
}

String? _extractBackendMessage(dynamic body) {
  if (body is String &&
      body.trim().isNotEmpty &&
      !body.trim().startsWith('<')) {
    return body.trim();
  }
  if (body is! Map) return null;

  final baseMessage = _firstNonEmptyString([
    body['message'],
    body['detail'],
    body['error'],
  ]);

  final fieldErrors = <String>[];
  final rawErrors = body['errors'];
  if (rawErrors is Map) {
    for (final entry in rawErrors.entries) {
      final val = entry.value?.toString().trim();
      if (val != null && val.isNotEmpty) {
        fieldErrors.add('• $val');
      }
    }
  } else if (rawErrors is List) {
    for (final item in rawErrors) {
      final val = item?.toString().trim();
      if (val != null && val.isNotEmpty) {
        fieldErrors.add('• $val');
      }
    }
  }

  if (baseMessage != null && fieldErrors.isNotEmpty) {
    return '$baseMessage\n${fieldErrors.join('\n')}';
  }
  if (fieldErrors.isNotEmpty) {
    return fieldErrors.join('\n');
  }
  return baseMessage;
}

String? _firstNonEmptyString(List<dynamic> candidates) {
  for (final candidate in candidates) {
    if (candidate is String && candidate.trim().isNotEmpty) {
      return candidate.trim();
    }
  }
  return null;
}

enum AppMessageSeverity { error, warning, success }

/// Hộp thoại thông báo đồng bộ (Warm Editorial Heritage) dùng chung toàn app.
Future<void> showAppMessageBox({
  required BuildContext context,
  required AppMessageSeverity severity,
  required String title,
  required String message,
  String positiveText = 'Đã hiểu',
  VoidCallback? onConfirm,
}) {
  final (Color accent, Color softBg, IconData icon) = switch (severity) {
    AppMessageSeverity.error => (
      AppColors.danger,
      AppColors.dangerSoft,
      Icons.error_outline_rounded,
    ),
    AppMessageSeverity.warning => (
      AppColors.amber,
      AppColors.amberSoft,
      Icons.warning_amber_rounded,
    ),
    AppMessageSeverity.success => (
      AppColors.emerald,
      AppColors.emeraldSoft,
      Icons.check_circle_outline_rounded,
    ),
  };

  return showDialog<void>(
    context: context,
    barrierDismissible: severity == AppMessageSeverity.success,
    builder: (ctx) => Dialog(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(height: 4, color: accent),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: softBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Icon(icon, color: accent, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          appTr(title),
                          style: const TextStyle(
                            fontFamily: AppTypography.serif,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                            height: 1.25,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          onConfirm?.call();
                        },
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: AppColors.inkMuted,
                        ),
                        visualDensity: VisualDensity.compact,
                        tooltip: appTr('Đóng'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: softBg.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: accent.withValues(alpha: 0.18)),
                    ),
                    child: SelectableText(
                      message,
                      style: const TextStyle(
                        fontFamily: AppTypography.sans,
                        fontSize: 13.5,
                        color: AppColors.ink,
                        height: 1.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      FilledButton(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          onConfirm?.call();
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(110, 42),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          appTr(positiveText),
                          style: const TextStyle(
                            fontFamily: AppTypography.sans,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Hộp thoại MessageBox hiển thị thông báo lỗi tiêu chuẩn
Future<void> showErrorMessageBox({
  required BuildContext context,
  String title = 'Thông Báo Lỗi',
  required dynamic error,
  String positiveText = 'Đã hiểu',
  VoidCallback? onConfirm,
}) {
  return showAppMessageBox(
    context: context,
    severity: AppMessageSeverity.error,
    title: appTr(title),
    message: formatErrorMessage(error),
    positiveText: appTr(positiveText),
    onConfirm: onConfirm,
  );
}

/// Hộp thoại MessageBox cảnh báo nghiệp vụ
Future<void> showWarningMessageBox({
  required BuildContext context,
  String title = 'Cảnh Báo',
  required String message,
  String positiveText = 'Đã hiểu',
  VoidCallback? onConfirm,
}) {
  return showAppMessageBox(
    context: context,
    severity: AppMessageSeverity.warning,
    title: appTr(title),
    message: message,
    positiveText: appTr(positiveText),
    onConfirm: onConfirm,
  );
}

/// Hộp thoại MessageBox xác nhận thành công
Future<void> showSuccessMessageBox({
  required BuildContext context,
  String title = 'Thành Công',
  required String message,
  String positiveText = 'Đóng',
  VoidCallback? onConfirm,
}) {
  return showAppMessageBox(
    context: context,
    severity: AppMessageSeverity.success,
    title: appTr(title),
    message: message,
    positiveText: appTr(positiveText),
    onConfirm: onConfirm,
  );
}

/// Banner thông báo lỗi/cảnh báo nội tuyến dùng trong các biểu mẫu
class AppMessageBanner extends StatelessWidget {
  final String message;
  final AppMessageSeverity severity;
  final VoidCallback? onRetry;

  const AppMessageBanner({
    super.key,
    required this.message,
    this.severity = AppMessageSeverity.error,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final (Color accent, Color softBg, IconData icon) = switch (severity) {
      AppMessageSeverity.error => (
        AppColors.danger,
        AppColors.dangerSoft,
        Icons.error_outline_rounded,
      ),
      AppMessageSeverity.warning => (
        AppColors.amber,
        AppColors.amberSoft,
        Icons.warning_amber_rounded,
      ),
      AppMessageSeverity.success => (
        AppColors.emerald,
        AppColors.emeraldSoft,
        Icons.check_circle_outline_rounded,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: softBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: 19),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 13,
                color: accent,
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
          ),
          if (onRetry != null) ...[
            const SizedBox(width: 8),
            TextButton(
              onPressed: onRetry,
              style: TextButton.styleFrom(
                foregroundColor: accent,
                minimumSize: const Size(0, 32),
                padding: const EdgeInsets.symmetric(horizontal: 10),
              ),
              child: Text(
                appTr('Thử lại'),
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
