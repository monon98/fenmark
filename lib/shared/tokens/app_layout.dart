/// 布局尺寸 Token（`docs/ui-design-spec.md` §2.1）。
///
/// 业务代码使用以下常量，禁止散落魔法宽度。
abstract final class AppLayout {
  /// 宽屏（平板 / 桌面 / Web）下页面内容区的最大宽度；
  /// 超宽视口下内容居中、两侧留白（资讯页、资讯详情等长文页面）。
  static const double maxContentWidth = 720;

  /// 顶栏（`AppBar` / `TabAppBar`）统一高度。比 Material 默认 56 更紧凑，
  /// 缩短页面标题与下方标签/内容之间的视觉间距。
  static const double appBarHeight = 44;

  /// 页面顶部 `TabBar` 高度（资讯频道等），与紧凑顶栏同一节奏。
  static const double tabBarHeight = 44;
}
