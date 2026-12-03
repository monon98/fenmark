import 'package:flutter/widgets.dart';

/// 数字文本统一样式入口。
///
/// 行情页价格/涨跌幅会纵向排成多列，比例字体下「1」和「0」宽度不同，
/// 数字一多就会左右跳动。这里统一开启等宽数字（tabular figures），
/// 让同一列的价格天然对齐——这也是金融 App 的基本排版要求。
TextStyle tabular(TextStyle? style) => (style ?? const TextStyle()).copyWith(
  fontFeatures: const [FontFeature.tabularFigures()],
);
