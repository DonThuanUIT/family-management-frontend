import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/error_message_box.dart';
import '../../../../core/widgets/heritage_bronze_drum_background.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/models/auth_models.dart';
import '../providers/auth_state_provider.dart';

class RegisterCreatorScreen extends ConsumerStatefulWidget {
  const RegisterCreatorScreen({super.key});

  @override
  ConsumerState<RegisterCreatorScreen> createState() =>
      _RegisterCreatorScreenState();
}

class _RegisterCreatorScreenState extends ConsumerState<RegisterCreatorScreen> {
  final _formKey = GlobalKey<FormState>();

  // Clan Controllers
  final _clanNameController = TextEditingController();
  final _ancestorNameController = TextEditingController();
  final _originLocationController = TextEditingController();
  final _establishedYearController = TextEditingController();

  // Creator Controllers
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _otpCodeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String _gender = 'Male';
  String _otpChannel = 'PHONE';
  String? _otpChallengeId;
  String? _otpMaskedDestination;
  String? _debugOtpCode;
  bool _isSendingOtp = false;
  int _otpCooldownSeconds = 0;
  Timer? _otpCooldownTimer;
  String? _errorMessage;
  DateTime? _selectedDob;
  bool _obscurePassword = true;
  bool _agreedToTerms = true;

  @override
  void initState() {
    super.initState();
    _phoneController.addListener(_handleOtpTargetChanged);
    _emailController.addListener(_handleOtpTargetChanged);
  }

  void _handleOtpTargetChanged() {
    if (_otpChallengeId != null && mounted) {
      setState(() {
        _otpChallengeId = null;
        _otpMaskedDestination = null;
        _debugOtpCode = null;
      });
    }
  }

