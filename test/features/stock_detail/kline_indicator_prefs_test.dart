import 'dart:convert';

import 'package:fenmark/features/stock_detail/application/kline_indicator_prefs.dart';
import 'package:fenmark/features/stock_detail/application/kline_indicators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('默认值为 MA5/10/20 + 成交量，编码可往返', () {
    final defaults = KlineIndicatorSettings.defaults;
    expect(defaults.maPeriods, [5, 10, 20]);
    expect(defaults.macdFast, 12);
    expect(defaults.macdSlow, 26);
    expect(defaults.macdSignal, 9);
    expect(defaults.selectedOverlay, IndicatorId.ma);
    expect(defaults.visibleMaPeriods, [5, 10, 20]);
    expect(defaults.panes, [IndicatorId.vol]);
    expect(defaults.isValid, isTrue);

    final decoded = KlineIndicatorSettings.decode(defaults.encode());
    expect(decoded, defaults);
    expect(decoded.hashCode, defaults.hashCode);
  });

  test('v2 参数、主图单选与有序副图均可编码往返', () {
    final settings = KlineIndicatorSettings(
      params: {
        IndicatorId.ma: IndicatorParams({
          'periods': [8, 3],
        }),
        IndicatorId.macd: IndicatorParams({
          'fast': 10,
          'slow': 17,
          'signal': 5,
        }),
        IndicatorId.rsi: IndicatorParams({
          'periods': [9, 12],
        }),
      },
      selectedOverlay: IndicatorId.ema,
      visibleMaPeriods: [8],
      panes: const [IndicatorId.rsi, IndicatorId.macd],
    ).normalized();
    final decoded = KlineIndicatorSettings.decode(settings.encode());
    expect(decoded, settings);
    expect(decoded.maPeriods, [3, 8]);
    expect(decoded.selectedOverlay, IndicatorId.ema);
    expect(decoded.panes, [IndicatorId.rsi, IndicatorId.macd]);
    expect(decoded.paramsOf(IndicatorId.rsi).intsOf('periods'), [9, 12]);
    expect(decoded.paramsOf(IndicatorId.macd).intOf('slow'), 17);

    final json = jsonDecode(settings.encode()) as Map<String, dynamic>;
    expect(json['v'], 2);
    expect((json['params'] as Map).keys.length, IndicatorId.values.length);
    expect(json['selectedOverlay'], 'ema');
    expect(json['panes'], ['rsi', 'macd']);
  });

  test('非法参数被判无效', () {
    final badMa = KlineIndicatorSettings(
      params: {
        IndicatorId.ma: IndicatorParams({
          'periods': [1],
        }),
      },
    );
    expect(badMa.isValid, isFalse);
    expect(badMa.validate().single.field, 'periods');
    expect(badMa.validate().single.code, IndicatorParamIssueCode.outOfRange);

    final badMacd = KlineIndicatorSettings(
      params: {
        IndicatorId.macd: IndicatorParams({
          'fast': 30,
          'slow': 20,
          'signal': 9,
        }),
      },
    );
    expect(badMacd.isValid, isFalse);
    expect(badMacd.validate().single.field, 'slow');
    expect(
      badMacd.validate().single.code,
      IndicatorParamIssueCode.slowNotGreaterThanFast,
    );

    final badRsi = KlineIndicatorSettings(
      params: {
        IndicatorId.rsi: IndicatorParams({
          'periods': [0],
        }),
      },
    );
    expect(badRsi.isValid, isFalse);
  });

  test('normalized 排序去重、过滤越界并截断副图', () {
    final normalized = KlineIndicatorSettings(
      params: {
        IndicatorId.ma: IndicatorParams({
          'periods': [60, 5, 20, 5, 10],
        }),
      },
      selectedOverlay: IndicatorId.rsi,
      visibleMaPeriods: const [99, 10, 5, 5],
      panes: const [
        IndicatorId.macd,
        IndicatorId.ma,
        IndicatorId.macd,
        IndicatorId.kdj,
        IndicatorId.rsi,
        IndicatorId.vol,
      ],
    ).normalized();
    expect(normalized.maPeriods, [5, 10, 20, 60]);
    expect(normalized.visibleMaPeriods, [5, 10]);
    // 副图单选不能作为主图叠加；非叠加指标被清空。
    expect(normalized.selectedOverlay, isNull);
    // 非副图（MA）与重复项被过滤，最多保留前两个。
    expect(normalized.panes, [IndicatorId.macd, IndicatorId.kdj]);
  });

  test('v1 设置无损迁移参数并切换到 v2 默认布局', () {
    final decoded = KlineIndicatorSettings.decode(
      '{"ma":[8,3,3],"macd":[10,17,5]}',
    );
    expect(decoded.selectedOverlay, IndicatorId.ma);
    expect(decoded.maPeriods, [3, 8]);
    expect(decoded.visibleMaPeriods, [3, 8]);
    expect(decoded.panes, [IndicatorId.vol]);
    expect(decoded.paramsOf(IndicatorId.macd).values, {
      'fast': 10,
      'slow': 17,
      'signal': 5,
    });
  });

  test('v1 旧默认四条均线收敛为 5/10/20', () {
    final decoded = KlineIndicatorSettings.decode(
      '{"ma":[5,10,20,60],"macd":[12,26,9]}',
    );
    expect(decoded.maPeriods, [5, 10, 20]);
    expect(decoded.visibleMaPeriods, [5, 10, 20]);
  });

  test('解码失败、缺字段或损坏的 v2 回落默认与安全子集', () {
    expect(
      KlineIndicatorSettings.decode('not json'),
      KlineIndicatorSettings.defaults,
    );
    expect(
      KlineIndicatorSettings.decode('{"other":1}'),
      KlineIndicatorSettings.defaults,
    );
    expect(
      KlineIndicatorSettings.decode(null),
      KlineIndicatorSettings.defaults,
    );
    expect(
      KlineIndicatorSettings.decode('{"ma":[5],"macd":[12,26]}'),
      KlineIndicatorSettings.defaults,
    );

    final decoded = KlineIndicatorSettings.decode(
      '{"v":2,"selectedOverlay":"rsi","visibleMaPeriods":[5,99],'
      '"panes":["macd","ma","macd","kdj","rsi","vol"]}',
    );
    expect(decoded.selectedOverlay, isNull);
    expect(decoded.visibleMaPeriods, [5]);
    expect(decoded.panes, [IndicatorId.macd, IndicatorId.kdj]);
    expect(decoded.paramsOf(IndicatorId.ma).intsOf('periods'), [5, 10, 20]);
  });

  test('显式无主图叠加可往返', () {
    final settings = KlineIndicatorSettings.defaults.copyWith(
      clearOverlay: true,
    );
    final decoded = KlineIndicatorSettings.decode(settings.encode());
    expect(decoded.selectedOverlay, isNull);
    expect(decoded, settings);
  });
}
