import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/error_message_box.dart';
import '../../data/models/auth_models.dart';
import '../providers/auth_state_provider.dart';
import '../widgets/email_otp_section.dart';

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
  final _descriptionController = TextEditingController();

  // Creator Controllers
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _emailOtpController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String _gender = 'Male';
  DateTime? _selectedDob;
  bool _obscurePassword = true;
  bool _agreedToTerms = true;
  bool _isEmailOtpVerified = false;

  @override
  void dispose() {
    _clanNameController.dispose();
    _ancestorNameController.dispose();
    _originLocationController.dispose();
    _establishedYearController.dispose();
    _descriptionController.dispose();
    _fullNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _emailOtpController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submitRegister() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_agreedToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Vui lòng đồng ý với cam kết trách nhiệm gia tộc'),
          backgroundColor: Color(0xFF9B1C1C),
        ),
      );
      return;
    }

    if (!_isEmailOtpVerified) {
      await showWarningMessageBox(
        context: context,
        title: 'Chưa xác thực Email OTP',
        message:
            'Vui lòng bấm "Gửi mã OTP" và xác nhận mã 6 chữ số gửi tới email trước khi khởi lập dòng họ.',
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
      description: _descriptionController.text.trim(),
      fullName: _fullNameController.text.trim(),
      phoneNumber: _phoneController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text.trim(),
      gender: _gender,
      dateOfBirth: dobStr,
      generation: 1,
      emailOtp: _emailOtpController.text.trim(),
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
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final isDesktop = MediaQuery.sizeOf(context).width >= 960;

    return Scaffold(
      backgroundColor: const Color(0xFFFAF6F0),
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
          icon: const Icon(Icons.arrow_back_ios_new, color: Color(0xFF7A1518)),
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
            const SizedBox(height: 14),
            TextFormField(
              controller: _descriptionController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Mô tả / Lời răn dạy của dòng họ',
                hintText: 'Tộc ước, phương châm gia phong...',
              ),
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
                labelText: 'Email xác thực & nhận thông báo *',
                hintText: 'truongtoc@example.com',
              ),
              validator: (v) {
                final val = v?.trim() ?? '';
                if (val.isEmpty) return 'Vui lòng nhập email để nhận mã OTP';
                if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(val)) {
                  return 'Địa chỉ email không đúng định dạng';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            EmailOtpVerificationSection(
              emailController: _emailController,
              otpController: _emailOtpController,
              purpose: 'REGISTER_CREATOR',
              isVerified: _isEmailOtpVerified,
              onVerifiedChanged: (verified) =>
                  setState(() => _isEmailOtpVerified = verified),
            ),
            const SizedBox(height: 14),
            // Gender Selection
            const Text(
              'Giới tính *',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.male, size: 18),
                          SizedBox(width: 4),
                          Text('Nam'),
                        ],
                      ),
                    ),
                    selected: _gender == 'Male',
                    selectedColor: const Color(0xFF7A1518),
                    labelStyle: TextStyle(
                      color: _gender == 'Male'
                          ? Colors.white
                          : const Color(0xFF2B1810),
                    ),
                    onSelected: (val) {
                      if (val) setState(() => _gender = 'Male');
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ChoiceChip(
                    label: const Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.female, size: 18),
                          SizedBox(width: 4),
                          Text('Nữ'),
                        ],
                      ),
                    ),
                    selected: _gender == 'Female',
                    selectedColor: const Color(0xFF7A1518),
                    labelStyle: TextStyle(
                      color: _gender == 'Female'
                          ? Colors.white
                          : const Color(0xFF2B1810),
                    ),
                    onSelected: (val) {
                      if (val) {
                        setState(() => _gender = 'Female');
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Date of birth picker
            InkWell(
              onTap: () async {
                final now = DateTime.now();
                final picked = await showDatePicker(
                  context: context,
                  initialDate: DateTime(now.year - 40),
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
                      ? "${_selectedDob!.day}/${_selectedDob!.month}/${_selectedDob!.year}"
                      : 'Chọn ngày sinh',
                  style: TextStyle(
                    color: _selectedDob != null
                        ? const Color(0xFF2B1810)
                        : Colors.grey,
                  ),
                ),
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
