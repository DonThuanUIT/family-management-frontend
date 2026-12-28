import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/security/rbac_models.dart';
import '../../../../core/storage/secure_token_storage.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/datasources/biometric_session_storage.dart';
import '../../data/datasources/profile_remote_datasource.dart';
import '../../data/models/auth_models.dart';
import '../../data/models/profile_models.dart';

import '../../../../core/l10n/app_translator.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthState {
  final AuthStatus status;
  final String? errorMessage;
  final AuthTokenResponseDto? user;

  const AuthState({required this.status, this.errorMessage, this.user});

  bool get isAuthenticated => status == AuthStatus.authenticated;
  bool get isLoading => status == AuthStatus.loading;

  AuthState copyWith({
    AuthStatus? status,
    String? errorMessage,
    AuthTokenResponseDto? user,
  }) {
    return AuthState(
      status: status ?? this.status,
      errorMessage: errorMessage,
      user: user ?? this.user,
    );
  }
}

class AuthNotifier extends Notifier<AuthState> {
  bool _isRestoringSession = false;

  @override
  AuthState build() {
    ref.listen<int>(sessionExpirySignalProvider, (prev, next) {
      if (next > 0 && prev != next) {
        handleSessionExpired();
      }
    });
    return const AuthState(status: AuthStatus.initial);
  }

  void handleSessionExpired() {
    if (state.status == AuthStatus.unauthenticated) return;
    ref.invalidate(dualRbacSessionProvider);
    state = AuthState(
      status: AuthStatus.unauthenticated,
      errorMessage: appTr(
        'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.',
      ),
    );
  }

  AuthTokenResponseDto _userFromProfile(String token, UserProfileDto profile) {
    return AuthTokenResponseDto(
      accessToken: token,
      refreshToken: '',
      tokenType: 'Bearer',
      expiresIn: 0,
      accountId: profile.accountId,
      phoneNumber: profile.phoneNumber,
      email: profile.email,
      fullName: profile.fullName ?? '',
      clanId: profile.clanId,
      clanName: profile.clanName,
      memberId: profile.memberId,
      roles: profile.roles,
    );
  }

  /// Tự động khôi phục phiên đăng nhập khi người dùng F5 trình duyệt hoặc truy cập
  /// trực tiếp vào route đã bảo vệ mà không đi qua màn hình Splash.
  Future<void> restoreSessionIfStored() async {
    if (state.status != AuthStatus.initial || _isRestoringSession) return;
    _isRestoringSession = true;
    try {
      String? token;
      try {
        token = await ref.read(secureTokenStorageProvider).getAccessToken();
      } catch (_) {
        return;
      }
      if (token == null || token.isEmpty) {
        return;
      }

      state = const AuthState(status: AuthStatus.loading);
      try {
        final profile = await ref
            .read(profileRemoteDataSourceProvider)
            .getMyProfile();
        _setLoggedInUser(_userFromProfile(token, profile), profile);
      } catch (_) {
        await ref.read(secureTokenStorageProvider).clearAll();
        ref.invalidate(dualRbacSessionProvider);
        if (state.status != AuthStatus.unauthenticated) {
          state = const AuthState(status: AuthStatus.unauthenticated);
        }
      }
    } finally {
      _isRestoringSession = false;
    }
  }

  Future<bool> checkAuthStatus() async {
    final storage = ref.read(secureTokenStorageProvider);
    String? token;
    try {
      token = await storage.getAccessToken();
    } catch (_) {
      token = null;
    }
    if (token != null && token.isNotEmpty) {
      try {
        final profile = await ref
            .read(profileRemoteDataSourceProvider)
            .getMyProfile();
        _setLoggedInUser(_userFromProfile(token, profile), profile);
        return true;
      } catch (_) {
        // Keep the token so a temporary connection failure can be retried.
      }
    }
    ref.invalidate(dualRbacSessionProvider);
    state = const AuthState(status: AuthStatus.unauthenticated);
    return false;
  }

  Future<void> login(
    String loginIdentifier,
    String password, {
    bool enableBiometrics = false,
    bool persistSession = true,
  }) async {
    state = state.copyWith(status: AuthStatus.loading, errorMessage: null);
    try {
      final dataSource = ref.read(authRemoteDataSourceProvider);
      final response = await dataSource.login(
        LoginRequestDto(loginIdentifier: loginIdentifier, password: password),
      );

      final biometrics = ref.read(biometricSessionStorageProvider);
      await biometrics.forget();
      final shouldEnable = enableBiometrics && biometrics.isSupported;
      if (shouldEnable) {
        try {
          await biometrics.enable(response.refreshToken);
        } catch (_) {
          // Keep the password session usable if enrollment is cancelled or unsupported.
        }
      }
      await _startSession(
        response,
        persistAccess: persistSession && !shouldEnable,
      );
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
      rethrow;
    }
  }

