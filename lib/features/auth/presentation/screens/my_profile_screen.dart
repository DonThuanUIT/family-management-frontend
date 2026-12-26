import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/heritage_shell_scope.dart';
import '../../../shared/presentation/widgets/heritage_nav_bar.dart';
import '../providers/profile_provider.dart';
import '../../data/models/profile_models.dart';

import '../../../../core/l10n/app_translator.dart';

/// Màn hình Hồ sơ cá nhân của thành viên (US-22).
/// Cho phép:
/// 1. Xem thông tin phả hệ cố định ở chế độ Read-only (Họ tên, ngày sinh, đời thứ, chi tộc).
/// 2. Cập nhật các trường thông tin liên lạc (Số điện thoại, email, địa chỉ thường trú).
/// 3. Đổi mật khẩu tài khoản tự phục vụ an toàn.
class MyProfileScreen extends ConsumerStatefulWidget {
  const MyProfileScreen({super.key});

  @override
  ConsumerState<MyProfileScreen> createState() => _MyProfileScreenState();
}

class _MyProfileScreenState extends ConsumerState<MyProfileScreen> {
  // Form liên lạc
  final _contactFormKey = GlobalKey<FormState>();
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _addressController;

  // Form đổi mật khẩu
  final _passwordFormKey = GlobalKey<FormState>();
  late final TextEditingController _currentPasswordController;
  late final TextEditingController _newPasswordController;
  late final TextEditingController _confirmPasswordController;

  bool _obscureCurrentPassword = true;
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;

  UserProfileDto? _contactSource;

