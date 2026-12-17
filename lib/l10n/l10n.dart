import 'package:flutter/widgets.dart';

import 'generated/app_localizations.dart';

export 'generated/app_localizations.dart';

/// 全局本地化入口。
///
/// 为什么不用 `AppLocalizations.of(context)`：大量展示标签位于模型与
/// provider 中，没有 `BuildContext`；统一由应用根在 locale 变化时更新
/// [current]，页面重绘即可拿到新语言。Widget 测试未挂载本地化委托时
/// 默认使用模板语言（中文），避免每个测试单独包一层。
class L10n {
  L10n._();

  static AppLocalizations current = lookupAppLocalizations(const Locale('zh'));

  /// 按应用解析后的 locale 切换全局文案表。
  static void use(Locale locale) {
    current = lookupAppLocalizations(
      locale.languageCode == 'en' ? const Locale('en') : const Locale('zh'),
    );
  }
}
