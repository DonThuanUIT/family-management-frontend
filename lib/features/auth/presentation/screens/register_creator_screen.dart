import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/heritage_bronze_drum_background.dart';
import '../../data/models/auth_models.dart';
import '../providers/auth_state_provider.dart';

import '../../../../core/l10n/app_translator.dart';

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
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String _gender = 'Male';
  String? _errorMessage;
  DateTime? _selectedDob;
  bool _obscurePassword = true;
  bool _agreedToTerms = true;

  @override
  void dispose() {
    _clanNameController.dispose();
    _ancestorNameController.dispose();
    _originLocationController.dispose();
    _establishedYearController.dispose();
    _fullNameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _proceedToOtpVerification() {
    setState(() => _errorMessage = null);
    if (!_formKey.currentState!.validate()) return;
    if (!_agreedToTerms) {
      final msg = appTr('Vui lòng đồng ý với cam kết trách nhiệm gia tộc');
      setState(() => _errorMessage = msg);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg), backgroundColor: const Color(0xFF9B1C1C)),
      );
      return;
    }

    final year = int.tryParse(_establishedYearController.text.trim());
    final dobStr = _selectedDob != null
        ? "${_selectedDob!.year.toString().padLeft(4, '0')}-${_selectedDob!.month.toString().padLeft(2, '0')}-${_selectedDob!.day.toString().padLeft(2, '0')}"
        : null;

    final draft = RegisterCreatorDraft(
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
    );

    context.push('/register-creator/verify-otp', extra: draft);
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
          title: Text(
            appTr('Tạo dòng họ'),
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
                        child: Row(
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
                                    appTr('Quyền Hạn Trưởng Tộc (Clan Head)'),
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    appTr(
                                      'Khởi tạo cây phả hệ gốc, phát hành mã mời và quản trị toàn bộ dòng họ.',
                                    ),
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
                        title: Text(
                          appTr(
                            'Tôi cam kết là đại diện có thẩm quyền của dòng họ và chịu trách nhiệm về tính trung thực của gia phả.',
                          ),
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

                      // Submit button -> navigates to dedicated OTP verification screen
                      ElevatedButton(
                        onPressed: authState.isLoading
                            ? null
                            : _proceedToOtpVerification,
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
                            : Text(
                                appTr('Đăng Ký & Xác Thực OTP'),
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
                          Text(
                            appTr('Đã có tài khoản gia tộc? '),
                            style: TextStyle(
                              fontSize: 14,
                              color: Color(0xFF2B1810),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => context.go('/login'),
                            child: Text(
                              appTr('Đăng nhập ngay'),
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
            Row(
              children: [
                Icon(Icons.account_tree, color: Color(0xFF7A1518), size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    appTr('1. Thông Tin Dòng Họ'),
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
              decoration: InputDecoration(
                labelText: appTr('Tên Dòng Họ *'),
                hintText: appTr('VD: Nguyễn Tộc, Trần Tộc, Lê Đại Gia'),
              ),
              validator: (v) => v == null || v.trim().isEmpty
                  ? appTr('Vui lòng nhập tên dòng họ')
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _ancestorNameController,
              decoration: InputDecoration(
                labelText: appTr('Danh tính Thủy Tổ (nếu rõ)'),
                hintText: appTr('VD: Cụ Thủy Tổ Nguyễn Quý Công'),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: TextFormField(
                    controller: _originLocationController,
                    decoration: InputDecoration(
                      labelText: appTr('Quê quán / Gốc tích'),
                      hintText: appTr('VD: Thái Bình'),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 1,
                  child: TextFormField(
                    controller: _establishedYearController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: appTr('Năm khởi lập'),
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
            Row(
              children: [
                Icon(Icons.person, color: Color(0xFF7A1518), size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    appTr('2. Thông Tin Trưởng Tộc'),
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
              decoration: InputDecoration(
                labelText: appTr('Họ và tên Trưởng tộc *'),
                hintText: appTr('VD: Nguyễn Trọng Hoàng'),
              ),
              validator: (v) => v == null || v.trim().isEmpty
                  ? appTr('Vui lòng nhập họ và tên')
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: appTr('Số điện thoại đăng nhập *'),
                hintText: '0901234567',
              ),
              validator: (v) => v == null || v.trim().length < 8
                  ? appTr('SĐT phải từ 8-15 ký tự')
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: appTr('Email nhận mã OTP (Gmail)'),
                hintText: 'tenban@gmail.com',
              ),
              validator: (v) {
                final trimmed = v?.trim() ?? '';
                if (trimmed.isEmpty) return null;
                if (!trimmed.contains('@') || !trimmed.contains('.')) {
                  return appTr('Địa chỉ email không hợp lệ');
                }
                return null;
              },
            ),
            const SizedBox(height: 14),
            // Compact Gender (Male/Female icon only) + Date of Birth on ONE row
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _buildCompactGenderToggle(),
                const SizedBox(width: 10),
                Expanded(child: _buildDateOfBirthField()),
              ],
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _passwordController,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                labelText: appTr('Mật khẩu bảo vệ *'),
                hintText: appTr('Tối thiểu 6 ký tự'),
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
                  ? appTr('Mật khẩu tối thiểu 6 ký tự')
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _confirmPasswordController,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                labelText: appTr('Nhập lại mật khẩu *'),
              ),
              validator: (v) {
                if (v != _passwordController.text) {
                  return appTr('Mật khẩu nhập lại không khớp');
                }
                return null;
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompactGenderToggle() {
    return Container(
      height: 54,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFD5C8BE)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildGenderIconButton(
            value: 'Male',
            icon: Icons.male,
            tooltip: 'Nam',
            key: const ValueKey('gender_male_btn'),
          ),
          const SizedBox(width: 4),
          _buildGenderIconButton(
            value: 'Female',
            icon: Icons.female,
            tooltip: appTr('Nữ'),
            key: const ValueKey('gender_female_btn'),
          ),
        ],
      ),
    );
  }

  Widget _buildGenderIconButton({
    required String value,
    required IconData icon,
    required String tooltip,
    required Key key,
  }) {
    final selected = _gender == value;
    return Semantics(
      label: tooltip,
      button: true,
      selected: selected,
      child: Tooltip(
        message: tooltip,
        child: InkWell(
          key: key,
          borderRadius: BorderRadius.circular(9),
          onTap: () => setState(() => _gender = value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: selected ? const Color(0xFF7A1518) : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              icon,
              size: 22,
              color: selected ? Colors.white : const Color(0xFF2B1810),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDateOfBirthField() {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () async {
        final now = DateTime.now();
        final picked = await showDatePicker(
          context: context,
          locale:
              Localizations.maybeLocaleOf(context) ?? const Locale('vi', 'VN'),
          initialDate: _selectedDob ?? DateTime(now.year - 40),
          firstDate: DateTime(1900),
          lastDate: now,
        );
        if (picked != null) {
          setState(() => _selectedDob = picked);
        }
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: appTr('Ngày sinh'),
          suffixIcon: Icon(Icons.calendar_month, size: 20),
        ),
        child: Text(
          _selectedDob != null
              ? "${_selectedDob!.day.toString().padLeft(2, '0')}/${_selectedDob!.month.toString().padLeft(2, '0')}/${_selectedDob!.year.toString().padLeft(4, '0')}"
              : 'dd/MM/yyyy',
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: _selectedDob != null ? const Color(0xFF2B1810) : Colors.grey,
          ),
        ),
      ),
    );
  }
}
