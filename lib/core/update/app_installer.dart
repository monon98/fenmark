import 'package:flutter/services.dart';

/// 原生安装通道抛出的可映射错误码。
class AppInstallException implements Exception {
  const AppInstallException(this.code, [this.message = '']);

  final String code;
  final String message;

  @override
  String toString() => 'AppInstallException($code): $message';
}

/// Android 原生安装能力；测试可注入 fake。
abstract class AppInstaller {
  Future<List<String>> supportedAbis();

  Future<bool> canRequestPackageInstalls();

  Future<bool> openInstallPermissionSettings();

  /// 校验 SHA-256、包名、版本与签名后唤起系统安装器。
  ///
  /// 返回 true 表示安装器已打开；false 表示缺少未知来源安装权限。
  Future<bool> verifyAndInstall({
    required String apkPath,
    required String expectedSha256,
    required String expectedPackage,
    required String expectedVersion,
  });
}

class AndroidAppInstaller implements AppInstaller {
  const AndroidAppInstaller();

  static const MethodChannel _channel = MethodChannel(
    'com.monon98.fenmark/updater',
  );

  @override
  Future<List<String>> supportedAbis() async {
    try {
      final abis = await _channel.invokeListMethod<String>('getSupportedAbis');
      return abis ?? const <String>[];
    } on Object catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<bool> canRequestPackageInstalls() async {
    try {
      return await _channel.invokeMethod<bool>('canRequestPackageInstalls') ??
          false;
    } on Object catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<bool> openInstallPermissionSettings() async {
    try {
      return await _channel.invokeMethod<bool>(
            'openInstallPermissionSettings',
          ) ??
          false;
    } on Object catch (error) {
      throw _mapError(error);
    }
  }

  @override
  Future<bool> verifyAndInstall({
    required String apkPath,
    required String expectedSha256,
    required String expectedPackage,
    required String expectedVersion,
  }) async {
    try {
      return await _channel.invokeMethod<bool>(
            'verifyAndInstall',
            <String, Object?>{
              'apkPath': apkPath,
              'expectedSha256': expectedSha256,
              'expectedPackage': expectedPackage,
              'expectedVersion': expectedVersion,
            },
          ) ??
          false;
    } on PlatformException catch (error) {
      throw AppInstallException(error.code, error.message ?? '');
    } on MissingPluginException {
      throw const AppInstallException('UNAVAILABLE');
    } on Object catch (error) {
      throw _mapError(error);
    }
  }

  AppInstallException _mapError(Object error) {
    if (error is AppInstallException) return error;
    if (error is PlatformException) {
      return AppInstallException(error.code, error.message ?? '');
    }
    if (error is MissingPluginException) {
      return const AppInstallException('UNAVAILABLE');
    }
    return AppInstallException('INSTALL_FAILED', '$error');
  }
}
