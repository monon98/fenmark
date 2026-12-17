import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';

/// 语义调色板（设计 Token）。
///
/// 规则（见 `docs/ui-design-spec.md` §2.1）：
/// - 业务代码禁止出现 `Color(0x...)`、`Colors.xxx`，一切颜色来自本类。
/// - 涨跌色按 **A 股惯例：涨红 / 跌绿**（`docs/ui-design-spec.md` 中的
///   “green=涨”为欧美惯例，已在 `docs/development-plan.md` 中标注为待产品确认的差异项）。
/// - 深浅色通过 `AppPalette.of(context)` 读取，随 `ThemeMode` 自动切换。
/// 可选主题色（品牌色）预设：只换品牌色与其浅色底，涨跌 / 图表语义色不动。
enum AppAccent {
  blue('blue', Color(0xFF1F5EFF)),
  teal('teal', Color(0xFF0E7490)),
  violet('violet', Color(0xFF6D28D9)),
  amber('amber', Color(0xFFB45309)),
  slate('slate', Color(0xFF334155)),
  rose('rose', Color(0xFFBE185D));

  const AppAccent(this.wire, this.seed);

  /// 持久化值（`app_settings.theme_accent`）。
  final String wire;
  final Color seed;

  /// 展示名称（随应用语言切换）。
  String get label => switch (this) {
    AppAccent.blue => L10n.current.sharedAccentBlue,
    AppAccent.teal => L10n.current.sharedAccentTeal,
    AppAccent.violet => L10n.current.sharedAccentViolet,
    AppAccent.amber => L10n.current.sharedAccentAmber,
    AppAccent.slate => L10n.current.sharedAccentSlate,
    AppAccent.rose => L10n.current.sharedAccentRose,
  };

  static AppAccent fromWire(String? raw) {
    for (final value in values) {
      if (value.wire == raw) return value;
    }
    return AppAccent.blue;
  }
}

