import 'dart:collection';
import 'dart:math' as math;

import '../../../../core/models/quote.dart';
import 'models.dart';
import 'registry.dart';

const double _eps = 1e-12;

double? _finite(double? value) =>
    value != null && value.isFinite ? value : null;

/// 统一行情提取；缺失/非有限值保留为 null，不伪造 0。
class _Series {
  _Series(List<Quote> bars) {
    final n = bars.length;
    closes = List<double?>.filled(n, null);
    highs = List<double?>.filled(n, null);
    lows = List<double?>.filled(n, null);
    volumes = List<double?>.filled(n, null);
    for (var i = 0; i < n; i++) {
      final bar = bars[i];
      final rawClose = _finite(bar.lastPrice);
      final rawOpen = _finite(bar.openPrice);
      final close = rawClose ?? rawOpen;
      if (close == null) continue;
      final open = rawOpen ?? rawClose!;
      final top = math.max(open, close);
      final bottom = math.min(open, close);
      final rawHigh = _finite(bar.highPrice);
      final rawLow = _finite(bar.lowPrice);
      closes[i] = close;
      highs[i] = math.max(rawHigh ?? top, top);
      lows[i] = math.min(rawLow ?? bottom, bottom);
      final v = _finite(bar.volume);
      volumes[i] = v != null && v >= 0 ? v : null;
    }
  }

  late final List<double?> closes;
  late final List<double?> highs;
  late final List<double?> lows;
  late final List<double?> volumes;
}

List<double?> _empty(int n) => List<double?>.filled(n, null);

List<double?> _sma(List<double?> xs, int period) {
  final out = _empty(xs.length);
  if (period <= 0) return out;
  final window = ListQueue<double>();
  var sum = 0.0;
  for (var i = 0; i < xs.length; i++) {
    final x = _finite(xs[i]);
    if (x == null) {
      window.clear();
      sum = 0;
      continue;
    }
    window.addLast(x);
    sum += x;
    if (window.length > period) {
      sum -= window.removeFirst();
    }
    if (window.length == period) {
      final value = sum / period;
      out[i] = value.isFinite ? value : null;
    }
  }
  return out;
}

List<double?> _ema(List<double?> xs, int period) {
  final out = _empty(xs.length);
  if (period <= 0) return out;
  final k = 2 / (period + 1);
  double? prev;
  for (var i = 0; i < xs.length; i++) {
    final x = _finite(xs[i]);
    if (x == null) continue;
    prev = prev == null ? x : x * k + prev * (1 - k);
    out[i] = prev.isFinite ? prev : null;
  }
  return out;
}

List<double?> _wilder(List<double?> xs, int period) {
  final out = _empty(xs.length);
  if (period <= 0) return out;
  double? prev;
  for (var i = 0; i < xs.length; i++) {
    final x = _finite(xs[i]);
    if (x == null) continue;
    prev = prev == null ? x : (x + (period - 1) * prev) / period;
    out[i] = prev.isFinite ? prev : null;
  }
  return out;
}

/// 最近 [length] 根是否全部有效（窗口型指标不得跨缺口拼接）。
bool _complete(List<double?> xs, int end, int length) {
  final start = end - length + 1;
  if (start < 0 || end >= xs.length) return false;
  for (var i = start; i <= end; i++) {
    if (xs[i] == null) return false;
  }
  return true;
}

/// 按统一行情口径计算单条 MA（供兼容门面与测试复用）。
List<double?> movingAverageSeries(List<Quote> bars, int period) =>
    _sma(_Series(bars).closes, period);

List<IndicatorSeries> _periodLines(
  List<double?> closes,
  List<int> periods,
  String keyPrefix,
  String labelPrefix,
) {
  final series = <IndicatorSeries>[];
  for (var i = 0; i < periods.length; i++) {
    final p = periods[i];
    series.add(
      IndicatorSeries(
        key: '$keyPrefix$p',
        label: '$labelPrefix$p',
        values: _sma(closes, p),
        colorRole: i,
      ),
    );
  }
  return series;
}

String _joinNums(List<int> values) => values.join(',');

