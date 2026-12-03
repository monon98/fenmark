import 'package:flutter/widgets.dart';

import 'app_palette.dart';

/// 阴影 Token（`docs/ui-design-spec.md` §2.5）。
///
/// 阴影颜色取自 [AppPalette]，避免业务代码手写 `BoxShadow` 常量。
abstract final class AppShadow {
  /// 轻量卡片。
  static List<BoxShadow> card(AppPalette palette) => <BoxShadow>[
    BoxShadow(
      color: palette.shadowSm,
      blurRadius: 8,
      offset: const Offset(0, 2),
    ),
  ];

  /// 浮层（FAB、悬浮卡片）。
  static List<BoxShadow> floating(AppPalette palette) => <BoxShadow>[
    BoxShadow(
      color: palette.shadowMd,
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
  ];

  /// 弹窗 / 底部弹层。
  static List<BoxShadow> dialog(AppPalette palette) => <BoxShadow>[
    BoxShadow(
      color: palette.shadowLg,
      blurRadius: 28,
      offset: const Offset(0, 12),
    ),
  ];
}
