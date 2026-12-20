import '../../../core/models/quote.dart';
import 'kline_indicators/calculators.dart';
import 'kline_indicators/models.dart';

export 'kline_indicators/calculators.dart'
    show computeIndicatorBundle, computeKlineIndicator;
export 'kline_indicators/models.dart';
export 'kline_indicators/registry.dart';

/// K 线指标门面：保留旧静态方法签名，内部统一走新计算引擎。
///
/// 约定：
/// - 输入按时间升序，与页面 `allBars` 顺序一致；
/// - 输出与输入等长，预热不足/缺值为 `null`；
/// - 全部由客户端计算，口径见 `docs/derived-data.md`「K 线指标」。
class KlineIndicators {
  const KlineIndicators._();

  /// 简单移动平均 MA(n)：缺口后重新收满 N 根，不跨缺口拼接。
  static List<double?> movingAverage(List<Quote> bars, int period) =>
      _movingAverage(bars, period);

  /// MACD：DIF = EMA(fast) - EMA(slow)，DEA = EMA(signal) of DIF，
  /// 柱 = 2 × (DIF - DEA)。连续数据下与旧实现逐值一致。
  static MacdSeries macd(
    List<Quote> bars, {
    int fast = 12,
    int slow = 26,
    int signal = 9,
  }) {
    final result = computeKlineIndicator(
      bars,
      IndicatorId.macd,
      IndicatorParams(<String, Object>{
        'fast': fast,
        'slow': slow,
        'signal': signal,
      }),
    );
    return MacdSeries(
      dif: result.seriesByKey('dif')!.values,
      dea: result.seriesByKey('dea')!.values,
      histogram: result.seriesByKey('histogram')!.values,
    );
  }
}

List<double?> _movingAverage(List<Quote> bars, int period) =>
    movingAverageSeries(bars, period);

/// MACD 三序列，与输入等长（兼容旧调用面）。
class MacdSeries {
  const MacdSeries({
    required this.dif,
    required this.dea,
    required this.histogram,
  });

  final List<double?> dif;
  final List<double?> dea;
  final List<double?> histogram;
}
