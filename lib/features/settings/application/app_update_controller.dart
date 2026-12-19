import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/config/app_config.dart';
import '../../../core/update/app_installer.dart';
import '../../../core/update/app_update_service.dart';
import '../../../core/update/app_version.dart';
import '../../../core/update/update_manifest.dart';
import '../../../l10n/l10n.dart';
import '../data/settings_store.dart';
import 'settings_providers.dart';

/// 应用内更新首期只启用 Android；其他平台只展示运行时版本。
bool get supportsInAppUpdate =>
    !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

const Duration updateCheckCooldown = Duration(hours: 24);

enum AppUpdatePhase {
  idle,
  checking,
  upToDate,
  available,
  downloading,
  verifying,
  readyToInstall,
  permissionRequired,
  failed,
}

class AppUpdateState {
  const AppUpdateState({
    this.phase = AppUpdatePhase.idle,
    this.manifest,
    this.apk,
    this.progress = 0,
    this.receivedBytes = 0,
    this.totalBytes = 0,
    this.apkPath,
    this.error,
  });

  final AppUpdatePhase phase;
  final UpdateManifest? manifest;
  final UpdateApk? apk;
  final double progress;
  final int receivedBytes;
  final int totalBytes;
  final String? apkPath;
  final String? error;

  bool get isBusy =>
      phase == AppUpdatePhase.checking ||
      phase == AppUpdatePhase.downloading ||
      phase == AppUpdatePhase.verifying;
}

final appUpdateServiceProvider = Provider<AppUpdateService>(
  (ref) => DioAppUpdateService(),
);

final appInstallerProvider = Provider<AppInstaller>(
  (ref) => const AndroidAppInstaller(),
);

/// 更新相关设置的读写抽象：生产走 app_settings，测试可注入内存实现。
abstract class AppUpdatePrefs {
  Future<bool> autoCheckEnabled();
  Future<void> setAutoCheckEnabled(bool value);
  Future<int?> lastCheckAt();
  Future<void> setLastCheckAt(int milliseconds);
  Future<String?> skippedVersion();
  Future<void> setSkippedVersion(String version);
}

class SettingsAppUpdatePrefs implements AppUpdatePrefs {
  const SettingsAppUpdatePrefs(this._store);

  final SettingsStore _store;

  @override
  Future<bool> autoCheckEnabled() =>
      _store.readBool(SettingsStore.autoUpdateCheckKey, defaultValue: true);

  @override
  Future<void> setAutoCheckEnabled(bool value) =>
      _store.writeBool(SettingsStore.autoUpdateCheckKey, value);

  @override
  Future<int?> lastCheckAt() =>
      _store.readInt(SettingsStore.lastUpdateCheckAtKey);

  @override
  Future<void> setLastCheckAt(int milliseconds) =>
      _store.writeInt(SettingsStore.lastUpdateCheckAtKey, milliseconds);

  @override
  Future<String?> skippedVersion() =>
      _store.readString(SettingsStore.skippedUpdateVersionKey);

  @override
  Future<void> setSkippedVersion(String version) =>
      _store.writeString(SettingsStore.skippedUpdateVersionKey, version);
}

final updatePrefsProvider = Provider<AppUpdatePrefs>((ref) {
  return SettingsAppUpdatePrefs(ref.watch(settingsStoreProvider));
});

/// 下载目录固定为缓存区 `update_apks`，与 FileProvider 的 cache-path 对应。
final updateDownloadDirectoryProvider = FutureProvider<Directory>((ref) async {
  final base = await getTemporaryDirectory();
  final dir = Directory(p.join(base.path, 'update_apks'));
  await dir.create(recursive: true);
  return dir;
});

final appUpdateControllerProvider =
    NotifierProvider<AppUpdateController, AppUpdateState>(
      AppUpdateController.new,
    );

class AppUpdateController extends Notifier<AppUpdateState> {
  CancelToken? _cancelToken;

  @override
  AppUpdateState build() {
    ref.onDispose(() {
      _cancelToken?.cancel('disposed');
      _cancelToken = null;
    });
    return const AppUpdateState();
  }

  /// 启动后 3 秒调用：受开关、24 小时冷却与「跳过此版本」约束；失败静默。
  Future<void> autoCheck() async {
    if (!supportsInAppUpdate) return;
    if (state.phase != AppUpdatePhase.idle &&
        state.phase != AppUpdatePhase.upToDate) {
      return;
    }
    final prefs = ref.read(updatePrefsProvider);
    final enabled = await prefs.autoCheckEnabled();
    if (!enabled) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    final last = await prefs.lastCheckAt();
    if (last != null) {
      final elapsed = now - last;
      if (elapsed >= 0 && elapsed < updateCheckCooldown.inMilliseconds) {
        return;
      }
    }
    await _check(auto: true);
  }

