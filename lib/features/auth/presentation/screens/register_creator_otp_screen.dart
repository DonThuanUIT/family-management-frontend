import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/error_message_box.dart';
import '../../../../core/widgets/heritage_bronze_drum_background.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/models/auth_models.dart';
import '../providers/auth_state_provider.dart';

import '../../../../core/l10n/app_translator.dart';

/// Màn hình riêng để nhận và xác minh mã OTP trước khi khởi lập dòng họ.
class RegisterCreatorOtpScreen extends ConsumerStatefulWidget {
  final RegisterCreatorDraft? draft;

  const RegisterCreatorOtpScreen({super.key, required this.draft});

  @override
  ConsumerState<RegisterCreatorOtpScreen> createState() =>
      _RegisterCreatorOtpScreenState();
}

class _RegisterCreatorOtpScreenState
    extends ConsumerState<RegisterCreatorOtpScreen> {
  final _formKey = GlobalKey<FormState>();
  final _otpController = TextEditingController();

  late String _selectedChannel;
  String? _challengeId;
  String? _maskedDestination;
  String? _debugOtpCode;
  bool _isSendingOtp = false;
  int _cooldownSeconds = 0;
  Timer? _cooldownTimer;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final draft = widget.draft;
    _selectedChannel = (draft != null && draft.hasEmail) ? 'EMAIL' : 'PHONE';
    if (draft != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _sendOtp();
        }
      });
    }
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  String _targetForChannel(RegisterCreatorDraft draft, String channel) {
    return channel == 'EMAIL' ? draft.email.trim() : draft.phoneNumber.trim();
  }

  Future<void> _sendOtp() async {
    final draft = widget.draft;
    if (draft == null) return;

    if (_selectedChannel == 'EMAIL' && !draft.hasEmail) {
      setState(() {
        _errorMessage = appTr(
          'Bạn chưa nhập Email ở bước đăng ký. Hãy quay lại để thêm Gmail hoặc chuyển sang nhận qua SMS.',
        );
      });
      return;
    }

    final destination = _targetForChannel(draft, _selectedChannel);
    setState(() {
      _isSendingOtp = true;
      _errorMessage = null;
    });

    try {
      final response = await ref
          .read(authRemoteDataSourceProvider)
          .sendRegistrationOtp(
            SendRegistrationOtpRequestDto(
              destination: destination,
              channel: _selectedChannel,
            ),
          );
      if (!mounted) return;
      _startCooldownTimer();
      setState(() {
        _challengeId = response.challengeId;
        _maskedDestination = response.maskedDestination;
        _debugOtpCode = response.debugOtpCode;
      });
    } catch (e) {
      if (!mounted) return;
      final cleanError = formatErrorMessage(e);
      setState(() => _errorMessage = cleanError);
    } finally {
      if (mounted) {
        setState(() => _isSendingOtp = false);
      }
    }
  }

  void _startCooldownTimer() {
    _cooldownTimer?.cancel();
    setState(() => _cooldownSeconds = 60);
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownSeconds <= 1) {
        timer.cancel();
        setState(() => _cooldownSeconds = 0);
      } else {
        setState(() => _cooldownSeconds -= 1);
      }
    });
  }

  Future<void> _onChannelChanged(String nextChannel) async {
    if (nextChannel == _selectedChannel) return;
    _cooldownTimer?.cancel();
    setState(() {
      _selectedChannel = nextChannel;
      _challengeId = null;
      _maskedDestination = null;
      _debugOtpCode = null;
      _cooldownSeconds = 0;
      _errorMessage = null;
      _otpController.clear();
    });
    await _sendOtp();
  }

  Future<void> _verifyAndCompleteRegistration() async {
    final draft = widget.draft;
    if (draft == null) return;

    setState(() => _errorMessage = null);
    if (!_formKey.currentState!.validate()) return;

    if (_challengeId == null || _challengeId!.isEmpty) {
      setState(() {
        _errorMessage = appTr(
          'Vui lòng gửi mã OTP trước khi xác minh tài khoản.',
        );
      });
      return;
    }

    try {
      await ref
          .read(authStateProvider.notifier)
          .registerCreator(
            draft.toRequest(
              otpChallengeId: _challengeId!,
              otpCode: _otpController.text.trim(),
            ),
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            appTr('Khởi lập dòng họ thành công! Chào mừng Trưởng tộc.'),
          ),
          backgroundColor: Color(0xFF0F766E),
        ),
      );
      context.go('/home');
    } catch (e) {
      if (!mounted) return;
      final cleanError = formatErrorMessage(e);
      setState(() => _errorMessage = cleanError);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(cleanError), backgroundColor: AppColors.danger),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = widget.draft;
    final authState = ref.watch(authStateProvider);

    return HeritageBronzeDrumBackground(
      opacity: 0.14,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(
            appTr('Xác Minh Mã OTP'),
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF7A1518),
            ),
          ),
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new,
              color: Color(0xFF7A1518),
            ),
            tooltip: appTr('Quay lại'),
            onPressed: () {
              if (Navigator.of(context).canPop()) {
                context.pop();
              } else {
                context.go('/register-creator');
              }
            },
          ),
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: draft == null
                    ? _buildMissingDraftCard(context)
                    : _buildOtpCard(draft, authState),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMissingDraftCard(BuildContext context) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE8DFD8)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.info_outline_rounded,
              color: Color(0xFF7A1518),
              size: 40,
            ),
            const SizedBox(height: 12),
            Text(
              appTr('Phiên đăng ký không còn hiệu lực'),
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Color(0xFF2B1810),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              appTr(
                'Vui lòng quay lại màn hình Khởi Lập Dòng Họ để nhập thông tin đăng ký.',
              ),
              style: TextStyle(fontSize: 13.5, color: Color(0xFF6E5A52)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: () => context.go('/register-creator'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF7A1518),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(appTr('Quay lại Khởi Lập Dòng Họ')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOtpCard(RegisterCreatorDraft draft, AuthState authState) {
    final isEmailChannel = _selectedChannel == 'EMAIL';
    final targetDisplay =
        _maskedDestination ?? _targetForChannel(draft, _selectedChannel);

    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xFFE8DFD8)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: const Color(0xFF7A1518).withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isEmailChannel
                        ? Icons.mark_email_read_outlined
                        : Icons.sms_outlined,
                    color: const Color(0xFF7A1518),
                    size: 32,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                appTr('Nhập Mã Xác Thực OTP'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF7A1518),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                isEmailChannel
                    ? appTr(
                        'Mã xác minh 6 chữ số được gửi tới Gmail:\n$targetDisplay',
                      )
                    : appTr(
                        'Mã xác minh 6 chữ số được gửi tới SĐT:\n$targetDisplay',
                      ),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.5,
                  color: Color(0xFF5D4C45),
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 18),

              // Kênh nhận OTP (Email / SMS)
              SegmentedButton<String>(
                segments: [
                  ButtonSegment<String>(
                    value: 'EMAIL',
                    label: Text('Email (Gmail)'),
                    icon: Icon(Icons.email_outlined, size: 17),
                  ),
                  ButtonSegment<String>(
                    value: 'PHONE',
                    label: Text(appTr('SĐT (SMS)')),
                    icon: Icon(Icons.sms_outlined, size: 17),
                  ),
                ],
                selected: {_selectedChannel},
                onSelectionChanged: _isSendingOtp
                    ? null
                    : (selection) {
                        if (selection.isNotEmpty) {
                          _onChannelChanged(selection.first);
                        }
                      },
              ),
              const SizedBox(height: 14),

              // Trạng thái gửi OTP
              if (_isSendingOtp)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFAF6F0),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      SizedBox(width: 10),
                      Text(
                        appTr('Đang gửi mã xác thực OTP...'),
                        style: TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                )
              else if (_challengeId != null) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.emeraldSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isEmailChannel
                            ? appTr(
                                'Đã gửi mã OTP qua Email tới $_maskedDestination',
                              )
                            : appTr(
                                'Đã gửi mã OTP qua SMS tới $_maskedDestination',
                              ),
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.emerald,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (_debugOtpCode != null &&
                          _debugOtpCode!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          appTr(
                            'Chế độ dev (chưa cấu hình SMTP/SMS): $_debugOtpCode',
                          ),
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.emerald,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),

              // Ô nhập 6 chữ số OTP
              TextFormField(
                controller: _otpController,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 10,
                ),
                decoration: InputDecoration(
                  labelText: appTr('Mã xác thực OTP (6 chữ số) *'),
                  hintText: '000000',
                  counterText: '',
                ),
                validator: (v) {
                  final trimmed = v?.trim() ?? '';
                  if (trimmed.length != 6) {
                    return appTr('Vui lòng nhập đủ 6 chữ số mã OTP');
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),

              // Gửi lại OTP
              Wrap(
                alignment: WrapAlignment.center,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    appTr('Chưa nhận được mã? '),
                    style: TextStyle(fontSize: 13, color: Color(0xFF6E5A52)),
                  ),
                  TextButton(
                    onPressed: (_isSendingOtp || _cooldownSeconds > 0)
                        ? null
                        : _sendOtp,
                    child: Text(
                      _cooldownSeconds > 0
                          ? appTr('Gửi lại sau ${_cooldownSeconds}s')
                          : appTr('Gửi lại mã OTP'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),

              if (_errorMessage != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.dangerSoft,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.danger.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: AppColors.danger,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(
                            color: AppColors.danger,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 18),

              ElevatedButton(
                onPressed: (authState.isLoading || _isSendingOtp)
                    ? null
                    : _verifyAndCompleteRegistration,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7A1518),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: authState.isLoading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        appTr('Xác Minh & Vào Màn Hình Chính'),
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () {
                  if (Navigator.of(context).canPop()) {
                    context.pop();
                  } else {
                    context.go('/register-creator');
                  }
                },
                child: Text(appTr('Quay lại chỉnh sửa thông tin đăng ký')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
