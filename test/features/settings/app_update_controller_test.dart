import 'dart:io';

import 'package:fenmark/core/config/app_config.dart';
import 'package:fenmark/core/di/providers.dart';
import 'package:fenmark/core/storage/app_database.dart';
import 'package:fenmark/core/update/app_installer.dart';
import 'package:fenmark/core/update/app_update_service.dart';
import 'package:fenmark/core/update/app_version.dart';
import 'package:fenmark/features/settings/application/app_update_controller.dart';
import 'package:fenmark/features/settings/data/settings_store.dart';
import 'package:fenmark/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import '../../support/update_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);

  late AppDatabase database;
  late Directory tempDir;
  late FakeUpdateService service;
  late FakeAppInstaller installer;
  late ProviderContainer container;

  setUp(() async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    L10n.use(const Locale('zh'));
    database = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    tempDir = await Directory.systemTemp.createTemp('fenmark_update_');
    service = FakeUpdateService();
    installer = FakeAppInstaller();
    container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        appVersionProvider.overrideWith(
          (ref) async => const AppVersion(version: '0.1.0', buildNumber: '5'),
        ),
        appUpdateServiceProvider.overrideWithValue(service),
        appInstallerProvider.overrideWithValue(installer),
        updateDownloadDirectoryProvider.overrideWith((ref) async => tempDir),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await database.close();
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
    debugDefaultTargetPlatformOverride = null;
    L10n.use(const Locale('zh'));
  });

  SettingsStore store() => SettingsStore(database);
  AppUpdateController controller() =>
      container.read(appUpdateControllerProvider.notifier);
  AppUpdateState state() => container.read(appUpdateControllerProvider);

  Future<void> waitFor(bool Function() condition) async {
    for (var i = 0; i < 80 && !condition(); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    expect(condition(), isTrue);
  }

  test('自动检查：发现更新、记录检查时间', () async {
    await controller().autoCheck();
    final current = state();
    expect(current.phase, AppUpdatePhase.available);
    expect(current.manifest?.version, '0.2.0');
    expect(current.apk?.abi, 'arm64-v8a');
    expect(service.fetchCalls, 1);
    expect(
      await store().readInt(SettingsStore.lastUpdateCheckAtKey),
      isNotNull,
    );
  });

  test('自动检查：24 小时冷却内不请求，关闭开关后不请求', () async {
    final s = store();
    await s.writeInt(
      SettingsStore.lastUpdateCheckAtKey,
      DateTime.now().millisecondsSinceEpoch - 1000,
    );
    await controller().autoCheck();
    expect(service.fetchCalls, 0);
    expect(state().phase, AppUpdatePhase.idle);

    await s.writeInt(
      SettingsStore.lastUpdateCheckAtKey,
      DateTime.now().millisecondsSinceEpoch - 25 * 3600 * 1000,
    );
    await s.writeBool(SettingsStore.autoUpdateCheckKey, false);
    await controller().autoCheck();
    expect(service.fetchCalls, 0);
  });

  test('自动检查失败静默并记录时间，手动检查明确报错', () async {
    service.fetchError = const UpdateCheckException('offline');
    await controller().autoCheck();
    expect(state().phase, AppUpdatePhase.idle);
    expect(state().error, isNull);
    expect(
      await store().readInt(SettingsStore.lastUpdateCheckAtKey),
      isNotNull,
    );

    await controller().checkNow();
    expect(state().phase, AppUpdatePhase.failed);
    expect(state().error, L10n.current.settingsUpdateCheckFailed);
  });

  test('跳过此版本只抑制自动检查，手动检查仍提示', () async {
    await store().writeString(SettingsStore.skippedUpdateVersionKey, '0.2.0');
    await controller().autoCheck();
    expect(service.fetchCalls, 1);
    expect(state().phase, AppUpdatePhase.idle);

    await controller().checkNow();
    expect(state().phase, AppUpdatePhase.available);
    await controller().skipCurrentVersion();
    expect(state().phase, AppUpdatePhase.upToDate);
    expect(
      await store().readString(SettingsStore.skippedUpdateVersionKey),
      '0.2.0',
    );

    await store().writeInt(
      SettingsStore.lastUpdateCheckAtKey,
      DateTime.now().millisecondsSinceEpoch - 25 * 3600 * 1000,
    );
    await controller().autoCheck();
    expect(state().phase, AppUpdatePhase.idle);
  });

  test('手动检查：已是最新版本，或当前设备无匹配 ABI', () async {
    service.manifest = testManifest(version: '0.1.0');
    await controller().checkNow();
    expect(state().phase, AppUpdatePhase.upToDate);

    service.manifest = testManifest();
    installer.abis = const <String>[];
    await controller().checkNow();
    expect(state().phase, AppUpdatePhase.failed);
    expect(state().error, L10n.current.settingsUpdateNoCompatibleApk);

    await controller().autoCheck();
    // autoCheck 只允许 idle/upToDate；当前 failed 不触发，保持失败态。
    expect(state().phase, AppUpdatePhase.failed);
    expect(service.fetchCalls, 2);
  });

  test('下载成功 → 权限引导 → 原生复核并唤起安装器', () async {
    await controller().checkNow();
    expect(state().phase, AppUpdatePhase.available);
    final manifest = state().manifest!;
    final apk = state().apk!;

    await controller().download();
    final downloaded = state();
    expect(downloaded.phase, AppUpdatePhase.readyToInstall);
    expect(downloaded.progress, 1);
    expect(downloaded.apkPath, isNotNull);
    expect(service.downloadCalls, 1);
    expect(service.lastTargetPath, endsWith(apk.name));
    expect(service.lastCancelToken?.isCancelled, isFalse);
    expect(File(downloaded.apkPath!).existsSync(), isTrue);

    installer.allowed = false;
    expect(await controller().install(), isFalse);
    expect(installer.openSettingsCalls, 1);
    expect(installer.installCalls, 0);
    expect(state().phase, AppUpdatePhase.permissionRequired);

    installer.allowed = true;
    expect(await controller().install(), isTrue);
    expect(installer.installCalls, 1);
    expect(installer.lastPath, downloaded.apkPath);
    expect(installer.lastSha256, apk.sha256);
    expect(installer.lastPackage, AppConfig.androidPackageName);
    expect(installer.lastVersion, manifest.version);
    expect(state().phase, AppUpdatePhase.readyToInstall);
  });

  test('下载取消回到可下载状态，CancelToken 被取消', () async {
    await controller().checkNow();
    service.holdDownload = true;
    final future = controller().download();
    await waitFor(() => service.downloadCalls == 1);
    expect(state().phase, AppUpdatePhase.downloading);
    controller().cancelDownload();
    expect(state().phase, AppUpdatePhase.available);
    await future;
    expect(service.lastCancelToken?.isCancelled, isTrue);
    expect(state().phase, AppUpdatePhase.available);
  });

  test('下载失败/校验失败保留重试能力，重试成功', () async {
    await controller().checkNow();
    service.downloadError = const UpdateDownloadException('network');
    await controller().download();
    expect(state().phase, AppUpdatePhase.failed);
    expect(state().apk, isNotNull);
    expect(state().error, L10n.current.settingsUpdateDownloadFailed);

    service.downloadError = const UpdateChecksumException();
    await controller().download();
    expect(state().phase, AppUpdatePhase.failed);
    expect(state().error, L10n.current.settingsUpdateChecksumFailed);

    service.downloadError = null;
    await controller().download();
    expect(state().phase, AppUpdatePhase.readyToInstall);
    expect(service.downloadCalls, 3);
  });

  test('安装异常映射为可读错误', () async {
    await controller().checkNow();
    await controller().download();
    installer.installError = const AppInstallException('SIGNATURE_MISMATCH');
    expect(await controller().install(), isFalse);
    expect(state().phase, AppUpdatePhase.failed);
    expect(state().error, L10n.current.settingsUpdateSignatureFailed);
  });

  test('非 Android：不自动检查，手动检查提示平台限制', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await controller().autoCheck();
    expect(service.fetchCalls, 0);
    await controller().checkNow();
    expect(state().phase, AppUpdatePhase.failed);
    expect(state().error, L10n.current.settingsUpdatePlatformHint);
  });

  test('自动检查开关默认开启，切换后持久化', () async {
    expect(await container.read(autoUpdateCheckProvider.future), isTrue);
    await container.read(autoUpdateCheckProvider.notifier).setEnabled(false);
    expect(container.read(autoUpdateCheckProvider).valueOrNull, isFalse);
    expect(
      await store().readBool(
        SettingsStore.autoUpdateCheckKey,
        defaultValue: true,
      ),
      isFalse,
    );
  });
}