  /// 设置页手动检查：绕过开关、冷却与跳过版本，但受当前任务状态约束。
  Future<void> checkNow() async {
    if (!supportsInAppUpdate) {
      state = AppUpdateState(
        phase: AppUpdatePhase.failed,
        error: L10n.current.settingsUpdatePlatformHint,
      );
      return;
    }
    if (state.phase == AppUpdatePhase.checking ||
        state.phase == AppUpdatePhase.downloading ||
        state.phase == AppUpdatePhase.verifying ||
        state.phase == AppUpdatePhase.available ||
        state.phase == AppUpdatePhase.readyToInstall ||
        state.phase == AppUpdatePhase.permissionRequired ||
        (state.phase == AppUpdatePhase.failed && state.apk != null)) {
      return;
    }
    await _check(auto: false);
  }

  Future<void> _check({required bool auto}) async {
    final prefs = ref.read(updatePrefsProvider);
    final checkedAt = DateTime.now().millisecondsSinceEpoch;
    state = const AppUpdateState(phase: AppUpdatePhase.checking);
    try {
      final current = await ref.read(appVersionProvider.future);
      final manifest = await ref.read(appUpdateServiceProvider).fetchManifest();
      final skipped = await prefs.skippedVersion();
      if (compareAppVersions(manifest.version, current.version) <= 0) {
        state = const AppUpdateState(phase: AppUpdatePhase.upToDate);
        return;
      }
      if (auto && skipped == manifest.version) {
        state = const AppUpdateState();
        return;
      }
      final abis = await ref.read(appInstallerProvider).supportedAbis();
      final apk = manifest.selectApk(abis);
      if (apk == null) {
        state = auto
            ? const AppUpdateState()
            : AppUpdateState(
                phase: AppUpdatePhase.failed,
                error: L10n.current.settingsUpdateNoCompatibleApk,
              );
        return;
      }
      state = AppUpdateState(
        phase: AppUpdatePhase.available,
        manifest: manifest,
        apk: apk,
      );
    } on Object {
      state = auto
          ? const AppUpdateState()
          : AppUpdateState(
              phase: AppUpdatePhase.failed,
              error: L10n.current.settingsUpdateCheckFailed,
            );
    } finally {
      try {
        await prefs.setLastCheckAt(checkedAt);
      } on Object {
        // 记录失败不影响本次检查结果。
      }
    }
  }

  /// 跳过当前版本：只约束自动检查，手动检查仍可提示。
  Future<void> skipCurrentVersion() async {
    final manifest = state.manifest;
    if (manifest == null) return;
    await ref.read(updatePrefsProvider).setSkippedVersion(manifest.version);
    state = const AppUpdateState(phase: AppUpdatePhase.upToDate);
  }

  /// 前台下载 APK 并校验 SHA-256；进度只通过状态向外暴露。
  Future<void> download() async {
    final current = state;
    final manifest = current.manifest;
    final apk = current.apk;
    if (manifest == null || apk == null) return;
    if (current.phase != AppUpdatePhase.available &&
        current.phase != AppUpdatePhase.failed) {
      return;
    }
    if (_cancelToken != null) return;
    final token = CancelToken();
    _cancelToken = token;
    AppUpdateState downloading({required int received}) => AppUpdateState(
      phase: AppUpdatePhase.downloading,
      manifest: manifest,
      apk: apk,
      receivedBytes: received,
      totalBytes: apk.size,
      progress: apk.size > 0 ? received / apk.size : 0,
    );

    state = downloading(received: 0);
    try {
      final dir = await ref.read(updateDownloadDirectoryProvider.future);
      final targetPath = p.join(dir.path, apk.name);
      final file = await ref
          .read(appUpdateServiceProvider)
          .downloadApk(
            apk: apk,
            targetPath: targetPath,
            cancelToken: token,
            onProgress: (received, _) {
              if (identical(_cancelToken, token)) {
                state = downloading(received: received);
              }
            },
          );
      if (!identical(_cancelToken, token)) return;
      state = AppUpdateState(
        phase: AppUpdatePhase.readyToInstall,
        manifest: manifest,
        apk: apk,
        apkPath: file.path,
        progress: 1,
        receivedBytes: apk.size,
        totalBytes: apk.size,
      );
    } on UpdateCancelledException {
      if (identical(_cancelToken, token)) {
        state = AppUpdateState(
          phase: AppUpdatePhase.available,
          manifest: manifest,
          apk: apk,
        );
      }
    } on UpdateChecksumException {
      if (identical(_cancelToken, token)) {
        state = AppUpdateState(
          phase: AppUpdatePhase.failed,
          manifest: manifest,
          apk: apk,
          error: L10n.current.settingsUpdateChecksumFailed,
        );
      }
    } on UpdateDownloadException {
      if (identical(_cancelToken, token)) {
        state = AppUpdateState(
          phase: AppUpdatePhase.failed,
          manifest: manifest,
          apk: apk,
          error: L10n.current.settingsUpdateDownloadFailed,
        );
      }
    } on Object {
      if (identical(_cancelToken, token)) {
        state = AppUpdateState(
          phase: AppUpdatePhase.failed,
          manifest: manifest,
          apk: apk,
          error: L10n.current.settingsUpdateDownloadFailed,
        );
      }
    } finally {
      if (identical(_cancelToken, token)) _cancelToken = null;
    }
  }