IndicatorResult computeKlineIndicator(
  List<Quote> bars,
  IndicatorId id,
  IndicatorParams rawParams,
) {
  final data = _Series(bars);
  final params = normalizeIndicatorParams(id, rawParams);
  final n = bars.length;
  final required = requiredIndicatorBars(id, params);
  var references = indicatorMeta(id).references;
  var rangeMode = indicatorMeta(id).rangeMode;
  final List<IndicatorSeries> series;
  late final String title;
  switch (id) {
    case IndicatorId.ma:
      final periods = params.intsOf('periods');
      title = 'MA(${_joinNums(periods)})';
      series = _periodLines(data.closes, periods, 'ma', 'MA');
    case IndicatorId.ema:
      final periods = params.intsOf('periods');
      title = 'EMA(${_joinNums(periods)})';
      series = <IndicatorSeries>[
        for (var i = 0; i < periods.length; i++)
          IndicatorSeries(
            key: 'ema${periods[i]}',
            label: 'EMA${periods[i]}',
            values: _ema(data.closes, periods[i]),
            colorRole: i == 0 ? -1 : (i == 1 ? 2 : i - 2),
          ),
      ];
    case IndicatorId.boll:
      final period = params.intOf('period');
      final multiplier = params.doubleOf('multiplier');
      title = 'BOLL($period, ${multiplier.toStringAsFixed(1)})';
      final mid = _sma(data.closes, period);
      final upper = _empty(n);
      final lower = _empty(n);
      for (var i = 0; i < n; i++) {
        final m = mid[i];
        if (m == null || period < 2) continue;
        var sq = 0.0;
        for (var j = i - period + 1; j <= i; j++) {
          final d = data.closes[j]! - m;
          sq += d * d;
        }
        final std = math.sqrt(sq / (period - 1));
        final up = m + multiplier * std;
        final low = m - multiplier * std;
        upper[i] = up.isFinite ? up : null;
        lower[i] = low.isFinite ? low : null;
      }
      series = [
        IndicatorSeries(
          key: 'upper',
          label: 'UPPER',
          values: upper,
          colorRole: 2,
        ),
        IndicatorSeries(
          key: 'mid',
          label: 'MID',
          values: List<double?>.of(mid),
          colorRole: 0,
        ),
        IndicatorSeries(
          key: 'lower',
          label: 'LOWER',
          values: lower,
          colorRole: 1,
        ),
      ];
    case IndicatorId.macd:
      final fast = params.intOf('fast');
      final slow = params.intOf('slow');
      final signal = params.intOf('signal');
      title = 'MACD($fast,$slow,$signal)';
      final fastEma = _ema(data.closes, fast);
      final slowEma = _ema(data.closes, slow);
      final dif = List<double?>.filled(n, null);
      for (var i = 0; i < n; i++) {
        final a = fastEma[i];
        final b = slowEma[i];
        if (a == null || b == null) continue;
        final value = a - b;
        dif[i] = value.isFinite ? value : null;
      }
      final dea = _ema(dif, signal);
      final hist = _empty(n);
      for (var i = 0; i < n; i++) {
        final a = dif[i];
        final b = dea[i];
        if (a == null || b == null) continue;
        final value = 2 * (a - b);
        hist[i] = value.isFinite ? value : null;
      }
      series = [
        IndicatorSeries(key: 'dif', label: 'DIF', values: dif, colorRole: -1),
        IndicatorSeries(key: 'dea', label: 'DEA', values: dea, colorRole: 2),
        IndicatorSeries(
          key: 'histogram',
          label: 'MACD',
          values: hist,
          kind: IndicatorSeriesKind.histogram,
          barColor: IndicatorBarColor.sign,
        ),
      ];
      rangeMode = IndicatorRangeMode.zeroIncluded;
    case IndicatorId.kdj:
      final period = params.intOf('n');
      final kPeriod = params.intOf('k');
      final dPeriod = params.intOf('d');
      title = 'KDJ($period,$kPeriod,$dPeriod)';
      final kValues = _empty(n);
      final dValues = _empty(n);
      final jValues = _empty(n);
      var kPrev = 50.0;
      var dPrev = 50.0;
      var started = false;
      for (var i = period - 1; i < n; i++) {
        if (!_completeClosesHighsLows(data, i, period)) continue;
        var high = data.highs[i - period + 1]!;
        var low = data.lows[i - period + 1]!;
        for (var j = i - period + 2; j <= i; j++) {
          high = math.max(high, data.highs[j]!);
          low = math.min(low, data.lows[j]!);
        }
        final range = high - low;
        final rsv = range.abs() <= _eps
            ? 50.0
            : (data.closes[i]! - low) / range * 100;
        if (!started) {
          kPrev = 50;
          dPrev = 50;
          started = true;
        }
        final k = ((kPeriod - 1) * kPrev + rsv) / kPeriod;
        final d = ((dPeriod - 1) * dPrev + k) / dPeriod;
        kPrev = k;
        dPrev = d;
        final j = 3 * k - 2 * d;
        kValues[i] = k.isFinite ? k : null;
        dValues[i] = d.isFinite ? d : null;
        jValues[i] = j.isFinite ? j : null;
      }
      series = [
        IndicatorSeries(key: 'k', label: 'K', values: kValues, colorRole: -1),
        IndicatorSeries(key: 'd', label: 'D', values: dValues, colorRole: 2),
        IndicatorSeries(key: 'j', label: 'J', values: jValues, colorRole: 0),
      ];
    case IndicatorId.rsi:
      final periods = params.intsOf('periods');
      title = 'RSI(${_joinNums(periods)})';
      series = <IndicatorSeries>[
        for (var i = 0; i < periods.length; i++)
          IndicatorSeries(
            key: 'rsi${periods[i]}',
            label: 'RSI${periods[i]}',
            values: _rsi(data.closes, periods[i]),
            colorRole: i == 0 ? -1 : (i == 1 ? 2 : i - 2),
          ),
      ];
    case IndicatorId.wr:
      final periods = params.intsOf('periods');
      title = 'WR(${_joinNums(periods)})';
      series = <IndicatorSeries>[
        for (var i = 0; i < periods.length; i++)
          IndicatorSeries(
            key: 'wr${periods[i]}',
            label: 'WR${periods[i]}',
            values: _wr(data, periods[i]),
            colorRole: i == 0 ? -1 : (i == 1 ? 2 : i - 2),
          ),
      ];
    case IndicatorId.atr:
      final period = params.intOf('period');
      title = 'ATR($period)';
      series = [
        IndicatorSeries(
          key: 'atr',
          label: 'ATR',
          values: _atr(data, period),
          colorRole: -1,
        ),
      ];
    case IndicatorId.obv:
      final maPeriod = params.intOf('maPeriod');
      title = 'OBV($maPeriod)';
      final obv = _obv(data);
      series = [
        IndicatorSeries(key: 'obv', label: 'OBV', values: obv, colorRole: -1),
        IndicatorSeries(
          key: 'maobv',
          label: 'MAOBV',
          values: _sma(obv, maPeriod),
          colorRole: 2,
        ),
      ];
    case IndicatorId.dmi:
      final period = params.intOf('n');
      final adxPeriod = params.intOf('m');
      title = 'DMI($period, $adxPeriod)';
      final values = _dmi(data, period, adxPeriod);
      series = [
        IndicatorSeries(
          key: 'pdi',
          label: 'PDI',
          values: values.pdi,
          colorRole: -1,
        ),
        IndicatorSeries(
          key: 'mdi',
          label: 'MDI',
          values: values.mdi,
          colorRole: 2,
        ),
        IndicatorSeries(
          key: 'adx',
          label: 'ADX',
          values: values.adx,
          colorRole: 0,
        ),
        IndicatorSeries(
          key: 'adxr',
          label: 'ADXR',
          values: values.adxr,
          colorRole: 1,
        ),
      ];
    case IndicatorId.cci:
      final period = params.intOf('period');
      title = 'CCI($period)';
      series = [
        IndicatorSeries(
          key: 'cci',
          label: 'CCI',
          values: _cci(data, period),
          colorRole: -1,
        ),
      ];
    case IndicatorId.bias:
      final periods = params.intsOf('periods');
      title = 'BIAS(${_joinNums(periods)})';
      series = <IndicatorSeries>[
        for (var i = 0; i < periods.length; i++)
          IndicatorSeries(
            key: 'bias${periods[i]}',
            label: 'BIAS${periods[i]}',
            values: _bias(data.closes, periods[i]),
            colorRole: i == 0 ? -1 : (i == 1 ? 2 : i - 2),
          ),
      ];
    case IndicatorId.roc:
      final period = params.intOf('n');
      final maPeriod = params.intOf('m');
      title = 'ROC($period, $maPeriod)';
      final roc = _roc(data.closes, period);
      series = [
        IndicatorSeries(key: 'roc', label: 'ROC', values: roc, colorRole: -1),
        IndicatorSeries(
          key: 'rocma',
          label: 'ROCMA',
          values: _sma(roc, maPeriod),
          colorRole: 2,
        ),
      ];
    case IndicatorId.trix:
      final period = params.intOf('n');
      final maPeriod = params.intOf('m');
      title = 'TRIX($period, $maPeriod)';
      final trix = _trix(data.closes, period);
      series = [
        IndicatorSeries(
          key: 'trix',
          label: 'TRIX',
          values: trix,
          colorRole: -1,
        ),
        IndicatorSeries(
          key: 'matrix',
          label: 'MATRIX',
          values: _sma(trix, maPeriod),
          colorRole: 2,
        ),
      ];
    case IndicatorId.psy:
      final period = params.intOf('n');
      final maPeriod = params.intOf('m');
      title = 'PSY($period, $maPeriod)';
      final psy = _psy(data.closes, period);
      series = [
        IndicatorSeries(key: 'psy', label: 'PSY', values: psy, colorRole: -1),
        IndicatorSeries(
          key: 'psyma',
          label: 'PSYMA',
          values: _sma(psy, maPeriod),
          colorRole: 2,
        ),
      ];
    case IndicatorId.vol:
      title = 'VOL';
      series = [
        IndicatorSeries(
          key: 'volume',
          label: 'VOL',
          values: List<double?>.of(data.volumes),
          kind: IndicatorSeriesKind.histogram,
          barColor: IndicatorBarColor.priceDirection,
        ),
      ];
  }
  return IndicatorResult(
    id: id,
    title: title,
    requiredBars: required,
    series: series,
    references: references,
    rangeMode: rangeMode,
  );
}

