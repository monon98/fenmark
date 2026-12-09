import 'package:fin_pulse/core/models/instrument.dart';
import 'package:fin_pulse/core/models/kline.dart';
import 'package:fin_pulse/core/models/quote.dart';
import 'package:fin_pulse/core/models/special_market.dart';
import 'package:fin_pulse/core/models/valuation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Quote', () {
    test('解析完整字段并派生涨跌方向', () {
      final quote = Quote.fromJson(<String, dynamic>{
        'thscode': '600519.SH',
        'ticker': '600519',
        'timestamp': 1700000000000,
        'last_price': 1688.5,
        'price_change': -8.5,
        'price_change_ratio_pct': -0.5,
        'open_price': 1690,
        'high_price': 1700,
        'low_price': 1680,
        'prev_price': 1697,
        'volume': 1234,
        'turnover': 2.1e9,
        'cached_at': 1700000001000,
        'stale': true,
      });

      expect(quote.lastPrice, 1688.5);
      expect(quote.isDown, isTrue);
      expect(quote.isUp, isFalse);
      expect(quote.stale, isTrue);
      expect(quote.asOf, DateTime.fromMillisecondsSinceEpoch(1700000000000));
      expect(quote.copyWith(stale: false).stale, isFalse);
      expect(quote.copyWith(lastPrice: 1700).lastPrice, 1700);
    });

    test('缺字段时价格为空、asOf 为空、字符串数字容错', () {
      final quote = Quote.fromJson(<String, dynamic>{'last_price': '10.5'});

      expect(quote.thscode, '');
      expect(quote.lastPrice, 10.5);
      expect(quote.priceChange, isNull);
      expect(quote.isUp, isFalse);
      expect(quote.isDown, isFalse);
      expect(quote.asOf, isNull);
    });
  });

  group('Kline', () {
    test('解析并补全周期/复权默认值', () {
      final bar = Kline.fromJson(<String, dynamic>{
        'date_ms': 1700000000000,
        'open_price': 10,
        'high_price': 11,
        'low_price': 9.5,
        'close_price': 10.8,
        'volume': 1000,
        'turnover': 10800,
      });

      expect(bar.dateMs, 1700000000000);
      expect(bar.openPrice, 10.0);
      expect(bar.closePrice, 10.8);
      expect(bar.interval, KlineInterval.day);
      expect(bar.adjust, AdjustType.forward);

      final weekly = bar.copyWith(
        thscode: '600519.SH',
        interval: KlineInterval.week,
        adjust: AdjustType.none,
      );
      expect(weekly.thscode, '600519.SH');
      expect(weekly.interval, KlineInterval.week);
      expect(weekly.adjust, AdjustType.none);
    });

    test('周期与复权的 wire 解析容错', () {
      expect(KlineInterval.fromWire('1w'), KlineInterval.week);
      expect(KlineInterval.fromWire('1mo'), KlineInterval.month);
      expect(KlineInterval.fromWire('bogus'), KlineInterval.day);
      expect(AdjustType.fromWire('backward'), AdjustType.backward);
      expect(AdjustType.fromWire(null), AdjustType.forward);
    });
  });

  group('Instrument', () {
    test('服务端 asset_type 映射到内部枚举', () {
      expect(AssetType.fromWire('a-share'), AssetType.stock);
      expect(AssetType.fromWire('a-share-index'), AssetType.marketIndex);
      expect(AssetType.fromWire('index'), AssetType.marketIndex);
      expect(AssetType.fromWire('fund-etf'), AssetType.fund);
      expect(AssetType.fromWire('fund-reits'), AssetType.fund);
      expect(AssetType.fromWire('futures-commodity-index'), AssetType.futures);
      expect(AssetType.fromWire('options'), AssetType.option);
      expect(AssetType.fromWire('bond'), AssetType.bond);
      expect(AssetType.fromWire('mystery'), AssetType.unknown);
    });

    test('解析字段并派生纯代码', () {
      final instrument = Instrument.fromJson(<String, dynamic>{
        'thscode': '600519.SH',
        'name': '贵州茅台',
        'exchange': 'SH',
        'asset_type': 'a-share',
        'currency': 'CNY',
        'list_date': '2001-08-27',
        'updated_at': 1700000000000,
      });

      expect(instrument.plainTicker, '600519');
      expect(instrument.assetType, AssetType.stock);
      expect(instrument.currency, 'CNY');
      expect(instrument.listDate, '2001-08-27');
      expect(instrument.copyWith(name: '茅台').name, '茅台');
    });
  });

  group('Instrument.typeLabel', () {
    Instrument of(String raw, {String code = '510300.SH'}) =>
        Instrument.fromJson({'thscode': code, 'name': '测试', 'asset_type': raw});

    test('细分基金/指数类型', () {
      expect(of('fund-etf').typeLabel, 'ETF');
      expect(of('fund-lof').typeLabel, 'LOF');
      expect(of('fund-otc', code: '012619.OF').typeLabel, '场外基金');
      expect(of('fund-reits').typeLabel, 'REITs');
      expect(of('a-share-index', code: '885000.TI').typeLabel, '指数');
      expect(of('a-share', code: '600519.SH').typeLabel, 'A股');
      expect(of('unknown-thing').typeLabel, '其他');
    });
  });

  group('AuctionSnapshot.isReady', () {
    AuctionSnapshot snapshot(String status) => AuctionSnapshot.fromJson({
      'timestamp': 1,
      'auction_phase': 'closed',
      'data_status': status,
      'total': 1,
      'item': [
        {'thscode': '600519.SH', 'name': '贵州茅台', 'auction_price': 1518.0},
      ],
    });

    test('终态 final / 实时 live / 空状态都视为就绪', () {
      expect(snapshot('final').isReady, isTrue);
      expect(snapshot('final').items.single.thscode, '600519.SH');
      expect(snapshot('live').isReady, isTrue);
      expect(snapshot('ready').isReady, isTrue);
      expect(snapshot('').isReady, isTrue);
    });

    test('明确的未生成状态不算就绪', () {
      expect(snapshot('pending').isReady, isFalse);
      expect(snapshot('empty').isReady, isFalse);
    });
  });

  group('Valuation', () {
    test('任一指标存在即可展示，全部缺失为 false', () {
      final full = Valuation.fromJson(<String, dynamic>{
        'thscode': '600519.SH',
        'pe_ttm': 28.4,
        'pe_mrq': 28.1,
        'pb_mrq': 9.1,
        'ps_ttm': 9.8,
        'pcf_ttm': 27.3,
      });
      expect(full.hasAnyMetric, isTrue);
      expect(full.peTtm, 28.4);

      final empty = Valuation.fromJson(<String, dynamic>{
        'thscode': '000001.SZ',
      });
      expect(empty.hasAnyMetric, isFalse);
      expect(empty.peTtm, isNull);
    });
  });
}
