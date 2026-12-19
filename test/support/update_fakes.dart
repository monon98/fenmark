import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:fenmark/core/update/app_installer.dart';
import 'package:fenmark/core/update/app_update_service.dart';
import 'package:fenmark/core/update/update_manifest.dart';
import 'package:fenmark/features/settings/application/app_update_controller.dart';

class FakeUpdatePrefs implements AppUpdatePrefs {
  bool autoCheck = true;
  int? lastCheckedAt;
  String? skipped;

  @override
  Future<bool> autoCheckEnabled() async => autoCheck;

  @override
  Future<void> setAutoCheckEnabled(bool value) async => autoCheck = value;

  @override
  Future<int?> lastCheckAt() async => lastCheckedAt;

  @override
  Future<void> setLastCheckAt(int milliseconds) async =>
      lastCheckedAt = milliseconds;

  @override
  Future<String?> skippedVersion() async => skipped;

  @override
  Future<void> setSkippedVersion(String version) async => skipped = version;
}

UpdateManifest testManifest({
  String version = '0.2.0',
  String notes = '• 修复若干问题\n• 优化使用体验',
  List<String> abis = const <String>['arm64-v8a', 'armeabi-v7a', 'x86_64'],
}) {
  final tag = 'v$version';
  return UpdateManifest(
    schemaVersion: 1,
    version: version,
    tag: tag,
    build: 12,
    publishedAt: '2026-12-18T00:00:00.000Z',
    notes: notes,
    releaseUrl: 'https://github.com/monon98/fenmark/releases/tag/$tag',
    apks: [
      for (final abi in abis)
        UpdateApk(
          abi: abi,
          name: 'Fenmark_${version}_app-$abi-release.apk',
          url:
              'https://github.com/monon98/fenmark/releases/download/'
              '$tag/Fenmark_${version}_app-$abi-release.apk',
          size: 8 * 1024 * 1024,
          sha256: 'a' * 64,
        ),
    ],
  );
}

class FakeUpdateService implements AppUpdateService {
  UpdateManifest? manifest;
  Object? fetchError;
  Object? downloadError;
  bool holdDownload = false;
  int fetchCalls = 0;
  int downloadCalls = 0;
  UpdateApk? lastApk;
  String? lastTargetPath;
  CancelToken? lastCancelToken;

  @override
  Future<UpdateManifest> fetchManifest() async {
    fetchCalls++;
    final error = fetchError;
    if (error != null) throw error;
    return manifest ?? testManifest();
  }

  @override
  Future<File> downloadApk({
    required UpdateApk apk,
    required String targetPath,
    required CancelToken cancelToken,
    void Function(int received, int total)? onProgress,
  }) async {
    downloadCalls++;
    lastApk = apk;
    lastTargetPath = targetPath;
    lastCancelToken = cancelToken;
    if (holdDownload) {
      final done = Completer<void>();
      cancelToken.whenCancel.then((_) {
        if (!done.isCompleted) done.complete();
      });
      await done.future;
      throw const UpdateCancelledException();
    }
    onProgress?.call(apk.size ~/ 2, apk.size);
    final error = downloadError;
    if (error != null) throw error;
    final file = File(targetPath);
    file.parent.createSync(recursive: true);
    file.writeAsStringSync('fake-apk');
    onProgress?.call(apk.size, apk.size);
    return file;
  }
}

class FakeAppInstaller implements AppInstaller {
  List<String> abis = const <String>['arm64-v8a'];
  bool allowed = true;
  bool openSettingsResult = true;
  bool launchResult = true;
  Object? installError;
  int openSettingsCalls = 0;
  int installCalls = 0;
  String? lastPath;
  String? lastSha256;
  String? lastPackage;
  String? lastVersion;

  @override
  Future<List<String>> supportedAbis() async => abis;

  @override
  Future<bool> canRequestPackageInstalls() async => allowed;

  @override
  Future<bool> openInstallPermissionSettings() async {
    openSettingsCalls++;
    return openSettingsResult;
  }

  @override
  Future<bool> verifyAndInstall({
    required String apkPath,
    required String expectedSha256,
    required String expectedPackage,
    required String expectedVersion,
  }) async {
    installCalls++;
    lastPath = apkPath;
    lastSha256 = expectedSha256;
    lastPackage = expectedPackage;
    lastVersion = expectedVersion;
    final error = installError;
    if (error != null) throw error;
    return launchResult;
  }
}