  @override
  void initState() {
    super.initState();
    _phoneController = TextEditingController();
    _emailController = TextEditingController();
    _addressController = TextEditingController();

    _currentPasswordController = TextEditingController();
    _newPasswordController = TextEditingController();
    _confirmPasswordController = TextEditingController();
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();

    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _populateContactFields(ProfileState state) {
    if (state.profile != null &&
        !identical(state.profile, _contactSource) &&
        !state.isUpdatingContact) {
      _phoneController.text = state.profile!.phoneNumber;
      _emailController.text = state.profile!.email ?? '';
      _addressController.text = state.profile!.address ?? '';
      _contactSource = state.profile;
    }
  }

  String _formatDate(DateTime? dt) {
    if (dt == null) return appTr('Chưa cập nhật');
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final year = dt.year.toString();
    return '$day/$month/$year';
  }

  String _formatGender(String? gender) {
    if (gender == null) return appTr('Chưa rõ');
    switch (gender.toUpperCase()) {
      case 'MALE':
        return 'Nam';
      case 'FEMALE':
        return appTr('Nữ');
      default:
        return appTr('Khác');
    }
  }

  String _formatRole(String role) => switch (role
      .trim()
      .toUpperCase()
      .replaceFirst(RegExp('^ROLE_'), '')) {
    'CLAN_HEAD' || 'TRUONG_TOC' => appTr('Trưởng tộc'),
    'BRANCH_HEAD' || 'TRUONG_NHANH' => appTr('Trưởng chi'),
    'MEMBER' || 'THANH_VIEN' => appTr('Thành viên'),
    'TREASURER' || 'THU_QUY' => appTr('Thủ quỹ'),
    'ADMIN' => appTr('Quản trị viên'),
    'ORGANIZER' || 'EVENT_ORGANIZER' || 'BAN_TO_CHUC' => appTr('Ban tổ chức'),
    _ => appTr('Chưa xác định'),
  };

  String _status(String? code) =>
      switch (code?.trim().toLowerCase().replaceAll('_', '')) {
        'active' => appTr('Đã kích hoạt'),
        'pendingapproval' => appTr('Chờ phê duyệt'),
        'deactivated' => appTr('Đã vô hiệu hóa'),
        'suspended' => appTr('Tạm đình chỉ'),
        _ => appTr('Chưa xác định'),
      };

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(profileProvider);
    final notifier = ref.read(profileProvider.notifier);

    // Điền dữ liệu liên lạc vào controller khi tải xong hồ sơ lần đầu
    _populateContactFields(state);

    // Lắng nghe sự kiện thông báo lỗi hoặc thành công
    ref.listen<ProfileState>(profileProvider, (prev, next) {
      if (next.errorMessage != null &&
          next.errorMessage != prev?.errorMessage) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error_outline, color: Colors.white, size: 20),
                const SizedBox(width: 8),
                Expanded(child: Text(next.errorMessage!)),
              ],
            ),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else if (next.successMessage != null &&
          next.successMessage != prev?.successMessage) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(
                  Icons.check_circle_outline,
                  color: Colors.white,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(next.successMessage!)),
              ],
            ),
            backgroundColor: AppColors.emerald,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    });

    final isInsideShell = HeritageShellScope.isInside(context);

    return Scaffold(
      backgroundColor: HeritageShellScope.scaffoldBackgroundColor(context),
      appBar: HeritageShellScope.appBarOrNull(
        context,
        HeritageNavBar(
          currentRoute: '/profile',
          customTitle: appTr('Hồ sơ cá nhân'),
        ),
      ),
      bottomNavigationBar: isInsideShell
          ? null
          : const HeritageBottomNavBar(currentRoute: '/profile'),
      body: state.isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : state.profile == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      appTr('Không tải được hồ sơ cá nhân.'),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: notifier.loadProfile,
                      icon: const Icon(Icons.refresh),
                      label: Text(appTr('Thử lại')),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              color: AppColors.primary,
              onRefresh: () async {
                _contactSource = null;
                await notifier.loadProfile();
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 24,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 720),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildHeaderCard(context, state),
                        const SizedBox(height: 20),
                        _buildGenealogyImmutableCard(context, state),
                        if (state.profile?.memberId != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 16),
                            child: OutlinedButton.icon(
                              onPressed: () => context.push(
                                '/members/${Uri.encodeComponent(state.profile!.memberId!)}',
                              ),
                              icon: const Icon(Icons.auto_stories_outlined),
                              label: Text(
                                appTr(
                                  'Ảnh chân dung, tiểu sử và tư liệu gia sử',
                                ),
                                textAlign: TextAlign.center,
                              ),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                side: const BorderSide(
                                  color: AppColors.borderStrong,
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(height: 20),
                        _buildClanBankingCard(context, state),
                        const SizedBox(height: 20),
                        _buildContactEditableCard(context, state, notifier),
                        const SizedBox(height: 20),
                        _buildPasswordChangeCard(context, state, notifier),
                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  // Header thông tin đại diện tóm tắt
  Widget _buildHeaderCard(BuildContext context, ProfileState state) {
    final profile = state.profile;
    final active = profile?.accountStatus?.trim().toLowerCase() == 'active';
    final fullName = profile?.fullName ?? appTr('Thành viên Dòng họ');
    final initial = fullName.trim().isNotEmpty
        ? fullName.trim().split(RegExp(r'\s+')).last[0].toUpperCase()
        : 'T';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.primaryDeep],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.gold, width: 2),
            ),
            child: Center(
              child: Text(
                initial,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fullName,
                  style: const TextStyle(
                    fontFamily: AppTypography.serif,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  appTr(
                    'Chi tộc: ${profile?.branchName ?? "Chưa gán nhánh"} • Đời thứ: ${profile?.generation ?? "Chưa rõ"}',
                  ),
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.inkMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    if (profile?.roles != null && profile!.roles.isNotEmpty)
                      ...profile.roles.map(
                        (r) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primarySoft,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: AppColors.primary.withAlpha(40),
                            ),
                          ),
                          child: Text(
                            _formatRole(r),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      )
                    else
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          appTr('Thành viên'),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: active
                            ? AppColors.emeraldSoft
                            : AppColors.surfaceSubtle,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        _status(profile?.accountStatus),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: active
                              ? AppColors.emerald
                              : AppColors.inkSecondary,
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
    );
  }

  // Khối 1: Thông tin phả hệ & nhân khẩu cố định (Read-Only)
  Widget _buildGenealogyImmutableCard(
    BuildContext context,
    ProfileState state,
  ) {
    final p = state.profile;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.goldSoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.shield_outlined,
                  color: AppColors.goldText,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      alignment: WrapAlignment.spaceBetween,
                      children: [
                        Text(
                          appTr('Thông tin trong gia phả'),
                          style: TextStyle(
                            fontFamily: AppTypography.serif,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.ink,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceSubtle,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: AppColors.borderStrong),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.lock_outline,
                                size: 13,
                                color: AppColors.inkMuted,
                              ),
                              SizedBox(width: 4),
                              Text(
                                appTr('Chỉ xem'),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.inkMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      appTr('Thông tin do Trưởng tộc hoặc Trưởng chi quản lý'),
                      style: TextStyle(fontSize: 12, color: AppColors.inkMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Banner giải thích lý do Read-Only
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.goldSoft,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.gold.withAlpha(110)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, size: 18, color: AppColors.goldText),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    appTr(
                      'Để sửa thông tin gia phả, vui lòng liên hệ Trưởng tộc hoặc Trưởng chi.',
                    ),
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.inkSecondary,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          // Grid hiển thị các trường cố định
          LayoutBuilder(
            builder: (context, constraints) {
              final isTwoCol = constraints.maxWidth >= 600;
              final halfWidth = isTwoCol
                  ? (constraints.maxWidth - 16) / 2
                  : constraints.maxWidth;
              return Wrap(
                spacing: 16,
                runSpacing: 14,
                children: [
                  _buildReadOnlyField(
                    label: appTr('Họ và tên'),
                    value: p?.fullName ?? appTr('Chưa cập nhật'),
                    icon: Icons.person_outline,
                    itemWidth: halfWidth,
                  ),
                  _buildReadOnlyField(
                    label: appTr('Ngày sinh'),
                    value: _formatDate(p?.dateOfBirth),
                    icon: Icons.cake_outlined,
                    itemWidth: halfWidth,
                  ),
                  _buildReadOnlyField(
                    label: appTr('Giới tính'),
                    value: _formatGender(p?.gender),
                    icon: Icons.wc_outlined,
                    itemWidth: halfWidth,
                  ),
                  _buildReadOnlyField(
                    label: appTr('Đời thứ (Thế hệ)'),
                    value: p?.generation != null
                        ? appTr('Đời thứ ${p!.generation}')
                        : appTr('Chưa gán'),
                    icon: Icons.account_tree_outlined,
                    itemWidth: halfWidth,
                  ),
                  _buildReadOnlyField(
                    label: appTr('Chi nhánh / Phân chi'),
                    value: p?.branchName ?? appTr('Chưa phân nhánh'),
                    icon: Icons.holiday_village_outlined,
                    itemWidth: constraints.maxWidth,
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildReadOnlyField({
    required String label,
    required String value,
    required IconData icon,
    required double itemWidth,
  }) {
    return SizedBox(
      width: itemWidth,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: AppColors.inkMuted),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(Icons.lock, size: 14, color: AppColors.borderStrong),
          ],
        ),
      ),
    );
  }

  // Khối: Tài khoản thụ hưởng & Cấu hình VietQR của Dòng họ (Chuyển sang phân hệ /clan-info)
  Widget _buildClanBankingCard(BuildContext context, ProfileState state) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.assured_workload_outlined,
                  color: AppColors.primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appTr('Tài Khoản & Thông Tin Dòng Họ'),
                      style: TextStyle(
                        fontFamily: AppTypography.serif,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.ink,
                      ),
                    ),
                    Text(
                      appTr(
                        'Tài khoản thụ hưởng VietQR, định giá hiện vật và hồ sơ gia tộc',
                      ),
                      style: TextStyle(fontSize: 12, color: AppColors.inkMuted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, size: 18, color: AppColors.primary),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    appTr(
                      'Bạn có thể xem tài khoản nhận tiền, mã VietQR và bảng định giá hiện vật trong mục Thông tin dòng họ.',
                    ),
                    style: TextStyle(
                      fontSize: 12.5,
                      color: AppColors.inkSecondary,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerRight,
            child: ElevatedButton.icon(
              onPressed: () => context.push('/clan-info'),
              icon: const Icon(Icons.arrow_forward, size: 18),
              label: Text(
                appTr('Đến Trang Thông Tin Dòng Họ'),
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 12,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Khối 2: Cập nhật thông tin liên lạc (Chỉnh sửa được)
  Widget _buildContactEditableCard(
    BuildContext context,
    ProfileState state,
    ProfileNotifier notifier,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.cardShadow,
      ),
      child: Form(
        key: _contactFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.contact_phone_outlined,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        appTr('Thông Tin Liên Lạc Cá Nhân'),
                        style: TextStyle(
                          fontFamily: AppTypography.serif,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.ink,
                        ),
                      ),
                      Text(
                        appTr(
                          'Thành viên được tự do cập nhật địa chỉ, SĐT và Email',
                        ),
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            // Số điện thoại (bắt buộc, 10 chữ số)
            TextFormField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: appTr('Số điện thoại liên lạc *'),
                hintText: appTr('Ví dụ: 0912345678'),
                prefixIcon: const Icon(
                  Icons.phone_outlined,
                  color: AppColors.primary,
                ),
                filled: true,
                fillColor: AppColors.surfaceSubtle,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.borderStrong),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.borderStrong),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                    color: AppColors.primary,
                    width: 1.5,
                  ),
                ),
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return appTr('Nhập số điện thoại liên lạc.');
                }
                final cleaned = val.trim();
                final phoneRegex = RegExp(r'^0[35789][0-9]{8}$');
                if (!phoneRegex.hasMatch(cleaned)) {
                  return appTr(
                    'Số điện thoại không hợp lệ (cần 10 chữ số, bắt đầu bằng 0)',
                  );
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            // Email (tùy chọn)
            TextFormField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: appTr('Email (không bắt buộc)'),
                hintText: 'thanhvien@dongho.vn',
                prefixIcon: const Icon(
                  Icons.email_outlined,
                  color: AppColors.primary,
                ),
                filled: true,
                fillColor: AppColors.surfaceSubtle,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.borderStrong),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.borderStrong),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                    color: AppColors.primary,
                    width: 1.5,
                  ),
                ),
              ),
              validator: (val) {
                if (val != null && val.trim().isNotEmpty) {
                  final emailRegex = RegExp(
                    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
                  );
                  if (!emailRegex.hasMatch(val.trim())) {
                    return appTr('Định dạng email không hợp lệ');
                  }
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            // Địa chỉ thường trú (tùy chọn)
            TextFormField(
              controller: _addressController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: appTr('Địa chỉ thường trú (không bắt buộc)'),
                hintText: appTr(
                  'Số nhà, ngõ/xóm, xã/phường, quận/huyện, tỉnh/thành phố...',
                ),
                prefixIcon: const Padding(
                  padding: EdgeInsets.only(bottom: 24),
                  child: Icon(
                    Icons.location_on_outlined,
                    color: AppColors.primary,
                  ),
                ),
                filled: true,
                fillColor: AppColors.surfaceSubtle,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.borderStrong),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.borderStrong),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                    color: AppColors.primary,
                    width: 1.5,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            // Nút Lưu thông tin liên lạc
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: state.isUpdatingContact
                    ? null
                    : () async {
                        if (_contactFormKey.currentState?.validate() ?? false) {
                          await notifier.updateContactProfile(
                            phoneNumber: _phoneController.text.trim(),
                            email: _emailController.text.trim().isEmpty
                                ? null
                                : _emailController.text.trim(),
                            address: _addressController.text.trim().isEmpty
                                ? null
                                : _addressController.text.trim(),
                          );
                        }
                      },
                icon: state.isUpdatingContact
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_outlined, size: 18),
                label: Text(
                  state.isUpdatingContact
                      ? appTr('Đang lưu...')
                      : appTr('Lưu Thông Tin Liên Lạc'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Khối 3: Đổi mật khẩu tài khoản (Tự phục vụ)
  Widget _buildPasswordChangeCard(
    BuildContext context,
    ProfileState state,
    ProfileNotifier notifier,
  ) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.cardShadow,
      ),
      child: Form(
        key: _passwordFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.emeraldSoft,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.password_rounded,
                    color: AppColors.emerald,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        appTr('Đổi Mật Khẩu Đăng Nhập'),
                        style: TextStyle(
                          fontFamily: AppTypography.serif,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.ink,
                        ),
                      ),
                      Text(
                        appTr('Tự phục vụ bảo mật tài khoản cá nhân'),
                        style: TextStyle(
                          fontSize: 12,
                          color: AppColors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            // Mật khẩu hiện tại
            TextFormField(
              controller: _currentPasswordController,
              obscureText: _obscureCurrentPassword,
              decoration: InputDecoration(
                labelText: appTr('Mật khẩu hiện tại *'),
                hintText: appTr('Nhập mật khẩu bạn đang dùng'),
                prefixIcon: const Icon(
                  Icons.lock_open_outlined,
                  color: AppColors.inkMuted,
                ),
                suffixIcon: IconButton(
                  tooltip: _obscureCurrentPassword
                      ? appTr('Hiện mật khẩu')
                      : appTr('Ẩn mật khẩu'),
                  icon: Icon(
                    _obscureCurrentPassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: AppColors.inkMuted,
                    size: 20,
                  ),
                  onPressed: () {
                    setState(() {
                      _obscureCurrentPassword = !_obscureCurrentPassword;
                    });
                  },
                ),
                filled: true,
                fillColor: AppColors.surfaceSubtle,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.borderStrong),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.borderStrong),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                    color: AppColors.primary,
                    width: 1.5,
                  ),
                ),
              ),
              validator: (val) {
                if (val == null || val.isEmpty) {
                  return appTr('Vui lòng nhập mật khẩu hiện tại');
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            // Mật khẩu mới
            TextFormField(
              controller: _newPasswordController,
              obscureText: _obscureNewPassword,
              decoration: InputDecoration(
                labelText: appTr('Mật khẩu mới * (Tối thiểu 6 ký tự)'),
                hintText: appTr('Nhập mật khẩu mới an toàn'),
                prefixIcon: const Icon(
                  Icons.lock_outline,
                  color: AppColors.inkMuted,
                ),
                suffixIcon: IconButton(
                  tooltip: _obscureNewPassword
                      ? appTr('Hiện mật khẩu')
                      : appTr('Ẩn mật khẩu'),
                  icon: Icon(
                    _obscureNewPassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: AppColors.inkMuted,
                    size: 20,
                  ),
                  onPressed: () {
                    setState(() {
                      _obscureNewPassword = !_obscureNewPassword;
                    });
                  },
                ),
                filled: true,
                fillColor: AppColors.surfaceSubtle,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.borderStrong),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.borderStrong),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                    color: AppColors.primary,
                    width: 1.5,
                  ),
                ),
              ),
              validator: (val) {
                if (val == null || val.isEmpty) {
                  return appTr('Vui lòng nhập mật khẩu mới');
                }
                if (val.length < 6) {
                  return appTr('Mật khẩu mới phải có ít nhất 6 ký tự');
                }
                if (val == _currentPasswordController.text) {
                  return appTr(
                    'Mật khẩu mới không được trùng với mật khẩu hiện tại',
                  );
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            // Xác nhận mật khẩu mới
            TextFormField(
              controller: _confirmPasswordController,
              obscureText: _obscureConfirmPassword,
              decoration: InputDecoration(
                labelText: appTr('Nhập lại mật khẩu mới *'),
                hintText: appTr('Nhập lại chính xác mật khẩu mới'),
                prefixIcon: const Icon(
                  Icons.check_circle_outline,
                  color: AppColors.inkMuted,
                ),
                suffixIcon: IconButton(
                  tooltip: _obscureConfirmPassword
                      ? appTr('Hiện mật khẩu')
                      : appTr('Ẩn mật khẩu'),
                  icon: Icon(
                    _obscureConfirmPassword
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: AppColors.inkMuted,
                    size: 20,
                  ),
                  onPressed: () {
                    setState(() {
                      _obscureConfirmPassword = !_obscureConfirmPassword;
                    });
                  },
                ),
                filled: true,
                fillColor: AppColors.surfaceSubtle,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.borderStrong),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.borderStrong),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(
                    color: AppColors.primary,
                    width: 1.5,
                  ),
                ),
              ),
              validator: (val) {
                if (val == null || val.isEmpty) {
                  return appTr('Vui lòng xác nhận lại mật khẩu mới');
                }
                if (val != _newPasswordController.text) {
                  return appTr('Mật khẩu xác nhận không khớp với mật khẩu mới');
                }
                return null;
              },
            ),
            const SizedBox(height: 20),
            // Nút Xác nhận đổi mật khẩu
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: state.isChangingPassword
                    ? null
                    : () async {
                        if (_passwordFormKey.currentState?.validate() ??
                            false) {
                          final success = await notifier.changePassword(
                            currentPassword: _currentPasswordController.text,
                            newPassword: _newPasswordController.text,
                            confirmPassword: _confirmPasswordController.text,
                          );
                          if (success) {
                            _currentPasswordController.clear();
                            _newPasswordController.clear();
                            _confirmPasswordController.clear();
                          }
                        }
                      },
                icon: state.isChangingPassword
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.vpn_key_outlined, size: 18),
                label: Text(
                  state.isChangingPassword
                      ? appTr('Đang xử lý...')
                      : appTr('Cập Nhật Mật Khẩu'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.sidebarBg,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 12,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  elevation: 1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
