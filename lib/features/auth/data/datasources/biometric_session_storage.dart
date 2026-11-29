import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class BiometricSessionStorage {
  static const _key = 'refresh_token';
  static const _enabled = 'enabled';
  static const _settings = FlutterSecureStorage(
    aOptions: AndroidOptions(
      storageNamespace: 'familyfund_biometrics_settings',
    ),
    iOptions: IOSOptions(accountName: 'familyfund_biometrics_settings'),
  );
  static const _protected = FlutterSecureStorage(
    aOptions: AndroidOptions.biometric(
      storageNamespace: 'familyfund_biometrics',
      enforceBiometrics: true,
      requireBiometricsPerOperation: true,
      biometricType: AndroidBiometricType.strongBiometricOnly,
      biometricPromptTitle: 'Đăng nhập FamilyFund',
      biometricPromptNegativeButton: 'Hủy',
    ),
    iOptions: IOSOptions(
      accountName: 'familyfund_biometrics',
      accessibility: KeychainAccessibility.passcode,
      accessControlFlags: [AccessControlFlag.biometryCurrentSet],
    ),
  );

  bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<bool> isEnabled() async {
    if (!isSupported) return false;
    try {
      return await _settings.read(key: _enabled) == 'true';
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> enable(String refreshToken) async {
    if (!isSupported || refreshToken.isEmpty) return;
    await _protected.write(key: _key, value: refreshToken);
    await _settings.write(key: _enabled, value: 'true');
  }

  Future<String?> unlock() async {
    if (!await isEnabled()) return null;
    return _protected.read(key: _key);
  }

  Future<void> forget() async {
    if (!await isEnabled()) return;
    await _settings.delete(key: _enabled);
    try {
      await _protected.delete(key: _key);
    } catch (_) {
      // Without the opt-in marker, the app cannot reuse a stored credential.
    }
  }
}

final biometricSessionStorageProvider = Provider<BiometricSessionStorage>(
  (ref) => BiometricSessionStorage(),
);

final biometricSignInEnabledProvider = FutureProvider.autoDispose<bool>(
  (ref) => ref.watch(biometricSessionStorageProvider).isEnabled(),
  retry: (_, _) => null,
);
