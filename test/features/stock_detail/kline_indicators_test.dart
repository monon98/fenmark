import 'package:fenmark/core/models/quote.dart';
import 'package:fenmark/features/stock_detail/application/kline_indicators.dart';
import 'package:fenmark/features/stock_detail/presentation/widgets/kline_indicator_pane.dart';
import 'package:fenmark/features/stock_detail/presentation/widgets/kline_indicator_style.dart';
import 'package:fenmark/shared/tokens/tokens.dart';
import 'package:flutter_test/flutter_test.dart';

const _code = 'TEST';

Quote _bar(
  double? close, {
  double? open,
  double? high,
  double? low,
  double? volume = 100,
  double? priceChange,
}) => Quote(
  thscode: _code,
  lastPrice: close,
  openPrice: open ?? close,
  highPrice: high ?? close,
  lowPrice: low,
  volume: volume,
  priceChange: priceChange,
);

Quote _hlc(double high, double low, double close) => Quote(
  thscode: _code,
  lastPrice: close,
  openPrice: close,
  highPrice: high,
  lowPrice: low,
  volume: 100,
);

Quote _gap() => const Quote(thscode: _code);

List<double?> _values(
  List<Quote> bars,
  IndicatorId id, {
  Map<String, Object>? params,
  String key = '',
}) {
  final result = computeKlineIndicator(
    bars,
    id,
    IndicatorParams(params ?? defaultIndicatorParams(id).values),
  );
  return key.isEmpty
      ? result.series.first.values
      : result.seriesByKey(key)!.values;
}

void _expectSeries(List<double?> actual, List<double?> expected) {
  expect(actual.length, expected.length);
  for (var i = 0; i < expected.length; i++) {
    final want = expected[i];
    if (want == null) {
      expect(actual[i], isNull, reason: 'index $i');
    } else {
      expect(actual[i], closeTo(want, 1e-6), reason: 'index $i');
    }
  }
}