bool _completeClosesHighsLows(_Series data, int end, int length) {
  final start = end - length + 1;
  if (start < 0 || end >= data.closes.length) return false;
  for (var i = start; i <= end; i++) {
    if (data.closes[i] == null ||
        data.highs[i] == null ||
        data.lows[i] == null) {
      return false;
    }
  }
  return true;
}

List<double?> _rsi(List<double?> closes, int period) {
  final out = _empty(closes.length);
  if (period <= 0) return out;
  double? prevClose;
  double? upAvg;
  double? downAvg;
  for (var i = 0; i < closes.length; i++) {
    final c = _finite(closes[i]);
    if (c == null) {
      // 缺口后首个有效根只重建前收，不跨缺口比较；平滑状态保留。
      prevClose = null;
      continue;
    }
    if (prevClose == null) {
      prevClose = c;
      continue;
    }
    final delta = c - prevClose;
    final up = math.max(delta, 0.0);
    final down = math.max(-delta, 0.0);
    if (upAvg == null || downAvg == null) {
      upAvg = up;
      downAvg = down;
    } else {
      upAvg = (up + (period - 1) * upAvg) / period;
      downAvg = (down + (period - 1) * downAvg) / period;
    }
    prevClose = c;
    final total = upAvg + downAvg;
    if (total.abs() <= _eps) {
      out[i] = 50;
    } else {
      final value = 100 * upAvg / total;
      out[i] = value.isFinite ? value : null;
    }
  }
  return out;
}

