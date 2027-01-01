import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/env_config.dart';
import '../l10n/locale_provider.dart';
import '../storage/secure_token_storage.dart';

/// Interceptor tự động đính kèm JWT Token vào Header `Authorization`,
/// tự động làm mới Access Token khi gặp 401 (coalesced) và đăng xuất khi phiên hết hạn.
class AuthInterceptor extends Interceptor {
  final Dio _dio;
  final SecureTokenStorage _tokenStorage;
  final Dio? refreshDio;
  final Future<void> Function()? onSessionExpired;
  Completer<String?>? _refreshCompleter;

  AuthInterceptor(
    this._dio,
    this._tokenStorage, {
    this.refreshDio,
    this.onSessionExpired,
  });

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    final token = await _tokenStorage.getAccessToken();
    if (token != null && token.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $token';
    }
    final clanId = await _tokenStorage.getActiveClanId();
    if (clanId != null && clanId.isNotEmpty) {
      options.headers['X-Clan-Id'] = clanId;
    }
    options.headers['Accept-Language'] = AppLocaleStore.acceptLanguageHeader;
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final statusCode = err.response?.statusCode;
    final alreadyRetried =
        err.requestOptions.extra['_retriedAfterRefresh'] == true;
    final hasAuthHeader =
        err.requestOptions.headers['Authorization']?.toString().isNotEmpty ==
        true;
    if (statusCode == 403 &&
        hasAuthHeader &&
        err.response?.data is Map &&
        (err.response?.data as Map)['code'] == 'CLAN_SUSPENDED') {
      await _expireSession();
      return handler.next(err);
    }
    if (statusCode != 401 ||
        alreadyRetried ||
        !hasAuthHeader ||
        _isPublicAuthPath(err.requestOptions.path)) {
      return handler.next(err);
    }

    final newAccessToken = await _refreshAccessToken(err.requestOptions);
    if (newAccessToken == null || newAccessToken.trim().isEmpty) {
      return handler.next(err);
    }

    try {
      final retryOptions = err.requestOptions.copyWith(
        headers: Map<String, dynamic>.from(err.requestOptions.headers)
          ..['Authorization'] = 'Bearer $newAccessToken',
        extra: Map<String, dynamic>.from(err.requestOptions.extra)
          ..['_retriedAfterRefresh'] = true,
      );
      final retryResponse = await _dio.fetch<dynamic>(retryOptions);
      return handler.resolve(retryResponse);
    } on DioException catch (retryError) {
      return handler.next(retryError);
    } catch (_) {
      return handler.next(err);
    }
  }

  bool _isPublicAuthPath(String path) {
    final normalized = path.toLowerCase();
    return normalized.contains('auth/login') ||
        normalized.contains('auth/logout') ||
        normalized.contains('auth/refresh-token') ||
        normalized.contains('auth/register-creator') ||
        normalized.contains('auth/password-recovery/');
  }

  Future<String?> _refreshAccessToken(RequestOptions failedOptions) async {
    final existing = _refreshCompleter;
    if (existing != null) {
      return existing.future;
    }

    final completer = Completer<String?>();
    _refreshCompleter = completer;
    try {
      final refreshToken = await _tokenStorage.getRefreshToken();
      if (refreshToken == null || refreshToken.trim().isEmpty) {
        await _expireSession();
        completer.complete(null);
        return null;
      }

      final client =
          refreshDio ??
          Dio(
            BaseOptions(
              baseUrl: failedOptions.baseUrl.isNotEmpty
                  ? failedOptions.baseUrl
                  : _dio.options.baseUrl,
              connectTimeout: _dio.options.connectTimeout,
              receiveTimeout: _dio.options.receiveTimeout,
              headers: {
                'Content-Type': 'application/json',
                'Accept': 'application/json',
                'Accept-Language': AppLocaleStore.acceptLanguageHeader,
              },
            ),
          );
      final clanId = await _tokenStorage.getActiveClanId();
      final response = await client.post<dynamic>(
        'auth/refresh-token',
        data: {'refreshToken': refreshToken},
        options: Options(
          headers: clanId != null && clanId.isNotEmpty
              ? {'X-Clan-Id': clanId}
              : null,
        ),
      );

      final dynamic raw = response.data;
      final Map<String, dynamic>? payload = raw is Map<String, dynamic>
          ? (raw['data'] is Map<String, dynamic>
                ? raw['data'] as Map<String, dynamic>
                : raw)
          : null;
      final newAccessToken = payload?['accessToken'] as String?;
      final newRefreshToken = payload?['refreshToken'] as String?;
      if (newAccessToken == null || newAccessToken.trim().isEmpty) {
        await _expireSession();
        completer.complete(null);
        return null;
      }

      await _tokenStorage.saveRefreshedTokens(
        accessToken: newAccessToken,
        refreshToken: newRefreshToken,
      );
      completer.complete(newAccessToken);
      return newAccessToken;
    } catch (_) {
      await _expireSession();
      completer.complete(null);
      return null;
    } finally {
      if (identical(_refreshCompleter, completer)) {
        _refreshCompleter = null;
      }
    }
  }

  Future<void> _expireSession() async {
    try {
      await _tokenStorage.clearAll();
    } catch (_) {
      // Ignore secure storage wipe failures on session expiration.
    }
    try {
      await onSessionExpired?.call();
    } catch (_) {
      // Ignore callback failures on session expiration.
    }
  }
}

final dioClientProvider = Provider<Dio>((ref) {
  final tokenStorage = ref.watch(secureTokenStorageProvider);

  final dio = Dio(
    BaseOptions(
      baseUrl: EnvConfig.apiBaseUrl,
      connectTimeout: EnvConfig.connectTimeout,
      receiveTimeout: EnvConfig.receiveTimeout,
      headers: const {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ),
  );

  dio.interceptors.add(
    AuthInterceptor(
      dio,
      tokenStorage,
      onSessionExpired: () async {
        ref.read(sessionExpirySignalProvider.notifier).notifyExpired();
      },
    ),
  );
  return dio;
});
