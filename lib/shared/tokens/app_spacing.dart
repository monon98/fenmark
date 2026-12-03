/// 间距 Token（`docs/ui-design-spec.md` §2.2）。
///
/// 业务代码必须使用以下常量，禁止出现魔法数字间距。
abstract final class AppSpacing {
  /// 4 — 图标与文本微间距。
  static const double xs = 4;

  /// 8 — 组件内间距。
  static const double sm = 8;

  /// 12 — 卡片内间距。
  static const double md = 12;

  /// 16 — 页面边距。
  static const double lg = 16;

  /// 24 — 区块间距。
  static const double xl = 24;

  /// 32 — 大区块间距。
  static const double xxl = 32;

  /// 40 — 页面顶部 / 底部留白。
  static const double xxxl = 40;

  /// 页面统一水平内边距。
  static const double page = lg;

  /// 列表项最小可点击高度（Material 规范 48）。
  static const double tapTarget = 48;

  /// 底部导航栏高度。
  static const double navBar = 64;
}
