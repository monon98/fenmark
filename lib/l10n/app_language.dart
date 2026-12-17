import 'dart:ui';

/// 应用语言：跟随系统 / 简体中文 / English。
enum AppLanguage {
  system('system'),
  zh('zh'),
  en('en');

  const AppLanguage(this.code);

  final String code;

  /// 把持久化值解析为枚举；未知值回退到跟随系统。
  static AppLanguage parse(String? raw) => switch (raw) {
    'zh' => AppLanguage.zh,
    'en' => AppLanguage.en,
    _ => AppLanguage.system,
  };

  /// 把当前语言解析成实际 Locale（不支持的系统语言回退到简体中文）。
  Locale resolve(Locale device) => switch (this) {
    AppLanguage.zh => const Locale('zh'),
    AppLanguage.en => const Locale('en'),
    AppLanguage.system =>
      device.languageCode == 'en' ? const Locale('en') : const Locale('zh'),
  };
}
