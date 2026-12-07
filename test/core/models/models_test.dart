import 'package:fin_pulse/core/models/instrument.dart';
import 'package:fin_pulse/core/models/kline.dart';
import 'package:fin_pulse/core/models/quote.dart';
import 'package:fin_pulse/core/models/special_market.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Instrument.typeLabel 细分基金/指数类型', () {
    Instrument of(String raw, {String code = '510300.SH'}) =>
        Instrument.fromJson({'thscode': code, 'name': '测试', 'asset_type': raw});
    expect(of('fund-etf').typeLabel, 'ETF');
    expect(of('fund-lof').typeLabel, 'LOF');
    expect(of('fund-otc', code: '012619.OF').typeLabel, '场外基金');
    expect(of('fund-reits').typeLabel, 'REITs');
    expect(of('a-share-index', code: '885000.TI').typeLabel, '指数');
    expect(of('a-share', code: '600519.SH').typeLabel, 'A股');
    expect(of('unknown-thing').typeLabel, '其他');
  });

  group('Quote.fromJson', () {
    test('解析接口原始字段', () {
      final quote = Quote.fromJson({
        'thscode': '600519.SH',
        'ticker': '600519',
        'timestamp': 1700000000000,
        'last_price': 1688.88,
        'price_change': 12.34,
        'price_change_ratio_pct': 0.74,
        'open_price': 1670.0,
        'high_price': 1690.0,
        'low_price': 1665.0,
        'prev_price': 1676.54,
        'volume': 123456,
        'turnover': 2.08e9,
      });

      expect(quote.thscode, '600519.SH');
      expect(quote.lastPrice, 1688.88);
      expect(quote.priceChangeRatioPct, 0.74);
      expect(quote.isUp, isTrue);
      expect(quote.asOf, DateTime.fromMillisecondsSinceEpoch(1700000000000));
    });

    test('数值以字符串返回时仍可解析', () {
      final quote = Quote.fromJson({
        'thscode': '000001.SZ',
        'last_price': '11.5',
        'price_change': '-0.2',
      });

      expect(quote.lastPrice, 11.5);
      expect(quote.isDown, isTrue);
    });

    test('缺失字段保持 null 不抛异常', () {
      final quote = Quote.fromJson({'thscode': '000001.SZ'});
      expect(quote.lastPrice, isNull);
      expect(quote.isUp, isFalse);
      expect(quote.isDown, isFalse);
    });
  });

  group('Kline / Instrument', () {
    test('K 线枚举按 wire 值兼容', () {
      final bar = Kline.fromJson({
        'thscode': '600519.SH',
        'interval': '1w',
        'adjust': 'backward',
        'date_ms': 1700000000000,
        'open_price': 10,
        'close_price': 11,
      });

      expect(bar.interval, KlineInterval.week);
      expect(bar.adjust, AdjustType.backward);
      expect(bar.isUp, isTrue);
    });

    test('服务端 asset_type 短横线写法映射正确', () {
      expect(AssetType.fromWire('a-share'), AssetType.stock);
      expect(AssetType.fromWire('a-share-index'), AssetType.marketIndex);
      expect(AssetType.fromWire('fund-etf'), AssetType.fund);
      expect(AssetType.fromWire('futures-commodity-index'), AssetType.futures);
      expect(AssetType.fromWire('unknown-type'), AssetType.unknown);
    });

    test('Instrument 派生字段', () {
      const instrument = Instrument(thscode: '600519.SH', name: '贵州茅台');
      expect(instrument.plainTicker, '600519');
      expect(instrument.displayCode, '600519.SH');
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
}
