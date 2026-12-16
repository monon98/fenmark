import 'package:flutter/material.dart';

/// 全站排版 Token（`docs/ui-design-spec.md` §2.6）。
///
/// 七级主字号：display / title / section / body / label / caption / micro；
/// 另含组件专属变体：sheetTitle（弹层标题）、sectionLabel（分组小标题）。
/// 颜色由使用处按 `AppPalette` 语义色 `copyWith` 注入；数值统一配 `tabular`。
abstract final class AppTextStyles {
  static const double displaySize = 22;
  static const double titleSize = 18;
  static const double sheetTitleSize = 18;
  static const double sectionSize = 16;
  static const double sectionLabelSize = 14;
  static const double bodySize = 14;
  static const double labelSize = 13;
  static const double captionSize = 12;
  static const double microSize = 11;

  /// 详情页主数值（价格、净值）：22 / w700。
  static const TextStyle display = TextStyle(
    fontSize: displaySize,
    fontWeight: FontWeight.w700,
  );

  /// 页面卡片主标题：18 / w700。
  static const TextStyle title = TextStyle(
    fontSize: titleSize,
    fontWeight: FontWeight.w700,
  );

  /// 底部弹层标题（`AppSheetTitle`）：18 / w600。
  static const TextStyle sheetTitle = TextStyle(
    fontSize: sheetTitleSize,
    fontWeight: FontWeight.w600,
  );

  /// 区块标题（`SectionCard.title`）：16 / w600。
  static const TextStyle section = TextStyle(
    fontSize: sectionSize,
    fontWeight: FontWeight.w600,
  );

  /// 分组小标题（`SectionLabel`）：14 / w600。
  static const TextStyle sectionLabel = TextStyle(
    fontSize: sectionLabelSize,
    fontWeight: FontWeight.w600,
  );

  /// 正文、列表值：14 / w400。
  static const TextStyle body = TextStyle(
    fontSize: bodySize,
    fontWeight: FontWeight.w400,
  );

  /// 信息行标签、选项字段名：13 / w400。
  static const TextStyle label = TextStyle(
    fontSize: labelSize,
    fontWeight: FontWeight.w400,
  );

  /// 辅助说明、日期：12 / w400。
  static const TextStyle caption = TextStyle(
    fontSize: captionSize,
    fontWeight: FontWeight.w400,
  );

  /// 图表标注、胶囊角标：11 / w500。
  static const TextStyle micro = TextStyle(
    fontSize: microSize,
    fontWeight: FontWeight.w500,
  );
}
