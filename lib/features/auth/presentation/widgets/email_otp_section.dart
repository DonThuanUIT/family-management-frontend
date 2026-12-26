import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/error_message_box.dart';
import '../../data/datasources/auth_remote_datasource.dart';

import '../../../../core/l10n/app_translator.dart';

/// Khối xác thực Email bằng mã OTP 6 số dùng chung cho màn hình đăng ký
/// (`REGISTER_CREATOR` và `REGISTER_MEMBER`).
class EmailOtpVerificationSection extends ConsumerStatefulWidget {
  final TextEditingController emailController;
  final TextEditingController otpController;
  final String purpose;
  final bool isVerified;
  final ValueChanged<bool> onVerifiedChanged;

  const EmailOtpVerificationSection({
    super.key,
    required this.emailController,
    required this.otpController,
    required this.purpose,
    required this.isVerified,
    required this.onVerifiedChanged,
  });

  @override
  ConsumerState<EmailOtpVerificationSection> createState() =>
      _EmailOtpVerificationSectionState();
}

class _EmailOtpVerificationSectionState
    extends ConsumerState<EmailOtpVerificationSection> {
  static final _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  Timer? _cooldownTimer;
  int _cooldownSeconds = 0;
  bool _isSending = false;
  bool _isVerifying = false;
  bool _otpSent = false;
  String? _statusMessage;
  String _lastEmail = '';

  @override
  void initState() {
    super.initState();
    _lastEmail = widget.emailController.text.trim();
    widget.emailController.addListener(_handleEmailChanged);
  }

  @override
  void dispose() {
    widget.emailController.removeListener(_handleEmailChanged);
    _cooldownTimer?.cancel();
    super.dispose();
  }

  void _handleEmailChanged() {
    final current = widget.emailController.text.trim();
    if (current != _lastEmail) {
      _lastEmail = current;
      if (widget.isVerified || _otpSent) {
        widget.onVerifiedChanged(false);
        setState(() {
          _otpSent = false;
          _statusMessage = null;
        });
      }
    }
  }

  void _startCooldown([int seconds = 60]) {
    _cooldownTimer?.cancel();
    setState(() => _cooldownSeconds = seconds);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownSeconds <= 1) {
        timer.cancel();
        setState(() => _cooldownSeconds = 0);
      } else {
        setState(() => _cooldownSeconds--);
      }
    });
  }

  Future<void> _handleSendOtp() async {
    final email = widget.emailController.text.trim();
    if (email.isEmpty || !_emailRegex.hasMatch(email)) {
      await showErrorMessageBox(
        context: context,
        title: appTr('Email chưa hợp lệ'),
        error: appTr('Vui lòng nhập đúng địa chỉ email trước khi gửi mã OTP.'),
      );
      return;
    }

    setState(() {
      _isSending = true;
      _statusMessage = null;
    });

    try {
      final message = await ref
          .read(authRemoteDataSourceProvider)
          .sendRegisterEmailOtp(email: email, purpose: widget.purpose);
      if (!mounted) return;
      widget.onVerifiedChanged(false);
      setState(() {
        _otpSent = true;
        _statusMessage = message;
      });
      _startCooldown(60);
    } catch (e) {
      if (!mounted) return;
      await showErrorMessageBox(
        context: context,
        title: appTr('Không thể gửi mã OTP'),
        error: e,
      );
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _handleVerifyOtp() async {
    final email = widget.emailController.text.trim();
    final code = widget.otpController.text.trim();
    if (code.length != 6) {
      await showErrorMessageBox(
        context: context,
        title: appTr('Mã OTP chưa đủ 6 số'),
        error: appTr(
          'Vui lòng nhập đủ 6 chữ số mã OTP đã gửi tới email của bạn.',
        ),
      );
      return;
    }

    setState(() => _isVerifying = true);
    try {
      await ref
          .read(authRemoteDataSourceProvider)
          .verifyRegisterEmailOtp(
            email: email,
            otpCode: code,
            purpose: widget.purpose,
          );
      if (!mounted) return;
      widget.onVerifiedChanged(true);
      setState(() {
        _statusMessage = appTr('Email "$email" đã được xác thực thành công.');
      });
    } catch (e) {
      if (!mounted) return;
      widget.onVerifiedChanged(false);
      await showErrorMessageBox(
        context: context,
        title: appTr('Xác thực OTP thất bại'),
        error: e,
      );
    } finally {
      if (mounted) setState(() => _isVerifying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: widget.isVerified
            ? AppColors.emeraldSoft.withValues(alpha: 0.55)
            : AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: widget.isVerified
              ? AppColors.emerald.withValues(alpha: 0.4)
              : AppColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                widget.isVerified
                    ? Icons.verified_rounded
                    : Icons.mark_email_read_outlined,
                size: 18,
                color: widget.isVerified
                    ? AppColors.emerald
                    : AppColors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.isVerified
                      ? appTr('Email đã xác thực OTP')
                      : appTr('Xác thực Email bằng mã OTP *'),
                  style: TextStyle(
                    fontFamily: AppTypography.sans,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: widget.isVerified
                        ? AppColors.emerald
                        : AppColors.ink,
                  ),
                ),
              ),
              OutlinedButton(
                onPressed: (_isSending || _cooldownSeconds > 0)
                    ? null
                    : _handleSendOtp,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  side: const BorderSide(color: AppColors.primary),
                ),
                child: _isSending
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        _cooldownSeconds > 0
                            ? appTr('Gửi lại (${_cooldownSeconds}s)')
                            : (_otpSent
                                  ? appTr('Gửi lại OTP')
                                  : appTr('Gửi mã OTP')),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ],
          ),
          if (_statusMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              _statusMessage!,
              style: TextStyle(
                fontFamily: AppTypography.sans,
                fontSize: 12,
                color: widget.isVerified
                    ? AppColors.emerald
                    : AppColors.inkSecondary,
                height: 1.35,
              ),
            ),
          ],
          if (!widget.isVerified) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextFormField(
                    controller: widget.otpController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: InputDecoration(
                      labelText: appTr('Mã OTP (6 chữ số) *'),
                      hintText: appTr('Nhập 6 chữ số từ email'),
                      counterText: '',
                      isDense: true,
                      prefixIcon: Icon(Icons.pin_outlined, size: 18),
                    ),
                    validator: (val) {
                      final trimmed = val?.trim() ?? '';
                      if (trimmed.isEmpty) {
                        return appTr('Vui lòng nhập mã OTP gửi qua email');
                      }
                      if (trimmed.length != 6) {
                        return appTr('Mã OTP phải gồm đúng 6 chữ số');
                      }
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  onPressed: _isVerifying ? null : _handleVerifyOtp,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    minimumSize: const Size(110, 46),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                  ),
                  child: _isVerifying
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          appTr('Xác nhận'),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
