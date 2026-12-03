import 'package:flutter/widgets.dart';

/// 圆角 Token（`docs/ui-design-spec.md` §2.3）。
abstract final class AppRadius {
  /// 8 — 小按钮 / 标签。
  static const double sm = 8;

  /// 12 — 输入框 / 小卡片。
  static const double md = 12;

  /// 16 — 卡片。
  static const double lg = 16;

  /// 20 — 大面板。
  static const double xl = 20;

  /// 胶囊。
  static const double pill = 999;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlAll = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius pillAll = BorderRadius.all(Radius.circular(pill));

  /// 顶部圆角（底部弹层）。
  static const BorderRadius sheetTop = BorderRadius.vertical(
    top: Radius.circular(xl),
  );
}
