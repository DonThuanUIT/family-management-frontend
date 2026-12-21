import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Lưu trữ bảo mật JWT Access Token trên cả Mobile (Keychain/Keystore) và Web (WebCrypto).
class SecureTokenStorage {
  static const String _accessTokenKey = 'familyfund_access_token';
  static const String _refreshTokenKey = 'familyfund_refresh_token';
  static const String _activeClanIdKey = 'familyfund_active_clan_id';

  final FlutterSecureStorage _storage;
  final void Function()? onSessionChanged;
  String? _memoryAccessToken;
  String? _memoryRefreshToken;
  bool _persistTokens = true;

  SecureTokenStorage(this._storage, {this.onSessionChanged});

  Future<void> saveAccessToken(String token) async {
    _persistTokens = true;
    _memoryAccessToken = null;
    await _storage.write(key: _accessTokenKey, value: token);
    onSessionChanged?.call();
  }

  Future<String?> getAccessToken() async {
    return _memoryAccessToken ?? await _storage.read(key: _accessTokenKey);
  }

  void saveMemoryAccessToken(String token) {
    _persistTokens = false;
    _memoryAccessToken = token;
    onSessionChanged?.call();
  }

  Future<void> saveRefreshToken(String token) async {
    _memoryRefreshToken = null;
    await _storage.write(key: _refreshTokenKey, value: token);
  }

  void saveMemoryRefreshToken(String token) {
    _memoryRefreshToken = token;
  }

  Future<String?> getRefreshToken() async {
    return _memoryRefreshToken ?? await _storage.read(key: _refreshTokenKey);
  }

  /// Updates tokens after a 401 refresh without incrementing [privateSessionRevisionProvider],
  /// so in-flight screens for the same user are not unexpectedly rebuilt/cleared.
  Future<void> saveRefreshedTokens({
    required String accessToken,
    String? refreshToken,
  }) async {
    if (_persistTokens) {
      _memoryAccessToken = null;
      await _storage.write(key: _accessTokenKey, value: accessToken);
      if (refreshToken != null && refreshToken.trim().isNotEmpty) {
        _memoryRefreshToken = null;
        await _storage.write(key: _refreshTokenKey, value: refreshToken);
      }
    } else {
      _memoryAccessToken = accessToken;
      if (refreshToken != null && refreshToken.trim().isNotEmpty) {
        _memoryRefreshToken = refreshToken;
      }
    }
  }

  Future<void> saveActiveClanId(String clanId) async {
    await _storage.write(key: _activeClanIdKey, value: clanId);
    onSessionChanged?.call();
  }

  Future<String?> getActiveClanId() async {
    return _storage.read(key: _activeClanIdKey);
  }

  Future<void> clearActiveClanId() async {
    await _storage.delete(key: _activeClanIdKey);
    onSessionChanged?.call();
  }

  Future<void> clearAll() async {
    _memoryAccessToken = null;
    _memoryRefreshToken = null;
    _persistTokens = true;
    await _storage.deleteAll();
    onSessionChanged?.call();
  }
}

final secureTokenStorageProvider = Provider<SecureTokenStorage>((ref) {
  const storage = FlutterSecureStorage();
  return SecureTokenStorage(
    storage,
    onSessionChanged: () {
      ref.read(privateSessionRevisionProvider.notifier).advance();
    },
  );
});

/// Invalidates private content when credentials or the active clan change.
class PrivateSessionRevision extends Notifier<int> {
  @override
  int build() => 0;
  void advance() => state++;
}

final privateSessionRevisionProvider =
    NotifierProvider<PrivateSessionRevision, int>(PrivateSessionRevision.new);

/// Signals [AuthNotifier] when a token refresh fails or no refresh token is available after 401.
class SessionExpirySignal extends Notifier<int> {
  @override
  int build() => 0;
  void notifyExpired() => state++;
}

final sessionExpirySignalProvider = NotifierProvider<SessionExpirySignal, int>(
  SessionExpirySignal.new,
);