List<double?> _wr(_Series data, int period) {
  final out = _empty(data.closes.length);
  for (var i = period - 1; i < data.closes.length; i++) {
    if (!_completeClosesHighsLows(data, i, period)) continue;
    var high = data.highs[i - period + 1]!;
    var low = data.lows[i - period + 1]!;
    for (var j = i - period + 2; j <= i; j++) {
      high = math.max(high, data.highs[j]!);
      low = math.min(low, data.lows[j]!);
    }
    final range = high - low;
    if (range.abs() <= _eps) {
      out[i] = 50;
    } else {
      final value = (high - data.closes[i]!) / range * 100;
      out[i] = value.isFinite ? value : null;
    }
  }
  return out;
}

List<double?> _atr(_Series data, int period) {
  final tr = _empty(data.closes.length);
  double? prevClose;
  for (var i = 0; i < data.closes.length; i++) {
    final c = _finite(data.closes[i]);
    final h = _finite(data.highs[i]);
    final l = _finite(data.lows[i]);
    if (c == null) {
      prevClose = null;
      continue;
    }
    if (h != null && l != null) {
      final value = prevClose == null
          ? h - l
          : math.max(
              h - l,
              math.max((h - prevClose).abs(), (l - prevClose).abs()),
            );
      tr[i] = value.isFinite ? value : null;
    }
    prevClose = c;
  }
  return _wilder(tr, period);
}