  @override
  void dispose() {
    _otpCooldownTimer?.cancel();
    _phoneController.removeListener(_handleOtpTargetChanged);
    _emailController.removeListener(_handleOtpTargetChanged);
    _clanNameController.dispose();
    _ancestorNameController.dispose();
    _originLocationController.dispose();
    _establishedYearController.dispose();
    _fullNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _otpCodeController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _sendOtp() async {
    final destination = _otpChannel == 'EMAIL'
        ? _emailController.text.trim()
        : _phoneController.text.trim();

    if (_otpChannel == 'PHONE' && destination.length < 8) {
      setState(() {
        _errorMessage = 'Vui lòng nhập số điện thoại hợp lệ (8-15 chữ số) trước khi nhận mã OTP.';
      });
      return;
    }
    if (_otpChannel == 'EMAIL' && !destination.contains('@')) {
      setState(() {
        _errorMessage = 'Vui lòng nhập địa chỉ email hợp lệ trước khi nhận mã OTP qua Email.';
      });
      return;
    }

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
              channel: _otpChannel,
            ),
          );
      if (!mounted) return;
      _otpCooldownTimer?.cancel();
      setState(() {
        _otpChallengeId = response.challengeId;
        _otpMaskedDestination = response.maskedDestination;
        _debugOtpCode = response.debugOtpCode;
        _otpCooldownSeconds = 60;
      });
      _otpCooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        if (_otpCooldownSeconds <= 1) {
          timer.cancel();
          setState(() => _otpCooldownSeconds = 0);
        } else {
          setState(() => _otpCooldownSeconds -= 1);
        }
      });
    } catch (e) {
      if (!mounted) return;
      final cleanError = formatErrorMessage(e);
      setState(() => _errorMessage = cleanError);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(cleanError), backgroundColor: AppColors.danger),
      );
    } finally {
      if (mounted) {
        setState(() => _isSendingOtp = false);
      }
    }
  }

  Future<void> _submitRegister() async {
    setState(() => _errorMessage = null);
    if (!_formKey.currentState!.validate()) return;
    if (!_agreedToTerms) {
      const msg = 'Vui lòng đồng ý với cam kết trách nhiệm gia tộc';
      setState(() => _errorMessage = msg);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(msg), backgroundColor: Color(0xFF9B1C1C)),
      );
      return;
    }

    if (_otpChallengeId == null || _otpChallengeId!.isEmpty) {
      const msg = 'Vui lòng gửi và xác nhận mã OTP trước khi khởi lập dòng họ.';
      setState(() => _errorMessage = msg);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(msg), backgroundColor: Color(0xFF9B1C1C)),
      );
      return;
    }

    final year = int.tryParse(_establishedYearController.text.trim());
    final dobStr = _selectedDob != null
        ? "${_selectedDob!.year.toString().padLeft(4, '0')}-${_selectedDob!.month.toString().padLeft(2, '0')}-${_selectedDob!.day.toString().padLeft(2, '0')}"
        : null;

    final request = RegisterCreatorRequestDto(
      clanName: _clanNameController.text.trim(),
      ancestorName: _ancestorNameController.text.trim(),
      originLocation: _originLocationController.text.trim(),
      establishedYear: year,
      fullName: _fullNameController.text.trim(),
      phoneNumber: _phoneController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text.trim(),
      gender: _gender,
      dateOfBirth: dobStr,
      generation: 1,
      otpChallengeId: _otpChallengeId,
      otpCode: _otpCodeController.text.trim(),
    );

    try {
      await ref.read(authStateProvider.notifier).registerCreator(request);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Khởi lập dòng họ thành công! Chào mừng Trưởng tộc.'),
            backgroundColor: Color(0xFF0F766E),
          ),
        );
        context.go('/home');
      }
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
    final authState = ref.watch(authStateProvider);
    final isDesktop = MediaQuery.sizeOf(context).width >= 960;

    return HeritageBronzeDrumBackground(
      opacity: 0.14,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text(
            'Khởi Lập Dòng Họ',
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
            tooltip: 'Quay lại',
            onPressed: () {
              if (Navigator.of(context).canPop()) {
                context.pop();
              } else {
                context.go('/login');
              }
            },
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: isDesktop ? 32 : 20,
              vertical: isDesktop ? 20 : 12,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: isDesktop ? 1080 : 580),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header card
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: const Color(0xFF7A1518),
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF7A1518).withAlpha(50),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.workspace_premium_outlined,
                              color: Color(0xFFE2AA36),
                              size: 36,
                            ),
                            SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Quyền Hạn Trưởng Tộc (Clan Head)',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    'Khởi tạo cây phả hệ gốc, phát hành mã mời và quản trị toàn bộ dòng họ.',
                                    style: TextStyle(
                                      color: Color(0xFFE5D5D0),
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Section 1 & Section 2: 2 cột song song trên Desktop, xếp dọc trên Mobile
                      if (isDesktop)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: _buildClanInfoCard()),
                            const SizedBox(width: 20),
                            Expanded(child: _buildCreatorInfoCard()),
                          ],
                        )
                      else ...[
                        _buildClanInfoCard(),
                        const SizedBox(height: 16),
                        _buildCreatorInfoCard(),
                      ],
                      const SizedBox(height: 14),

                      // Agreement
                      CheckboxListTile(
                        value: _agreedToTerms,
                        activeColor: const Color(0xFF7A1518),
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: const Text(
                          'Tôi cam kết là đại diện có thẩm quyền của dòng họ và chịu trách nhiệm về tính trung thực của gia phả.',
                          style: TextStyle(fontSize: 12.5),
                        ),
                        onChanged: (val) =>
                            setState(() => _agreedToTerms = val ?? true),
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
                      const SizedBox(height: 16),

                      // Submit button
                      ElevatedButton(
                        onPressed: authState.isLoading ? null : _submitRegister,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF7A1518),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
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
                            : const Text(
                                'Khởi Lập Dòng Họ & Mở Cây Gia Phả',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                      ),
                      const SizedBox(height: 20),

                      // Đã có tài khoản? Đăng nhập ngay
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text(
                            'Đã có tài khoản gia tộc? ',
                            style: TextStyle(
                              fontSize: 14,
                              color: Color(0xFF2B1810),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => context.go('/login'),
                            child: const Text(
                              'Đăng nhập ngay',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF7A1518),
                                decoration: TextDecoration.underline,
                                decorationColor: Color(0xFF7A1518),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildClanInfoCard() {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE8DFD8)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.account_tree, color: Color(0xFF7A1518), size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '1. Thông Tin Dòng Họ',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF7A1518),
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            TextFormField(
              controller: _clanNameController,
              decoration: const InputDecoration(
                labelText: 'Tên Dòng Họ *',
                hintText: 'VD: Nguyễn Tộc, Trần Tộc, Lê Đại Gia',
              ),
              validator: (v) => v == null || v.trim().isEmpty
                  ? 'Vui lòng nhập tên dòng họ'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _ancestorNameController,
              decoration: const InputDecoration(
                labelText: 'Danh tính Thủy Tổ (nếu rõ)',
                hintText: 'VD: Cụ Thủy Tổ Nguyễn Quý Công',
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _originLocationController,
                    decoration: const InputDecoration(
                      labelText: 'Quê quán / Gốc tích',
                      hintText: 'VD: Thái Bình',
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 1,
                  child: TextFormField(
                    controller: _establishedYearController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Năm khởi lập',
                      hintText: '1820',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCreatorInfoCard() {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE8DFD8)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.person, color: Color(0xFF7A1518), size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '2. Thông Tin Trưởng Tộc',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF7A1518),
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            TextFormField(
              controller: _fullNameController,
              decoration: const InputDecoration(
                labelText: 'Họ và tên Trưởng tộc *',
                hintText: 'VD: Nguyễn Trọng Hoàng',
              ),
              validator: (v) => v == null || v.trim().isEmpty
                  ? 'Vui lòng nhập họ và tên'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Số điện thoại đăng nhập *',
                hintText: '0901234567',
              ),
              validator: (v) => v == null || v.trim().length < 8
                  ? 'SĐT phải từ 8-15 ký tự'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email nhận thông báo',
                hintText: 'truongtoc@example.com',
              ),
            ),
            const SizedBox(height: 14),
            // Gender Selection
            const Text(
              'Giới tính *',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment<String>(
                    value: 'Male',
                    label: Text('Nam'),
                    icon: Icon(Icons.male, size: 17),
                  ),
                  ButtonSegment<String>(
                    value: 'Female',
                    label: Text('Nữ'),
                    icon: Icon(Icons.female, size: 17),
                  ),
                  ButtonSegment<String>(
                    value: 'Other',
                    label: Text('Khác'),
                    icon: Icon(Icons.person_outline, size: 17),
                  ),
                ],
                selected: {_gender},
                style: ButtonStyle(
                  backgroundColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return const Color(0xFF7A1518);
                    }
                    return Colors.white;
                  }),
                  foregroundColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return Colors.white;
                    }
                    return const Color(0xFF2B1810);
                  }),
                ),
                onSelectionChanged: (selection) {
                  if (selection.isNotEmpty) {
                    setState(() => _gender = selection.first);
                  }
                },
              ),
            ),
            const SizedBox(height: 14),
            // Date of birth picker
            InkWell(
              onTap: () async {
                final now = DateTime.now();
                final picked = await showDatePicker(
                  context: context,
                  locale: const Locale('vi', 'VN'),
                  initialDate: _selectedDob ?? DateTime(now.year - 40),
                  firstDate: DateTime(1900),
                  lastDate: now,
                );
                if (picked != null) {
                  setState(() => _selectedDob = picked);
                }
              },
              child: InputDecorator(
                decoration: const InputDecoration(
                  labelText: 'Ngày tháng năm sinh',
                  suffixIcon: Icon(Icons.calendar_month),
                ),
                child: Text(
                  _selectedDob != null
                      ? "${_selectedDob!.day.toString().padLeft(2, '0')}/${_selectedDob!.month.toString().padLeft(2, '0')}/${_selectedDob!.year.toString().padLeft(4, '0')}"
                      : 'Chọn ngày sinh (dd/MM/yyyy)',
                  style: TextStyle(
                    color: _selectedDob != null
                        ? const Color(0xFF2B1810)
                        : Colors.grey,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 14),
            // Inline OTP Verification (#270)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFAF6F0),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE8DFD8)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Xác thực OTP *',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF7A1518),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment<String>(
                            value: 'PHONE',
                            label: Text('SMS'),
                          ),
                          ButtonSegment<String>(
                            value: 'EMAIL',
                            label: Text('Email'),
                          ),
                        ],
                        selected: {_otpChannel},
                        onSelectionChanged: (selection) {
                          if (selection.isNotEmpty) {
                            setState(() {
                              _otpChannel = selection.first;
                              _otpChallengeId = null;
                              _otpMaskedDestination = null;
                              _debugOtpCode = null;
                            });
                          }
                        },
                      ),
                      FilledButton.tonalIcon(
                        onPressed: (_isSendingOtp || _otpCooldownSeconds > 0)
                            ? null
                            : _sendOtp,
                        icon: _isSendingOtp
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.sms_outlined, size: 17),
                        label: Text(
                          _otpCooldownSeconds > 0
                              ? 'Gửi lại (${_otpCooldownSeconds}s)'
                              : 'Gửi mã OTP',
                        ),
                      ),
                    ],
                  ),
                  if (_otpChallengeId != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.emeraldSoft,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _debugOtpCode != null && _debugOtpCode!.isNotEmpty
                            ? 'Đã gửi mã OTP tới ${_otpMaskedDestination ?? ''} (Mã: $_debugOtpCode)'
                            : 'Đã gửi mã OTP tới ${_otpMaskedDestination ?? ''}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.emerald,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _otpCodeController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    decoration: const InputDecoration(
                      labelText: 'Mã xác thực OTP (6 chữ số) *',
                      hintText: 'Nhập mã 6 chữ số',
                      counterText: '',
                    ),
                    validator: (v) {
                      final trimmed = v?.trim() ?? '';
                      if (trimmed.length != 6) {
                        return 'Vui lòng nhập đủ 6 chữ số mã OTP';
                      }
                      return null;
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                labelText: 'Mật khẩu bảo vệ *',
                hintText: 'Tối thiểu 6 ký tự',
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscurePassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
              validator: (v) => v == null || v.trim().length < 6
                  ? 'Mật khẩu tối thiểu 6 ký tự'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _confirmPasswordController,
              obscureText: _obscurePassword,
              decoration: const InputDecoration(
                labelText: 'Nhập lại mật khẩu *',
              ),
              validator: (v) {
                if (v != _passwordController.text) {
                  return 'Mật khẩu nhập lại không khớp';
                }
                return null;
              },
            ),
          ],
        ),
      ),
    );
  }
}
