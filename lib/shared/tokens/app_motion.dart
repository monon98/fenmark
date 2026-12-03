import 'package:flutter/animation.dart';

/// 动效 Token（`docs/ui-design-spec.md` §2.4）。
///
/// 只允许使用下列时长与曲线；禁止 bounce / elastic 曲线。
abstract final class AppMotion {
  /// 120ms — 按钮/图标反馈。
  static const Duration short = Duration(milliseconds: 120);

  /// 200ms — 页面与主题切换、Tap 反馈。
  static const Duration standard = Duration(milliseconds: 200);

  /// 280ms — 卡片展开、底部弹层。
  static const Duration mid = Duration(milliseconds: 280);

  /// 400ms — 图表切换动画。
  static const Duration long = Duration(milliseconds: 400);

  /// 列表项进入（错峰动画的基础步长）。
  static const Duration stagger = Duration(milliseconds: 40);

  /// 标准曲线（Android Material 标准缓动）。
  static const Curve curveStandard = Curves.easeInOutCubic;

  /// 进入曲线。
  static const Curve curveEnter = Curves.easeOutCubic;

  /// 退出曲线。
  static const Curve curveExit = Curves.easeInCubic;
}