void main() {
  group('MA / EMA / BOLL', () {
    test('MA 窗口预热、缺口后重新收满，不跨缺口拼接', () {
      final bars = [
        _bar(1),
        _bar(2),
        _bar(3),
        _bar(4),
        _bar(5),
        _gap(),
        _bar(6),
        _bar(7),
        _bar(8),
      ];
      _expectSeries(
        _values(
          bars,
          IndicatorId.ma,
          params: {
            'periods': [3],
          },
          key: 'ma3',
        ),
        [null, null, 2, 3, 4, null, null, null, 7],
      );
      final facade = KlineIndicators.movingAverage(bars, 3);
      _expectSeries(
        facade,
        _values(
          bars,
          IndicatorId.ma,
          params: {
            'periods': [3],
          },
          key: 'ma3',
        ),
      );
      expect(KlineIndicators.movingAverage(bars, 0), everyElement(isNull));
    });

    test('EMA 首值播种、递推系数，缺口保留平滑状态', () {
      final simple = [_bar(1), _bar(2), _bar(3), _bar(4)];
      _expectSeries(
        _values(
          simple,
          IndicatorId.ema,
          params: {
            'periods': [3],
          },
          key: 'ema3',
        ),
        [1, 1.5, 2.25, 3.125],
      );

      final gap = [_bar(1), _bar(2), _gap(), _bar(4), _bar(5)];
      _expectSeries(
        _values(
          gap,
          IndicatorId.ema,
          params: {
            'periods': [2],
          },
          key: 'ema2',
        ),
        [1, 5 / 3, null, 29 / 9, 119 / 27],
      );
    });

    test('BOLL 使用样本标准差（N-1）并输出上/中/下轨', () {
      final bars = [_bar(1), _bar(2), _bar(3), _bar(4)];
      final result = computeKlineIndicator(
        bars,
        IndicatorId.boll,
        IndicatorParams(const {'period': 3, 'multiplier': 2.0}),
      );
      expect(result.title, 'BOLL(3, 2.0)');
      _expectSeries(result.seriesByKey('mid')!.values, [null, null, 2, 3]);
      _expectSeries(result.seriesByKey('upper')!.values, [null, null, 4, 5]);
      _expectSeries(result.seriesByKey('lower')!.values, [null, null, 0, 1]);
      expect(result.seriesByKey('upper')!.colorRole, 2);
      expect(result.seriesByKey('mid')!.colorRole, 0);
      expect(result.seriesByKey('lower')!.colorRole, 1);
      final gap = [_bar(1), _bar(2), _gap(), _bar(3)];
      expect(
        computeKlineIndicator(
          gap,
          IndicatorId.boll,
          IndicatorParams(const {'period': 3, 'multiplier': 2.0}),
        ).seriesByKey('mid')!.values,
        everyElement(isNull),
      );
    });
  });

  group('P0 振荡与量能指标', () {
    test('MACD 连续数据与新参考实现逐值一致，并保留旧默认视图', () {
      final bars = [
        for (var i = 0; i < 40; i++) _bar(100 + i * 1.5 + ((i % 5) - 2) * 0.7),
      ];
      List<double?> emaRef(List<double?> xs, int period) {
        final k = 2 / (period + 1);
        final out = List<double?>.filled(xs.length, null);
        double? prev;
        for (var i = 0; i < xs.length; i++) {
          final x = xs[i];
          if (x == null) continue;
          prev = prev == null ? x : x * k + prev * (1 - k);
          out[i] = prev;
        }
        return out;
      }

      final fast = emaRef(bars.map((b) => b.lastPrice).toList(), 12);
      final slow = emaRef(bars.map((b) => b.lastPrice).toList(), 26);
      final dif = [
        for (var i = 0; i < bars.length; i++)
          fast[i] == null || slow[i] == null ? null : fast[i]! - slow[i]!,
      ];
      final dea = emaRef(dif, 9);
      final hist = [
        for (var i = 0; i < bars.length; i++)
          dif[i] == null || dea[i] == null ? null : 2 * (dif[i]! - dea[i]!),
      ];
      final legacy = KlineIndicators.macd(bars);
      _expectSeries(legacy.dif, dif);
      _expectSeries(legacy.dea, dea);
      _expectSeries(legacy.histogram, hist);
      final result = computeKlineIndicator(
        bars,
        IndicatorId.macd,
        defaultIndicatorParams(IndicatorId.macd),
      );
      expect(result.title, 'MACD(12,26,9)');
      expect(result.seriesByKey('dif')!.colorRole, -1);
      expect(result.seriesByKey('dea')!.colorRole, 2);
      expect(result.seriesByKey('histogram')!.barColor, IndicatorBarColor.sign);
      expect(result.rangeMode, IndicatorRangeMode.zeroIncluded);
    });

    test('KDJ 从首个完整窗口以 50 播种递推，平盘取 RSV=50', () {
      final bars = [
        _hlc(10, 8, 9),
        _hlc(11, 9, 10),
        _hlc(12, 10, 11),
        _hlc(10, 7, 8),
      ];
      final result = computeKlineIndicator(
        bars,
        IndicatorId.kdj,
        IndicatorParams(const {'n': 3, 'k': 3, 'd': 3}),
      );
      _expectSeries(result.seriesByKey('k')!.values, [
        null,
        null,
        58.333333,
        45.555556,
      ]);
      _expectSeries(result.seriesByKey('d')!.values, [
        null,
        null,
        52.777778,
        50.370370,
      ]);
      _expectSeries(result.seriesByKey('j')!.values, [
        null,
        null,
        69.444444,
        35.925926,
      ]);
      expect(result.seriesByKey('k')!.colorRole, -1);
      expect(result.seriesByKey('d')!.colorRole, 2);
      expect(result.seriesByKey('j')!.colorRole, 0);
      expect(result.references, [20, 80]);
      expect(result.rangeMode, IndicatorRangeMode.expandedZeroHundred);

      final flat = [_hlc(10, 10, 10), _hlc(10, 10, 10), _hlc(10, 10, 10)];
      final flatResult = computeKlineIndicator(
        flat,
        IndicatorId.kdj,
        IndicatorParams(const {'n': 3, 'k': 3, 'd': 3}),
      );
      expect(flatResult.seriesByKey('k')!.values.last, closeTo(50, 1e-9));
      expect(flatResult.seriesByKey('j')!.values.last, closeTo(50, 1e-9));
    });

    test('RSI Wilder 平滑、零分母取 50、缺口不跨前收比较', () {
      final bars = [_bar(10), _bar(11), _bar(10), _bar(12), _bar(11)];
      _expectSeries(
        _values(
          bars,
          IndicatorId.rsi,
          params: {
            'periods': [2],
          },
          key: 'rsi2',
        ),
        [null, 100, 50, 500 / 6, 50],
      );
      final gap = [_bar(10), _bar(11), _gap(), _bar(12), _bar(13)];
      _expectSeries(
        _values(
          gap,
          IndicatorId.rsi,
          params: {
            'periods': [2],
          },
          key: 'rsi2',
        ),
        [null, 100, null, null, 100],
      );
      final flat = [_bar(10), _bar(10), _bar(10)];
      _expectSeries(
        _values(
          flat,
          IndicatorId.rsi,
          params: {
            'periods': [2],
          },
          key: 'rsi2',
        ),
        [null, 50, 50],
      );
    });

    test('WR 不翻转数值，平盘取 50，缺口重置窗口', () {
      final bars = [
        _hlc(10, 8, 9),
        _hlc(11, 9, 10),
        _hlc(12, 10, 11),
        _hlc(10, 7, 8),
      ];
      _expectSeries(
        _values(
          bars,
          IndicatorId.wr,
          params: {
            'periods': [3],
          },
          key: 'wr3',
        ),
        [null, null, 25, 80],
      );
      final flat = [_hlc(10, 10, 10), _hlc(10, 10, 10), _hlc(10, 10, 10)];
      expect(
        _values(
          flat,
          IndicatorId.wr,
          params: {
            'periods': [3],
          },
          key: 'wr3',
        ).last,
        closeTo(50, 1e-9),
      );
    });

    test('ATR 首根 H-L 播种且 Wilder 平滑，缺口后 TR 退化为 H-L', () {
      final bars = [
        _hlc(11, 9, 10),
        _hlc(12, 10, 11),
        _hlc(14, 11, 13),
        _hlc(13, 12, 12),
      ];
      _expectSeries(
        _values(bars, IndicatorId.atr, params: {'period': 2}, key: 'atr'),
        [2, 2, 2.5, 1.75],
      );
      final gap = [_hlc(11, 9, 10), _hlc(12, 10, 11), _gap(), _hlc(13, 12, 12)];
      _expectSeries(
        _values(gap, IndicatorId.atr, params: {'period': 2}, key: 'atr'),
        [2, 2, null, 1.5],
      );
      final flat = [_hlc(10, 10, 10), _hlc(10, 10, 10)];
      expect(
        _values(flat, IndicatorId.atr, params: {'period': 2}, key: 'atr'),
        [0, 0],
      );
    });

    test('OBV 累计涨加跌减，缺量当根 null 且累计不变，MAOBV 按 MA 规则', () {
      final bars = [
        _bar(10, volume: 100),
        _bar(11, volume: 200),
        _bar(10.5, volume: 100),
        _bar(10.5, volume: 50),
        _bar(11, volume: null),
        _bar(13, volume: 100),
        _gap(),
        _bar(12, volume: 300),
        _bar(13, volume: 100),
      ];
      final result = computeKlineIndicator(
        bars,
        IndicatorId.obv,
        IndicatorParams(const {'maPeriod': 2}),
      );
      _expectSeries(result.seriesByKey('obv')!.values, [
        0,
        200,
        100,
        100,
        null,
        200,
        null,
        200,
        300,
      ]);
      _expectSeries(result.seriesByKey('maobv')!.values, [
        null,
        100,
        150,
        100,
        null,
        null,
        null,
        null,
        250,
      ]);
    });
  });

  group('P1 趋势与动量指标', () {
    test('DMI / ADX / ADXR 使用 Wilder 平滑与滞后 M 的均值', () {
      final bars = [
        _hlc(10, 8, 9),
        _hlc(11, 9, 10),
        _hlc(12, 10, 11),
        _hlc(12, 9, 10),
        _hlc(13, 10, 12),
      ];
      final result = computeKlineIndicator(
        bars,
        IndicatorId.dmi,
        IndicatorParams(const {'n': 2, 'm': 2}),
      );
      _expectSeries(result.seriesByKey('pdi')!.values, [
        null,
        50,
        50,
        20,
        300 / 11,
      ]);
      _expectSeries(result.seriesByKey('mdi')!.values, [
        null,
        0,
        0,
        20,
        100 / 11,
      ]);
      _expectSeries(result.seriesByKey('adx')!.values, [
        null,
        100,
        100,
        50,
        50,
      ]);
      _expectSeries(result.seriesByKey('adxr')!.values, [
        null,
        null,
        null,
        75,
        75,
      ]);
      expect(result.references, [20]);
    });

    test('CCI 均值偏差分母、平坦样本输出 null', () {
      final bars = [
        _hlc(10, 8, 9),
        _hlc(11, 9, 10),
        _hlc(12, 10, 11),
        _hlc(13, 11, 12),
      ];
      _expectSeries(
        _values(bars, IndicatorId.cci, params: {'period': 3}, key: 'cci'),
        [null, null, 100, 100],
      );
      final flat = [_hlc(10, 10, 10), _hlc(10, 10, 10), _hlc(10, 10, 10)];
      _expectSeries(
        _values(flat, IndicatorId.cci, params: {'period': 3}, key: 'cci'),
        [null, null, null],
      );
    });

    test('BIAS / ROC 及零分母保护', () {
      final bars = [_bar(1), _bar(2), _bar(3), _bar(4)];
      _expectSeries(
        _values(
          bars,
          IndicatorId.bias,
          params: {
            'periods': [3],
          },
          key: 'bias3',
        ),
        [null, null, 50, 100 / 3],
      );
      _expectSeries(
        _values(
          [_bar(0), _bar(0), _bar(0)],
          IndicatorId.bias,
          params: {
            'periods': [2],
          },
          key: 'bias2',
        ),
        [null, null, null],
      );

      final rocBars = [_bar(10), _bar(12), _bar(15), _bar(12), _bar(18)];
      final roc = computeKlineIndicator(
        rocBars,
        IndicatorId.roc,
        IndicatorParams(const {'n': 2, 'm': 2}),
      );
      _expectSeries(roc.seriesByKey('roc')!.values, [null, null, 50, 0, 20]);
      _expectSeries(roc.seriesByKey('rocma')!.values, [
        null,
        null,
        null,
        25,
        10,
      ]);
      _expectSeries(
        _values(
          [_bar(0), _bar(1), _bar(2)],
          IndicatorId.roc,
          params: {'n': 2, 'm': 2},
          key: 'roc',
        ),
        [null, null, null],
      );
    });

    test('TRIX 三重 EMA 变化率与 MATRIX', () {
      final bars = [_bar(1), _bar(2), _bar(3), _bar(4), _bar(5)];
      final result = computeKlineIndicator(
        bars,
        IndicatorId.trix,
        IndicatorParams(const {'n': 2, 'm': 2}),
      );
      _expectSeries(result.seriesByKey('trix')!.values, [
        null,
        800 / 27,
        3200 / 70,
        6400 / 153,
        33.58934971838196,
      ]);
      _expectSeries(result.seriesByKey('matrix')!.values.take(4).toList(), [
        null,
        null,
        (800 / 27 + 3200 / 70) / 2,
        (3200 / 70 + 6400 / 153) / 2,
      ]);
    });

    test('PSY 统计上涨根占比，固定量程与参考线', () {
      final bars = [_bar(10), _bar(11), _bar(12), _bar(11), _bar(12)];
      final result = computeKlineIndicator(
        bars,
        IndicatorId.psy,
        IndicatorParams(const {'n': 2, 'm': 2}),
      );
      _expectSeries(result.seriesByKey('psy')!.values, [
        null,
        null,
        100,
        50,
        50,
      ]);
      _expectSeries(result.seriesByKey('psyma')!.values, [
        null,
        null,
        null,
        75,
        50,
      ]);
      expect(result.references, [25, 75]);
      expect(result.rangeMode, IndicatorRangeMode.fixedZeroHundred);
      final flat = [_bar(10), _bar(10), _bar(10), _bar(10)];
      expect(
        _values(
          flat,
          IndicatorId.psy,
          params: {'n': 2, 'm': 2},
          key: 'psy',
        ).skip(2),
        [0, 0],
      );
    });
  });

  group('统一性、量程与配色', () {
    test('全部指标等长且只含有限数或 null；平盘 / 零成交不抛异常', () {
      final bars = [
        for (var i = 0; i < 120; i++)
          _bar(
            i.isEven ? 10 + i * 0.1 : 10.4 + i * 0.05,
            high: 11 + i * 0.1,
            low: 9 + i * 0.05,
            volume: i % 17 == 0 ? 0 : 1000 + i * 7,
            priceChange: i.isEven ? 0.1 : -0.05,
          ),
      ];
      for (final id in IndicatorId.values) {
        final result = computeKlineIndicator(
          bars,
          id,
          defaultIndicatorParams(id),
        );
        for (final series in result.series) {
          expect(series.values.length, bars.length, reason: id.name);
          for (final value in series.values) {
            expect(
              value == null || value.isFinite,
              isTrue,
              reason: '${id.name}/${series.key}',
            );
          }
        }
      }
      final dead = [
        for (var i = 0; i < 30; i++) _hlc(10, 10, 10).copyWith(volume: 0),
      ];
      for (final id in IndicatorId.values) {
        final result = computeKlineIndicator(
          dead,
          id,
          defaultIndicatorParams(id),
        );
        for (final series in result.series) {
          for (final value in series.values) {
            expect(value == null || value.isFinite, isTrue);
            expect(value?.isNaN ?? false, isFalse);
          }
        }
      }
    });

    test('bundle 只计算主图与已启用副图并保持顺序', () {
      final bars = [for (var i = 0; i < 40; i++) _bar(10 + i.toDouble())];
      final bundle = computeIndicatorBundle(
        bars: bars,
        overlay: IndicatorId.boll,
        panes: const [IndicatorId.kdj, IndicatorId.vol],
        params: defaultIndicatorParamMap(),
      );
      expect(bundle.totalBars, 40);
      expect(bundle.overlay!.id, IndicatorId.boll);
      expect(bundle.panes.map((p) => p.id), [IndicatorId.kdj, IndicatorId.vol]);
      final noOverlay = computeIndicatorBundle(
        bars: bars,
        overlay: null,
        panes: const [],
        params: defaultIndicatorParamMap(),
      );
      expect(noOverlay.overlay, isNull);
      expect(noOverlay.panes, isEmpty);
    });

    test('副图量程：固定 0–100、KDJ 扩展、零轴包含、非负与极小量程', () {
      final bars = [for (var i = 0; i < 30; i++) _hlc(10.0, 10.0, 10.0)];
      IndicatorResult result(IndicatorId id) =>
          computeKlineIndicator(bars, id, defaultIndicatorParams(id));
      final rsi = computeIndicatorPaneBounds(
        result(IndicatorId.rsi),
        offset: 0,
        count: bars.length,
      );
      expect([rsi.min, rsi.max], [0, 100]);
      final kdj = computeIndicatorPaneBounds(
        result(IndicatorId.kdj),
        offset: 0,
        count: bars.length,
      );
      expect(kdj.min, 0);
      expect(kdj.max, 100);

      final fakeZero = IndicatorResult(
        id: IndicatorId.cci,
        title: 'CCI',
        requiredBars: 1,
        rangeMode: IndicatorRangeMode.zeroIncluded,
        series: [
          IndicatorSeries(key: 'v', label: 'V', values: const [10, 20]),
        ],
      );
      final bounds = computeIndicatorPaneBounds(fakeZero, offset: 0, count: 2);
      expect(bounds.min, lessThan(0));
      expect(bounds.max, greaterThan(20));
      expect(bounds.min, closeTo(-20 * 0.08, 1e-9));
      expect(bounds.max, closeTo(20 * 1.08, 1e-9));

      final tiny = IndicatorResult(
        id: IndicatorId.atr,
        title: 'ATR',
        requiredBars: 1,
        rangeMode: IndicatorRangeMode.nonNegative,
        series: [
          IndicatorSeries(key: 'v', label: 'V', values: const [0]),
        ],
      );
      final tinyBounds = computeIndicatorPaneBounds(tiny, offset: 0, count: 1);
      expect(tinyBounds.min, 0);
      expect(tinyBounds.max, greaterThan(0));
      expect(tinyBounds.hasData, isTrue);

      final empty = IndicatorResult(
        id: IndicatorId.rsi,
        title: 'RSI',
        requiredBars: 6,
        series: [
          IndicatorSeries(key: 'v', label: 'V', values: const [null, null]),
        ],
      );
      final none = computeIndicatorPaneBounds(empty, offset: 0, count: 2);
      expect(none.hasData, isFalse);
      expect([none.min, none.max], [0, 1]);
    });

    test('多线配色、柱色方向与数值格式化', () {
      const palette = AppPalette.dark;
      expect(indicatorColor(palette, -1), palette.brand);
      expect(indicatorColor(palette, 0), palette.chartSeries[0]);
      expect(indicatorColor(palette, 5), palette.chartSeries[1]);

      const signSeries = IndicatorSeries(
        key: 'histogram',
        label: 'MACD',
        values: [],
        barColor: IndicatorBarColor.sign,
      );
      expect(
        indicatorBarColor(palette, signSeries, value: 1, bar: null),
        palette.up,
      );
      expect(
        indicatorBarColor(palette, signSeries, value: -1, bar: null),
        palette.down,
      );
      expect(
        indicatorBarColor(palette, signSeries, value: 0, bar: null),
        palette.flat,
      );

      const volumeSeries = IndicatorSeries(
        key: 'volume',
        label: 'VOL',
        values: [],
        barColor: IndicatorBarColor.priceDirection,
      );
      expect(
        indicatorBarColor(
          palette,
          volumeSeries,
          value: 1,
          bar: _bar(10, priceChange: -0.2),
        ),
        palette.down,
      );
      expect(
        indicatorBarColor(
          palette,
          volumeSeries,
          value: 1,
          bar: _bar(10, priceChange: 0, open: 10.2),
        ),
        palette.down,
      );
      expect(indicatorVolumeIsUp(_gap()), isTrue);

      final ema = computeKlineIndicator(
        [_bar(1), _bar(2)],
        IndicatorId.ema,
        defaultIndicatorParams(IndicatorId.ema),
      );
      expect(ema.series.first.colorRole, -1);
      expect(ema.series[1].colorRole, 2);
      expect(formatIndicatorValue(IndicatorId.rsi, 51.234), '51.23');
      expect(formatIndicatorValue(IndicatorId.obv, 1234.6), '1235');
      expect(formatIndicatorValue(IndicatorId.rsi, double.nan), '--');
      expect(formatIndicatorCompact(IndicatorId.obv, 1234567), '1.23M');
      expect(formatIndicatorCompact(IndicatorId.obv, 12345), '12.3K');
      expect(
        computeIndicatorPaneBounds(
          computeKlineIndicator(
            [_bar(1, volume: 100), _bar(2, volume: 0)],
            IndicatorId.vol,
            defaultIndicatorParams(IndicatorId.vol),
          ),
          offset: 0,
          count: 2,
        ).max,
        closeTo(115, 1e-9),
      );
    });

    test('BOLL 周期参数允许 5–250，越界非法', () {
      IndicatorParams boll(int period) =>
          IndicatorParams({'period': period, 'multiplier': 2.0});
      expect(isValidIndicatorParams(IndicatorId.boll, boll(5)), isTrue);
      expect(isValidIndicatorParams(IndicatorId.boll, boll(250)), isTrue);
      expect(isValidIndicatorParams(IndicatorId.boll, boll(4)), isFalse);
      expect(isValidIndicatorParams(IndicatorId.boll, boll(251)), isFalse);
    });
  });
}
