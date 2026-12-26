import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/config/env_config.dart';
import '../../../../core/security/rbac_models.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/heritage_bronze_drum_background.dart';
import '../../../invitation/presentation/widgets/position_link_quick_claim_card.dart';
import '../../data/datasources/biometric_session_storage.dart';
import '../providers/auth_state_provider.dart';
import '../widgets/auth_editorial_panel.dart';

import '../../../../core/l10n/app_translator.dart';

class LoginScreen extends ConsumerStatefulWidget {
  final String? initialInviteCode;
  final int initialTabIndex;

  const LoginScreen({
    super.key,
    this.initialInviteCode,
    this.initialTabIndex = 1,
  });

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _identifierController;
  late final TextEditingController _passwordController;
  bool _obscurePassword = true;
  bool _rememberMe = true;
  bool _enableBiometrics = false;
  late int _selectedTab;
  late final Dio _healthDio;
  Timer? _healthPollTimer;
  Timer? _healthElapsedTimer;
  DateTime? _healthWaitStartedAt;
  Duration _healthWaitElapsed = Duration.zero;
  bool _backendReady = false;
  bool _healthCheckInProgress = false;

  static const String _rememberedIdentifierKey =
      'familyfund_remembered_identifier';

  @override
  void initState() {
    super.initState();
    // Nếu có mã mời truyền vào thì mặc định mở tab "Gia Nhập Bằng Mã Mời" (index 0)
    _selectedTab = (widget.initialInviteCode?.isNotEmpty == true)
        ? 0
        : widget.initialTabIndex;

    _identifierController = TextEditingController();
    _passwordController = TextEditingController();
    _healthDio = Dio(
      BaseOptions(
        baseUrl: EnvConfig.apiBaseUrl,
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 8),
        headers: const {'Accept': 'application/json'},
      ),
    );
    final isWidgetTest = WidgetsBinding.instance.runtimeType
        .toString()
        .contains('TestWidgetsFlutterBinding');
    if (isWidgetTest) {
      _backendReady = true;
    } else {
      _healthWaitStartedAt = DateTime.now();
      unawaited(_checkBackendHealth());
      _healthPollTimer = Timer.periodic(
        const Duration(seconds: 10),
        (_) => unawaited(_checkBackendHealth()),
      );
      _healthElapsedTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted && !_backendReady) {
          setState(() {
            _healthWaitElapsed = DateTime.now().difference(
              _healthWaitStartedAt!,
            );
          });
        }
      });
    }
    _loadRememberedIdentifier();
  }

  Future<void> _checkBackendHealth() async {
    if (_backendReady || _healthCheckInProgress) return;
    _healthCheckInProgress = true;
    try {
      final response = await _healthDio.get('health');
      if (response.statusCode == 200 &&
          response.data is Map &&
          response.data['status'] == 'UP' &&
          mounted) {
        setState(() => _backendReady = true);
        _healthPollTimer?.cancel();
        _healthElapsedTimer?.cancel();
      }
    } catch (_) {
      // A sleeping or still-starting Render service is expected to time out.
      // Keep polling and show the elapsed wait in the login form.
    } finally {
      _healthCheckInProgress = false;
    }
  }

  String get _healthWaitLabel {
    final seconds = _healthWaitElapsed.inSeconds;
    final minutes = seconds ~/ 60;
    final remainingSeconds = seconds % 60;
    if (minutes == 0) return '${seconds}s';
    return '${minutes}m ${remainingSeconds.toString().padLeft(2, '0')}s';
  }

  Future<void> _loadRememberedIdentifier() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_rememberedIdentifierKey);
      if (mounted &&
          saved != null &&
          saved.isNotEmpty &&
          _identifierController.text.isEmpty) {
        setState(() => _identifierController.text = saved);
      }
    } catch (_) {
      // Ignore storage read errors in headless widget tests.
    }
  }

  Future<void> _syncRememberedIdentifier(String identifier) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_rememberMe && identifier.isNotEmpty) {
        await prefs.setString(_rememberedIdentifierKey, identifier);
      } else {
        await prefs.remove(_rememberedIdentifierKey);
      }
    } catch (_) {
      // Ignore storage write errors in headless widget tests.
    }
  }

  @override
  void dispose() {
    _healthPollTimer?.cancel();
    _healthElapsedTimer?.cancel();
    _healthDio.close(force: true);
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitLogin() async {
    if (!_formKey.currentState!.validate()) return;

    final cleanIdentifier = _identifierController.text.trim();
    try {
      await ref
          .read(authStateProvider.notifier)
          .login(
            cleanIdentifier,
            _passwordController.text.trim(),
            enableBiometrics: _enableBiometrics,
            persistSession: _rememberMe,
          );
      unawaited(_syncRememberedIdentifier(cleanIdentifier));
      if (!mounted) return;
      final biometricsEnabled =
          !_enableBiometrics ||
          await ref.read(biometricSessionStorageProvider).isEnabled();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              biometricsEnabled
                  ? appTr('Đăng nhập thành công vào dòng họ!')
                  : appTr(
                      'Đã đăng nhập. Thiết bị chưa bật được sinh trắc học.',
                    ),
            ),
            backgroundColor: AppColors.emerald,
            duration: const Duration(seconds: 2),
          ),
        );
        final session = ref.read(dualRbacSessionProvider);
        context.go(
          session.isAdmin && session.memberId.trim().isEmpty
              ? '/admin/dashboard'
              : '/home',
        );
      }
    } catch (_) {
      // Error is stored in authStateProvider and displayed on UI
    }
  }

  Future<void> _submitBiometrics() async {
    try {
      await ref.read(authStateProvider.notifier).loginWithBiometrics();
      if (mounted) {
        final session = ref.read(dualRbacSessionProvider);
        context.go(
          session.isAdmin && session.memberId.trim().isEmpty
              ? '/admin/dashboard'
              : '/home',
        );
      }
    } catch (_) {
      // Auth state shows the error and password login remains available.
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final isDesktop = MediaQuery.of(context).size.width >= 900;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: AppColors.primary),
          tooltip: Navigator.of(context).canPop()
              ? appTr('Quay lại')
              : appTr('Về trang chào mừng & đăng ký'),
          onPressed: () {
            if (Navigator.of(context).canPop()) {
              context.pop();
            } else {
              context.go('/welcome');
            }
          },
        ),
        actions: [
          TextButton.icon(
            onPressed: () => context.push('/welcome'),
            icon: const Icon(
              Icons.app_registration,
              size: 18,
              color: AppColors.primary,
            ),
            label: Text(
              appTr('Đăng Ký'),
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
                fontSize: 13.5,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: HeritageBronzeDrumBackground(
        opacity: isDesktop ? 0.20 : 0.18,
        alignment: Alignment.center,
        desktopMaxSize: 1380.0,
        useMaxDimension: isDesktop,
        offset: Offset.zero,
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: isDesktop ? 32 : 20,
                vertical: 16,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: isDesktop ? 1040 : 480),
                child: isDesktop
                    ? _buildDesktopLayout(context, authState)
                    : _buildMobileLayout(context, authState),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Layout chia 2 cột chuẩn Sơn Mài & Hoàng Kim trên Desktop
  Widget _buildDesktopLayout(BuildContext context, dynamic authState) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.84),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.elevatedShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Cột trái: Giới thiệu triết lý gia tộc & lời răn Trưởng tộc
            const Expanded(flex: 5, child: AuthEditorialPanel()),
            // Cột phải: Form tương tác 2 tab (Mã Mời vs Đăng Nhập)
            Expanded(
              flex: 6,
              child: Padding(
                padding: const EdgeInsets.all(36),
                child: _buildInteractionCard(context, authState),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Layout dạng thẻ đơn trên Mobile kèm dải tiêu đề Sơn Mài & Hoàng Kim
  Widget _buildMobileLayout(BuildContext context, dynamic authState) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            decoration: const BoxDecoration(gradient: AppColors.heroGradient),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.black.withAlpha(45),
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: AppColors.goldBright.withAlpha(150),
                    ),
                  ),
                  child: const Icon(
                    Icons.account_balance,
                    color: AppColors.goldBright,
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
                        runSpacing: 2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'FamilyFund',
                              maxLines: 1,
                              style: TextStyle(
                                fontFamily: AppTypography.serif,
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          Text(
                            appTr('GIA PHẢ & QUỸ DÒNG HỌ'),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: AppTypography.sans,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8,
                              color: AppColors.goldBright,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        appTr(
                          'Gìn giữ cội nguồn • Minh bạch tài chính gia tộc',
                        ),
                        style: TextStyle(
                          fontFamily: AppTypography.sans,
                          fontSize: 11.5,
                          color: AppColors.goldSoft,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: _buildInteractionCard(context, authState),
          ),
        ],
      ),
    );
  }

  /// Card tương tác có Segmented Tab chuyển đổi giữa US-19 và Đăng Nhập
  Widget _buildInteractionCard(BuildContext context, dynamic authState) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Header
        Text(
          appTr('Chào mừng con cháu'),
          style: TextStyle(
            fontFamily: AppTypography.serif,
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: AppColors.ink,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          appTr('Nhập mã mời để vào vị trí phả hệ hoặc đăng nhập tài khoản'),
          style: TextStyle(fontSize: 13.5, color: AppColors.inkSecondary),
        ),
        const SizedBox(height: 20),

        // Segmented Tab Bar
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: AppColors.surfaceSubtle,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () {
                    setState(() {
                      _selectedTab = 0;
                    });
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _selectedTab == 0
                          ? AppColors.surface
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: _selectedTab == 0
                          ? AppShadows.cardShadow
                          : null,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.vpn_key_outlined,
                            size: 16,
                            color: _selectedTab == 0
                                ? AppColors.primary
                                : AppColors.inkSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            appTr('Gia Nhập Bằng Mã Mời'),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: _selectedTab == 0
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              color: _selectedTab == 0
                                  ? AppColors.primary
                                  : AppColors.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: InkWell(
                  onTap: () {
                    setState(() {
                      _selectedTab = 1;
                    });
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _selectedTab == 1
                          ? AppColors.surface
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: _selectedTab == 1
                          ? AppShadows.cardShadow
                          : null,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.lock_outline,
                            size: 16,
                            color: _selectedTab == 1
                                ? AppColors.primary
                                : AppColors.inkSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            appTr('Đăng Nhập Mật Khẩu'),
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: _selectedTab == 1
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              color: _selectedTab == 1
                                  ? AppColors.primary
                                  : AppColors.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // Nội dung từng Tab
        if (_selectedTab == 0)
          PositionLinkQuickClaimCard(initialCode: widget.initialInviteCode)
        else
          _buildLoginForm(context, authState),

        const SizedBox(height: 24),

        // Footer Navigation Options
        _buildFooterOptions(context),
      ],
    );
  }

  /// Checks whether the API has finished waking up.
  Widget _buildBackendStatus() {
    final color = _backendReady ? AppColors.emerald : AppColors.primary;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        border: Border.all(color: color.withValues(alpha: 0.2)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_backendReady)
            const Icon(
              Icons.check_circle_outline,
              size: 18,
              color: AppColors.emerald,
            )
          else
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              _backendReady
                  ? appTr('Máy chủ đã sẵn sàng')
                  : appTr(
                      'Đang đánh thức máy chủ… Đã chờ $_healthWaitLabel. Trên gói miễn phí có thể mất vài phút.',
                    ),
              style: TextStyle(
                color: color,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Form đăng nhập mật khẩu truyền thống
  Widget _buildLoginForm(BuildContext context, dynamic authState) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            appTr('Đăng Nhập Gia Tộc'),
            style: TextStyle(
              fontFamily: AppTypography.serif,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            appTr('Truy cập phả hệ & sổ quỹ dòng họ của bạn'),
            style: TextStyle(fontSize: 12.5, color: AppColors.inkSecondary),
          ),
          const SizedBox(height: 12),
          _buildBackendStatus(),
          const SizedBox(height: 16),

          // Error Message Banner
          if (authState.errorMessage != null) ...[
            _buildErrorBanner(context, authState.errorMessage!),
            const SizedBox(height: 14),
          ],

          // Input 1: SĐT hoặc Email
          Text(
            appTr('Số điện thoại hoặc Email *'),
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _identifierController,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
              isDense: true,
              hintText: appTr('VD: 0901234567 hoặc email@domain.com'),
              prefixIcon: const Icon(
                Icons.phone_android_outlined,
                size: 18,
                color: AppColors.primary,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return appTr('Vui lòng nhập số điện thoại hoặc email');
              }
              return null;
            },
          ),
          const SizedBox(height: 14),

          // Input 2: Mật khẩu
          Text(
            appTr('Mật khẩu *'),
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 13,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            decoration: InputDecoration(
              isDense: true,
              hintText: appTr('Nhập mật khẩu tài khoản'),
              prefixIcon: const Icon(
                Icons.lock_outline,
                size: 18,
                color: AppColors.primary,
              ),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 18,
                  color: AppColors.inkMuted,
                ),
                onPressed: () {
                  setState(() {
                    _obscurePassword = !_obscurePassword;
                  });
                },
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return appTr('Vui lòng nhập mật khẩu');
              }
              return null;
            },
          ),
          const SizedBox(height: 8),

          // Remember Me & Forgot Password
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Checkbox(
                    value: _rememberMe,
                    activeColor: AppColors.primary,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                    onChanged: (val) {
                      setState(() {
                        _rememberMe = val ?? true;
                      });
                    },
                  ),
                  const SizedBox(width: 4),
                  Text(
                    appTr('Ghi nhớ'),
                    style: TextStyle(fontSize: 12.5, color: AppColors.ink),
                  ),
                ],
              ),
              GestureDetector(
                onTap: () => context.push('/forgot-password'),
                child: Text(
                  appTr('Quên mật khẩu?'),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Submit Button
          ElevatedButton(
            onPressed: authState.isLoading || !_backendReady
                ? null
                : _submitLogin,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(48),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              elevation: 0,
            ),
            child: authState.isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : !_backendReady
                ? Text(
                    appTr('Đang kết nối máy chủ…'),
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  )
                : Text(
                    appTr('Đăng Nhập Vào Dòng Họ'),
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
          ),
          const SizedBox(height: 12),

          if (ref.watch(biometricSessionStorageProvider).isSupported)
            if (ref.watch(biometricSignInEnabledProvider).value == true)
              OutlinedButton.icon(
                onPressed: authState.isLoading || !_backendReady
                    ? null
                    : _submitBiometrics,
                icon: const Icon(Icons.fingerprint, size: 18),
                label: Text(appTr('Đăng nhập bằng sinh trắc học')),
              )
            else
              Row(
                children: [
                  Checkbox(
                    value: _enableBiometrics,
                    onChanged: authState.isLoading
                        ? null
                        : (value) => setState(
                            () => _enableBiometrics = value ?? false,
                          ),
                    semanticLabel: appTr('Bật sinh trắc học trên thiết bị này'),
                  ),
                  Flexible(
                    child: Text(appTr('Bật sinh trắc học trên thiết bị này')),
                  ),
                ],
              ),
        ],
      ),
    );
  }

  /// Footer links
  Widget _buildFooterOptions(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Divider(
                color: const Color(0xFFD6C8BF).withValues(alpha: 0.8),
              ),
            ),
            Flexible(
              flex: 8,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 10),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    appTr('CHƯA CÓ TÀI KHOẢN GIA TỘC?'),
                    maxLines: 1,
                    softWrap: false,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                      color: AppColors.inkMuted,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Divider(
                color: const Color(0xFFD6C8BF).withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Lựa chọn 1: Đăng ký Khởi lập Dòng họ mới (Dành cho Trưởng Tộc)
        OutlinedButton.icon(
          onPressed: () => context.push('/register-creator'),
          icon: const Icon(
            Icons.account_tree_outlined,
            color: AppColors.primary,
            size: 18,
          ),
          label: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              appTr('Đăng ký tạo dòng họ mới (Trưởng tộc)'),
              style: TextStyle(
                color: AppColors.primary,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
            side: const BorderSide(color: AppColors.primary, width: 1.2),
            backgroundColor: AppColors.primarySoft,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
        const SizedBox(height: 8),

        // Lựa chọn 2: Tham gia bằng Mã Thư Mời (Thành Viên / Con Cháu)
        OutlinedButton.icon(
          onPressed: () => context.push('/invite-code'),
          icon: const Icon(
            Icons.mail_outline,
            color: AppColors.inkSecondary,
            size: 18,
          ),
          label: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              appTr('Gia Nhập Bằng Mã Mời Gia Tộc (Thành Viên)'),
              style: TextStyle(
                color: AppColors.ink,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
            side: const BorderSide(color: AppColors.borderStrong, width: 1.1),
            backgroundColor: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Liên kết quay về trang Chào mừng / Giới thiệu tổng quan
        Center(
          child: TextButton.icon(
            onPressed: () => context.go('/welcome'),
            icon: const Icon(
              Icons.info_outline,
              size: 15,
              color: AppColors.inkMuted,
            ),
            label: Text(
              appTr('Xem trang giới thiệu & hướng dẫn đăng ký'),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.inkMuted,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildErrorBanner(BuildContext context, String rawError) {
    final isPending = rawError.contains('PendingApproval');
    final isDeactivated = rawError.contains('Deactivated');

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isPending
            ? const Color(0xFFFFF8E7)
            : isDeactivated
            ? const Color(0xFFFFF1F1)
            : const Color(0xFFFDE8E8),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isPending ? const Color(0xFFE2AA36) : const Color(0xFFF8B4B4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isPending ? Icons.hourglass_top_rounded : Icons.error_outline,
                color: isPending
                    ? const Color(0xFF8B6B23)
                    : const Color(0xFF9B1C1C),
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isPending
                      ? appTr('Tài khoản đang chờ duyệt')
                      : isDeactivated
                      ? appTr('Tài khoản chưa được kích hoạt')
                      : appTr('Đăng nhập không thành công'),
                  style: TextStyle(
                    color: isPending
                        ? const Color(0xFF8B6B23)
                        : const Color(0xFF9B1C1C),
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            isPending
                ? appTr(
                    'Hồ sơ đề xuất gia nhập dòng họ của bạn đang được Trưởng tộc / Trưởng chi xem xét đối soát.',
                  )
                : isDeactivated
                ? appTr(
                    'Tài khoản đã bị từ chối hoặc tạm khóa. Vui lòng liên hệ Ban quản trị dòng họ để được hỗ trợ.',
                  )
                : rawError,
            style: TextStyle(
              color: isPending
                  ? const Color(0xFF6B584E)
                  : const Color(0xFF9B1C1C),
              fontSize: 12,
            ),
          ),
          if (isPending) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => context.push('/pending-approval'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF7A1518),
                  side: const BorderSide(color: Color(0xFF7A1518)),
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(6),
                  ),
                ),
                child: Text(
                  appTr('Xem quy trình & trạng thái phê duyệt'),
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
