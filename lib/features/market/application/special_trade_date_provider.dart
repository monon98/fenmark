import 'package:flutter_riverpod/flutter_riverpod.dart';

/// 涨跌停专题（涨停统计 + 涨停/跌停/炸板池）共用的查询交易日。
///
/// `null` 表示跟随 `MarketClock.tradeDate`：交易日 09:00 起取当天，09:00 前
/// 或休市取上一交易日。用户选中某天后，统计与三个池同时切换到该交易日。
final specialTradeDateProvider = StateProvider<DateTime?>((ref) => null);
