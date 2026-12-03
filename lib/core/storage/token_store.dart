import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config/app_config.dart';

/// API Token 的安全存储封装（`docs/settings-page-api-token.md`）。
///
/// - Key 名固定 [storageKey]，不写入 SQLite / shared_preferences / 日志。
/// - Web 端 `flutter_secure_storage` 降级为加密 localStorage，仍需提示用户风险。
class TokenStore {
  TokenStore({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(encryptedSharedPreferences: true),
          );

  static const String storageKey = 'hithink_api_key';

  final FlutterSecureStorage _storage;

  Future<String?> read() async {
    final value = await _storage.read(key: storageKey);
    if (value == null || value.isEmpty) {
      return null;
    }
    return value;
  }

  Future<void> write(String token) =>
      _storage.write(key: storageKey, value: token);

  Future<void> clear() => _storage.delete(key: storageKey);

  Future<bool> hasToken() async => (await read()) != null;

  /// 掩码展示（仅保留末 4 位），用于设置页回显。
  static String mask(String token) {
    if (token.length <= 4) {
      return '****';
    }
    return '${'*' * (token.length - 4)}${token.substring(token.length - 4)}';
  }

  /// 开发期兜底：`--dart-define=HITHINK_API_KEY=...`，仅 debug 生效。
  static String? devFallback() {
    const key = AppConfig.devApiKey;
    return key.isEmpty ? null : key;
  }
}