  void cancelDownload() {
    final token = _cancelToken;
    if (token == null) return;
    _cancelToken = null;
    token.cancel('user');
    final current = state;
    if (current.manifest != null && current.apk != null) {
      state = AppUpdateState(
        phase: AppUpdatePhase.available,
        manifest: current.manifest,
        apk: current.apk,
      );
    }
  }

  /// 校验权限 → 原生复核签名并唤起安装器；返回是否已打开系统安装器。
  Future<bool> install() async {
    final current = state;
    final manifest = current.manifest;
    final apk = current.apk;
    final apkPath = current.apkPath;
    if (manifest == null || apk == null || apkPath == null) return false;
    if (current.phase != AppUpdatePhase.readyToInstall &&
        current.phase != AppUpdatePhase.permissionRequired) {
      return false;
    }
    final installer = ref.read(appInstallerProvider);
    AppUpdateState permissionRequired() => AppUpdateState(
      phase: AppUpdatePhase.permissionRequired,
      manifest: manifest,
      apk: apk,
      apkPath: apkPath,
      progress: 1,
      receivedBytes: apk.size,
      totalBytes: apk.size,
    );
    try {
      final allowed = await installer.canRequestPackageInstalls();
      if (!allowed) {
        await installer.openInstallPermissionSettings();
        state = permissionRequired();
        return false;
      }
      final launched = await installer.verifyAndInstall(
        apkPath: apkPath,
        expectedSha256: apk.sha256,
        expectedPackage: AppConfig.androidPackageName,
        expectedVersion: manifest.version,
      );
      if (!launched) {
        state = permissionRequired();
        return false;
      }
      state = AppUpdateState(
        phase: AppUpdatePhase.readyToInstall,
        manifest: manifest,
        apk: apk,
        apkPath: apkPath,
        progress: 1,
        receivedBytes: apk.size,
        totalBytes: apk.size,
      );
      return true;
    } on AppInstallException catch (error) {
      state = AppUpdateState(
        phase: AppUpdatePhase.failed,
        manifest: manifest,
        apk: apk,
        apkPath: apkPath,
        error: _installError(error),
      );
      return false;
    } on Object {
      state = AppUpdateState(
        phase: AppUpdatePhase.failed,
        manifest: manifest,
        apk: apk,
        apkPath: apkPath,
        error: L10n.current.settingsUpdateInstallFailed,
      );
      return false;
    }
  }

  String _installError(AppInstallException error) {
    final l10n = L10n.current;
    switch (error.code) {
      case 'CHECKSUM_MISMATCH':
        return l10n.settingsUpdateChecksumFailed;
      case 'SIGNATURE_MISMATCH':
        return l10n.settingsUpdateSignatureFailed;
      case 'PACKAGE_INVALID':
      case 'PACKAGE_MISMATCH':
      case 'VERSION_MISMATCH':
        return l10n.settingsUpdatePackageInvalid;
      case 'UNAVAILABLE':
        return l10n.settingsUpdatePlatformHint;
      default:
        return l10n.settingsUpdateInstallFailed;
    }
  }
}

/// 「自动检查更新」开关（`app_settings.auto_update_check`，默认开启）。
class AutoUpdateCheckController extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    return ref.watch(updatePrefsProvider).autoCheckEnabled();
  }

  Future<void> setEnabled(bool value) async {
    final prefs = ref.read(updatePrefsProvider);
    state = AsyncData(value);
    try {
      await prefs.setAutoCheckEnabled(value);
    } on Object {
      state = AsyncData(!value);
      rethrow;
    }
  }
}

final autoUpdateCheckProvider =
    AsyncNotifierProvider<AutoUpdateCheckController, bool>(
      AutoUpdateCheckController.new,
    );