List<double?> _obv(_Series data) {
  final out = _empty(data.closes.length);
  var cumulative = 0.0;
  double? prevClose;
  for (var i = 0; i < data.closes.length; i++) {
    final c = data.closes[i];
    if (c == null) {
      prevClose = null;
      continue;
    }
    final v = data.volumes[i];
    if (v == null) {
      prevClose = c;
      continue;
    }
    if (prevClose != null) {
      if (c > prevClose) cumulative += v;
      if (c < prevClose) cumulative -= v;
    }
    prevClose = c;
    out[i] = cumulative.isFinite ? cumulative : null;
  }
  return out;
}

class _DmiValues {
  const _DmiValues(this.pdi, this.mdi, this.adx, this.adxr);
  final List<double?> pdi;
  final List<double?> mdi;
  final List<double?> adx;
  final List<double?> adxr;
}

_DmiValues _dmi(_Series data, int period, int adxPeriod) {
  final n = data.closes.length;
  final pdi = _empty(n);
  final mdi = _empty(n);
  final dx = _empty(n);
  final adx = _empty(n);
  final adxr = _empty(n);
  double? prevH;
  double? prevL;
  double? prevC;
  double? trAvg;
  double? plusAvg;
  double? minusAvg;
  double? adxPrev;
  for (var i = 0; i < n; i++) {
    final c = _finite(data.closes[i]);
    final h = _finite(data.highs[i]);
    final l = _finite(data.lows[i]);
    if (c == null || h == null || l == null) {
      prevH = prevL = prevC = null;
      continue;
    }
    if (prevC == null || prevH == null || prevL == null) {
      prevH = h;
      prevL = l;
      prevC = c;
      continue;
    }
    final tr = math.max(h - l, math.max((h - prevC).abs(), (l - prevC).abs()));
    final upMove = h - prevH;
    final downMove = prevL - l;
    final plusDm = upMove > 0 && upMove > math.max(0.0, downMove)
        ? upMove
        : 0.0;
    final minusDm = downMove > 0 && downMove > math.max(0.0, upMove)
        ? downMove
        : 0.0;
    prevH = h;
    prevL = l;
    prevC = c;
    trAvg = trAvg == null ? tr : (tr + (period - 1) * trAvg) / period;
    plusAvg = plusAvg == null
        ? plusDm
        : (plusDm + (period - 1) * plusAvg) / period;
    minusAvg = minusAvg == null
        ? minusDm
        : (minusDm + (period - 1) * minusAvg) / period;
    final p = trAvg.abs() <= _eps ? 0.0 : 100 * plusAvg / trAvg;
    final m = trAvg.abs() <= _eps ? 0.0 : 100 * minusAvg / trAvg;
    final sum = p + m;
    final d = sum.abs() <= _eps ? 0.0 : 100 * (p - m).abs() / sum;
    pdi[i] = p.isFinite ? p : null;
    mdi[i] = m.isFinite ? m : null;
    dx[i] = d.isFinite ? d : null;
    adxPrev = adxPrev == null ? d : (d + (adxPeriod - 1) * adxPrev) / adxPeriod;
    adx[i] = adxPrev.isFinite ? adxPrev : null;
    final past = i - adxPeriod >= 0 ? adx[i - adxPeriod] : null;
    if (past != null) {
      final value = (adxPrev + past) / 2;
      adxr[i] = value.isFinite ? value : null;
    }
  }
  return _DmiValues(pdi, mdi, adx, adxr);
}

