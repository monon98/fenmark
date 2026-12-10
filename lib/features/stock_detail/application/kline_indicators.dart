import '../../../core/models/quote.dart';

/// K 线指标：均线（MA）与 MACD。
///
/// 全部由客户端根据日 K 的收盘价计算（`docs/derived-data.md`「K 线指标」）；
/// 接口只提供 OHLCV，不提供指标值。
///
/// 约定：
/// - 输入按时间升序，与页面 `allBars` 顺序一致；
/// - 输出与输入等长，数据不足（前 N-1 根）的位置为 `null`，图表据此断开；
/// - 只用收盘价，不复权差异由上游 K 线决定。
class KlineIndicators {
  const KlineIndicators._();

  /// 简单移动平均 MA(n)：前 n-1 根为 null。
  static List<double?> movingAverage(List<Quote> bars, int period) {
    if (period <= 0 || bars.isEmpty) {
      return List<double?>.filled(bars.length, null);
    }
    final values = <double?>[];
    var sum = 0.0;
    for (var i = 0; i < bars.length; i++) {
      final close = _closeOf(bars[i]);
      if (close == null) {
        // 缺收盘价时整段按缺失处理，避免用 0 污染均值。
        values.add(null);
        sum = 0;
        continue;
      }
      sum += close;
      if (i >= period) {
        final drop = _closeOf(bars[i - period]);
        if (drop != null) {
          sum -= drop;
        }
      }
      values.add(i >= period - 1 && sum > 0 ? sum / period : null);
    }
    return values;
  }

  /// MACD：DIF = EMA(12) - EMA(26)，DEA = EMA(9) of DIF，柱 = 2 × (DIF - DEA)。
  static MacdSeries macd(
    List<Quote> bars, {
    int fast = 12,
    int slow = 26,
    int signal = 9,
  }) {
    final closes = [for (final bar in bars) _closeOf(bar)];
    final emaFast = _ema(closes, fast);
    final emaSlow = _ema(closes, slow);
    final dif = <double?>[
      for (var i = 0; i < closes.length; i++)
        emaFast[i] == null || emaSlow[i] == null
            ? null
            : emaFast[i]! - emaSlow[i]!,
    ];
    final dea = _ema(dif, signal);
    final histogram = <double?>[
      for (var i = 0; i < dif.length; i++)
        dif[i] == null || dea[i] == null ? null : 2 * (dif[i]! - dea[i]!),
    ];
    return MacdSeries(dif: dif, dea: dea, histogram: histogram);
  }

  /// 指数移动平均 EMA(n)：首根直接取收盘价，其后 `ema = close*k + prev*(1-k)`。
  static List<double?> _ema(List<double?> closes, int period) {
    if (period <= 0 || closes.isEmpty) {
      return List<double?>.filled(closes.length, null);
    }
    final k = 2 / (period + 1);
    final out = <double?>[];
    double? prev;
    for (final close in closes) {
      if (close == null) {
        out.add(null);
        continue;
      }
      prev = prev == null ? close : close * k + prev * (1 - k);
      out.add(prev);
    }
    return out;
  }

  static double? _closeOf(Quote bar) => bar.lastPrice ?? bar.openPrice;
}

/// MACD 三序列，与输入等长。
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