@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.brand,
    required this.brandSoft,
    required this.bg,
    required this.panel,
    required this.panel2,
    required this.text,
    required this.textSecondary,
    required this.muted,
    required this.line,
    required this.up,
    required this.down,
    required this.flat,
    required this.warning,
    required this.info,
    required this.upText,
    required this.downText,
    required this.warningText,
    required this.infoText,
    required this.danger,
    required this.dangerText,
    required this.chartSeries,
    required this.chartGrid,
    required this.overlay,
    required this.shadowSm,
    required this.shadowMd,
    required this.shadowLg,
  });

  /// 品牌主色（金融蓝）。
  final Color brand;

  /// 品牌主色的浅色底（选中态背景、标签底色）。
  final Color brandSoft;

  /// 页面背景。
  final Color bg;

  /// 卡片 / 面板背景。
  final Color panel;

  /// 次级面板（嵌套卡片、输入框底）。
  final Color panel2;

  /// 主文本。
  final Color text;

  /// 次文本（说明、副标题）。
  final Color textSecondary;

  /// 弱化文本（占位、时间戳）。
  final Color muted;

  /// 分割线 / 描边。
  final Color line;

  /// 上涨（A 股：红）。
  final Color up;

  /// 下跌（A 股：绿）。
  final Color down;

  /// 平盘。
  final Color flat;

  /// 警告（风险提示、汇率口径）。
  final Color warning;

  /// 信息（跳转、说明）。
  final Color info;

  /// 危险/错误（失败提示、危险操作），与涨跌色独立。
  final Color danger;

  /// 语义色的「文字」变体：对比度按 WCAG AA（浅色底 ≥ 4.5:1）取值，
  /// 用于数字、文案与图标；[up]/[down]/[warning]/[info] 保留给填充、描边与图表。
  final Color upText;
  final Color downText;
  final Color warningText;
  final Color infoText;
  final Color dangerText;

  /// 图表多序列配色（趋势图基准线等），与品牌蓝、涨跌红绿明显区分。
  final List<Color> chartSeries;

  /// 图表网格线：相对 panel / bg ≥ 1.5:1，浅色与暗色都清晰可辨且不抢主序列。
  final Color chartGrid;

  /// 模态遮罩。
  final Color overlay;

  final Color shadowSm;
  final Color shadowMd;
  final Color shadowLg;

  /// 国际配色（绿涨红跌）：只交换涨跌语义色，平盘/品牌色不动。
  AppPalette get invertedRiseFall => copyWith(up: down, down: up);

  /// 依据涨跌值返回语义色：>0 红、<0 绿、=0 平。
  Color riseFall(double? change) {
    if (change == null || change == 0) {
      return flat;
    }
    return change > 0 ? up : down;
  }

  /// [riseFall] 的文字版本：数字 / 文案取 AA 达标的深色。
  Color riseFallText(double? change) {
    if (change == null || change == 0) {
      return flat;
    }
    return change > 0 ? upText : downText;
  }

  static const AppPalette light = AppPalette(
    brand: Color(0xFF1F5EFF),
    brandSoft: Color(0xFFF1F4FF),
    bg: Color(0xFFF5F7FA),
    panel: Color(0xFFFFFFFF),
    panel2: Color(0xFFF0F3F8),
    text: Color(0xFF12161F),
    textSecondary: Color(0xFF4A5364),
    muted: Color(0xFF5F6979),
    line: Color(0xFFE3E8F0),
    up: Color(0xFFE23A3A),
    down: Color(0xFF12A96B),
    flat: Color(0xFF6B7688),
    warning: Color(0xFFB86F00),
    info: Color(0xFF2A7BDE),
    upText: Color(0xFFD23636),
    downText: Color(0xFF0E8252),
    warningText: Color(0xFFA26200),
    infoText: Color(0xFF2771CC),
    danger: Color(0xFFD32F2F),
    dangerText: Color(0xFFC62828),
    chartSeries: [
      Color(0xFF7C5CFF), // 紫
      Color(0xFF0E9F9F), // 青
      Color(0xFFD97706), // 橙
      Color(0xFFDB2777), // 玫红
    ],
    chartGrid: Color(0xFFC0C8D5),
    overlay: Color(0x66000000),
    shadowSm: Color(0x14000000),
    shadowMd: Color(0x1F000000),
    shadowLg: Color(0x33000000),
  );

  static const AppPalette dark = AppPalette(
    brand: Color(0xFF6E9BFF),
    brandSoft: Color(0xFF1B2740),
    bg: Color(0xFF0B0E14),
    panel: Color(0xFF141922),
    panel2: Color(0xFF1B2230),
    text: Color(0xFFEDF1F7),
    textSecondary: Color(0xFFAEB8C8),
    muted: Color(0xFF838EA0),
    line: Color(0xFF242C3A),
    up: Color(0xFFFF5D5D),
    down: Color(0xFF29C08A),
    flat: Color(0xFF97A1B1),
    warning: Color(0xFFFFB020),
    info: Color(0xFF5EA0FF),
    upText: Color(0xFFFF5D5D),
    downText: Color(0xFF29C08A),
    warningText: Color(0xFFFFB020),
    infoText: Color(0xFF5EA0FF),
    danger: Color(0xFFFF6B6B),
    dangerText: Color(0xFFFF8A80),
    chartSeries: [
      Color(0xFF9F8BFF),
      Color(0xFF2EC4C4),
      Color(0xFFFFB020),
      Color(0xFFF472B6),
    ],
    chartGrid: Color(0xFF3A4457),
    overlay: Color(0x99000000),
    shadowSm: Color(0x33000000),
    shadowMd: Color(0x4D000000),
    shadowLg: Color(0x66000000),
  );

  /// 读取当前主题调色板；未注入时回退暗色（金融场景默认暗色优先）。
  static AppPalette of(BuildContext context) =>
      Theme.of(context).extension<AppPalette>() ?? dark;

  /// 以 [accent] 为品牌色的副本：仅替换 brand / brandSoft，涨跌与图表色保持不变。
  AppPalette withAccent(AppAccent accent) {
    return copyWith(
      brand: accent.seed,
      brandSoft: Color.alphaBlend(accent.seed.withValues(alpha: 0.14), panel),
    );
  }

  @override
  AppPalette copyWith({
    Color? brand,
    Color? brandSoft,
    Color? bg,
    Color? panel,
    Color? panel2,
    Color? text,
    Color? textSecondary,
    Color? muted,
    Color? line,
    Color? up,
    Color? down,
    Color? flat,
    Color? warning,
    Color? info,
    Color? upText,
    Color? downText,
    Color? warningText,
    Color? infoText,
    Color? danger,
    Color? dangerText,
    List<Color>? chartSeries,
    Color? chartGrid,
    Color? overlay,
    Color? shadowSm,
    Color? shadowMd,
    Color? shadowLg,
  }) {
    return AppPalette(
      brand: brand ?? this.brand,
      brandSoft: brandSoft ?? this.brandSoft,
      bg: bg ?? this.bg,
      panel: panel ?? this.panel,
      panel2: panel2 ?? this.panel2,
      text: text ?? this.text,
      textSecondary: textSecondary ?? this.textSecondary,
      muted: muted ?? this.muted,
      line: line ?? this.line,
      up: up ?? this.up,
      down: down ?? this.down,
      flat: flat ?? this.flat,
      warning: warning ?? this.warning,
      info: info ?? this.info,
      upText: upText ?? this.upText,
      downText: downText ?? this.downText,
      warningText: warningText ?? this.warningText,
      infoText: infoText ?? this.infoText,
      danger: danger ?? this.danger,
      dangerText: dangerText ?? this.dangerText,
      chartSeries: chartSeries ?? this.chartSeries,
      chartGrid: chartGrid ?? this.chartGrid,
      overlay: overlay ?? this.overlay,
      shadowSm: shadowSm ?? this.shadowSm,
      shadowMd: shadowMd ?? this.shadowMd,
      shadowLg: shadowLg ?? this.shadowLg,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) {
      return this;
    }
    return AppPalette(
      brand: Color.lerp(brand, other.brand, t)!,
      brandSoft: Color.lerp(brandSoft, other.brandSoft, t)!,
      bg: Color.lerp(bg, other.bg, t)!,
      panel: Color.lerp(panel, other.panel, t)!,
      panel2: Color.lerp(panel2, other.panel2, t)!,
      text: Color.lerp(text, other.text, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      line: Color.lerp(line, other.line, t)!,
      up: Color.lerp(up, other.up, t)!,
      down: Color.lerp(down, other.down, t)!,
      flat: Color.lerp(flat, other.flat, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      info: Color.lerp(info, other.info, t)!,
      upText: Color.lerp(upText, other.upText, t)!,
      downText: Color.lerp(downText, other.downText, t)!,
      warningText: Color.lerp(warningText, other.warningText, t)!,
      infoText: Color.lerp(infoText, other.infoText, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerText: Color.lerp(dangerText, other.dangerText, t)!,
      chartSeries: [
        for (var i = 0; i < chartSeries.length; i++)
          Color.lerp(chartSeries[i], other.chartSeries[i], t)!,
      ],
      chartGrid: Color.lerp(chartGrid, other.chartGrid, t)!,
      overlay: Color.lerp(overlay, other.overlay, t)!,
      shadowSm: Color.lerp(shadowSm, other.shadowSm, t)!,
      shadowMd: Color.lerp(shadowMd, other.shadowMd, t)!,
      shadowLg: Color.lerp(shadowLg, other.shadowLg, t)!,
    );
  }
}