List<double?> _cci(_Series data, int period) {
  final n = data.closes.length;
  final tp = _empty(n);
  for (var i = 0; i < n; i++) {
    final c = data.closes[i];
    final h = data.highs[i];
    final l = data.lows[i];
    if (c == null || h == null || l == null) continue;
    final value = (h + l + c) / 3;
    tp[i] = value.isFinite ? value : null;
  }
  final ma = _sma(tp, period);
  final out = _empty(n);
  for (var i = period - 1; i < n; i++) {
    if (!_complete(tp, i, period)) continue;
    final mean = ma[i];
    if (mean == null) continue;
    var deviation = 0.0;
    for (var j = i - period + 1; j <= i; j++) {
      deviation += (tp[j]! - mean).abs();
    }
    deviation /= period;
    final denom = 0.015 * deviation;
    if (denom.abs() <= _eps) continue;
    final value = (tp[i]! - mean) / denom;
    out[i] = value.isFinite ? value : null;
  }
  return out;
}

List<double?> _bias(List<double?> closes, int period) {
  final n = closes.length;
  final ma = _sma(closes, period);
  final out = _empty(n);
  for (var i = 0; i < n; i++) {
    final m = ma[i];
    final c = closes[i];
    if (m == null || c == null || m.abs() <= _eps) continue;
    final value = (c - m) / m * 100;
    out[i] = value.isFinite ? value : null;
  }
  return out;
}

List<double?> _roc(List<double?> closes, int period) {
  final n = closes.length;
  final out = _empty(n);
  for (var i = period; i < n; i++) {
    if (!_complete(closes, i, period + 1)) continue;
    final prev = closes[i - period]!;
    if (prev.abs() <= _eps) continue;
    final value = (closes[i]! - prev) / prev * 100;
    out[i] = value.isFinite ? value : null;
  }
  return out;
}

List<double?> _trix(List<double?> closes, int period) {
  final e1 = _ema(closes, period);
  final e2 = _ema(e1, period);
  final e3 = _ema(e2, period);
  final out = _empty(closes.length);
  for (var i = 1; i < closes.length; i++) {
    final cur = e3[i];
    final prev = e3[i - 1];
    if (cur == null || prev == null || prev.abs() <= _eps) continue;
    final value = (cur - prev) / prev * 100;
    out[i] = value.isFinite ? value : null;
  }
  return out;
}

List<double?> _psy(List<double?> closes, int period) {
  final n = closes.length;
  final out = _empty(n);
  for (var i = period; i < n; i++) {
    if (!_complete(closes, i, period + 1)) continue;
    var ups = 0;
    for (var j = i - period + 1; j <= i; j++) {
      if (closes[j]! > closes[j - 1]!) ups++;
    }
    out[i] = ups / period * 100;
  }
  return out;
}

/// 计算当前布局需要的全部指标（主图 + 有序副图）。
IndicatorBundle computeIndicatorBundle({
  required List<Quote> bars,
  required IndicatorId? overlay,
  required List<IndicatorId> panes,
  required Map<IndicatorId, IndicatorParams> params,
}) {
  final cache = <IndicatorId, IndicatorResult>{};
  IndicatorResult build(IndicatorId id) {
    final hit = cache[id];
    if (hit != null) return hit;
    final result = computeKlineIndicator(
      bars,
      id,
      params[id] ?? defaultIndicatorParams(id),
    );
    cache[id] = result;
    return result;
  }

  return IndicatorBundle(
    totalBars: bars.length,
    overlay: overlay == null ? null : build(overlay),
    panes: [for (final id in panes) build(id)],
  );
}
