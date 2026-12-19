import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/app_config.dart';

/// 运行时版本事实：升级判断只比较 `major.minor.patch`，`build` 仅用于展示。
///
/// `AppConfig.appVersion` 是编译期常量（User-Agent 等场景仍在使用）；
/// 设置页与更新检查统一以平台实际安装包为准，避免两处版本漂移。
class AppVersion {
  const AppVersion({required this.version, this.buildNumber = ''});

  final String version;
  final String buildNumber;

  String get label =>
      buildNumber.isEmpty ? version : '$version (build $buildNumber)';
}

final appVersionProvider = FutureProvider<AppVersion>((ref) async {
  // 版本事实来自已安装 APK 的 PackageInfo（通过自家更新通道读取），
  // 避免 package_info_plus 在 AGP 9 内置 Kotlin 下无法构建的问题。
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    try {
      final raw = await const MethodChannel('com.monon98.fenmark/updater')
          .invokeMapMethod<String, Object?>('getAppVersion');
      final version = (raw?['version'] as String? ?? '').trim();
      if (version.isNotEmpty) {
        return AppVersion(
          version: version,
          buildNumber: (raw?['build'] as String? ?? '').trim(),
        );
      }
    } on Object {
      // 测试环境未注册通道时回退到编译期版本。
    }
  }
  return const AppVersion(version: AppConfig.appVersion);
});