  Future<void> loginWithBiometrics() async {
    state = const AuthState(status: AuthStatus.loading);
    try {
      final token = await ref.read(biometricSessionStorageProvider).unlock();
      if (token == null || token.isEmpty) {
        throw Exception(
          appTr('Hãy đăng nhập bằng mật khẩu để bật lại sinh trắc học.'),
        );
      }
      final response = await ref
          .read(authRemoteDataSourceProvider)
          .refreshSession(token);
      await _startSession(response, persistAccess: false);
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: appTr(
          'Không thể đăng nhập bằng sinh trắc học. Hãy thử lại hoặc dùng mật khẩu.',
        ),
      );
      rethrow;
    }
  }

  Future<void> _startSession(
    AuthTokenResponseDto response, {
    required bool persistAccess,
  }) async {
    final storage = ref.read(secureTokenStorageProvider);
    await storage.clearAll();
    if (persistAccess) {
      await storage.saveAccessToken(response.accessToken);
      if (response.refreshToken.trim().isNotEmpty) {
        await storage.saveRefreshToken(response.refreshToken);
      }
    } else {
      storage.saveMemoryAccessToken(response.accessToken);
      if (response.refreshToken.trim().isNotEmpty) {
        storage.saveMemoryRefreshToken(response.refreshToken);
      }
    }
    if (response.clanId != null)
      await storage.saveActiveClanId(response.clanId!);

    UserProfileDto? profile;
    try {
      profile = await ref.read(profileRemoteDataSourceProvider).getMyProfile();
    } catch (_) {
      // The authenticated response still supplies the identity and roles.
    }
    _setLoggedInUser(response, profile);
  }

  void _setLoggedInUser(AuthTokenResponseDto user, UserProfileDto? profile) {
    final resolvedClanName =
        (user.clanName?.trim().isNotEmpty == true
                ? user.clanName
                : profile?.clanName)
            ?.trim() ??
        '';
    final effectiveUser =
        (resolvedClanName.isNotEmpty && user.clanName != resolvedClanName)
        ? user.copyWith(clanName: resolvedClanName)
        : user;
    ref.read(dualRbacSessionProvider.notifier).state = DualRbacSession(
      accountId: effectiveUser.accountId,
      memberId: effectiveUser.memberId ?? '',
      fullName: effectiveUser.fullName,
      branchName: profile?.branchName ?? '',
      clanName: resolvedClanName,
      managedBranchId: profile?.branchId,
      globalRoles: effectiveUser.roles.map(SystemRole.fromCode).toSet(),
    );
    state = AuthState(status: AuthStatus.authenticated, user: effectiveUser);
  }

  void updateClanName(String clanName) {
    final trimmed = clanName.trim();
    if (trimmed.isEmpty) return;
    final currentUser = state.user;
    if (currentUser != null) {
      state = state.copyWith(user: currentUser.copyWith(clanName: trimmed));
    }
    final rbacNotifier = ref.read(dualRbacSessionProvider.notifier);
    rbacNotifier.state = rbacNotifier.state.copyWith(clanName: trimmed);
  }

  Future<void> registerCreator(RegisterCreatorRequestDto request) async {
    state = state.copyWith(status: AuthStatus.loading, errorMessage: null);
    try {
      final dataSource = ref.read(authRemoteDataSourceProvider);
      await dataSource.registerCreator(request);

      // Auto login right after registration
      await login(request.phoneNumber, request.password);
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
      rethrow;
    }
  }

  Future<void> logout() async {
    try {
      await ref.read(authRemoteDataSourceProvider).logout();
    } catch (_) {
      // Best-effort server revocation; always clear local credentials below.
    }
    state = const AuthState(status: AuthStatus.unauthenticated);
    ref.invalidate(dualRbacSessionProvider);
    final storage = ref.read(secureTokenStorageProvider);
    await ref.read(biometricSessionStorageProvider).forget();
    await storage.clearAll();
  }
}

final authStateProvider = NotifierProvider<AuthNotifier, AuthState>(
  AuthNotifier.new,
);
