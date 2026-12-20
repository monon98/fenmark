import 'package:flutter/material.dart';

import '../../../../core/models/quote.dart';
import '../../../../shared/tokens/tokens.dart';
import '../../application/kline_indicators.dart';

/// 成交量柱涨跌方向：优先服务端涨跌字段，其次昨收，最后今开；缺值按涨处理。
/// 与旧 [KlineVolumeBars] 口径保持一致，迁移到通用副图后不分叉。
bool indicatorVolumeIsUp(Quote bar) {
  final change = bar.priceChange;
  if (change != null && change != 0) return change > 0;
  final price = bar.lastPrice;
  final prev = bar.prevPrice;
  if (price != null && prev != null) return price >= prev;
  final open = bar.openPrice;
  if (price != null && open != null) return price >= open;
  return true;
}

/// 指标颜色角色映射：`-1` 为品牌色，其余依次取 `chartSeries`。
/// 与 `docs/kline-indicators-design.md` §5.4 的配色约定一致，不新增硬编码颜色。
Color indicatorColor(AppPalette palette, int role) {
  if (role < 0 || palette.chartSeries.isEmpty) return palette.brand;
  return palette.chartSeries[role % palette.chartSeries.length];
}

Color indicatorSeriesColor(AppPalette palette, IndicatorSeries series) =>
    indicatorColor(palette, series.colorRole);

/// 声明式柱色：正负号或涨跌方向，其余用固定色。
Color indicatorBarColor(
  AppPalette palette,
  IndicatorSeries series, {
  required double? value,
  required Quote? bar,
}) {
  switch (series.barColor) {
    case IndicatorBarColor.sign:
      if (value == null || value == 0) return palette.flat;
      return value > 0 ? palette.up : palette.down;
    case IndicatorBarColor.priceDirection:
      if (bar == null) return palette.flat;
      return indicatorVolumeIsUp(bar) ? palette.up : palette.down;
    case IndicatorBarColor.none:
      return indicatorSeriesColor(palette, series);
  }
}

/// 指标数值格式：一般两位小数，MACD 柱/振幅类按数量级保留三位；
/// 无值统一 `--`（不等同于 0）。
String formatIndicatorValue(IndicatorId id, double? value) {
  if (value == null || !value.isFinite) return '--';
  final decimals = switch (id) {
    IndicatorId.macd || IndicatorId.kdj || IndicatorId.rsi => 2,
    IndicatorId.boll => 2,
    IndicatorId.obv => 0,
    _ => 2,
  };
  return value.toStringAsFixed(decimals);
}

/// 指标数值紧凑格式（图例/纵轴），大数不加千分位以节省窄屏空间。
String formatIndicatorCompact(IndicatorId id, double? value) {
  if (value == null || !value.isFinite) return '--';
  final abs = value.abs();
  if (abs >= 1000000) return '${(value / 1000000).toStringAsFixed(2)}M';
  if (abs >= 10000) return '${(value / 1000).toStringAsFixed(1)}K';
  return formatIndicatorValue(id, value);
}
