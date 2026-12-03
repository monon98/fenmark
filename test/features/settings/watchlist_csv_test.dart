import 'package:fin_pulse/core/data/watchlist_repository.dart';
import 'package:fin_pulse/core/models/quote.dart';
import 'package:fin_pulse/features/settings/data/watchlist_csv.dart';
import 'package:flutter_test/flutter_test.dart';

Quote _quote({
  double? last,
  double? change,
  double? pct,
  int? timestamp,
  double? volume,
  double? turnover,
}) {
  return Quote(
    thscode: '600519.SH',
    ticker: '600519',
    lastPrice: last,
    priceChange: change,
    priceChangeRatioPct: pct,
    timestamp: timestamp,
    volume: volume,
    turnover: turnover,
  );
}

void main() {
  group('buildWatchlistCsv', () {
    test('表头 + 数据行，价格保留两位小数', () {
      final csv = buildWatchlistCsv([
        WatchlistEntry(
          thscode: '600519.SH',
          name: '贵州茅台',
          quote: _quote(
            last: 1523.456,
            change: 12.3,
            pct: 0.8123,
            volume: 1234567,
            turnover: 1880000000.5,
            timestamp: DateTime(2026, 12, 3, 15, 0, 5).millisecondsSinceEpoch,
          ),
        ),
      ]);
      expect(
        csv.startsWith('\uFEFF代码,名称,最新价,涨跌额,涨跌幅(%),成交量,成交额,数据时间\r\n'),
        isTrue,
      );
      expect(
        csv.contains(
          '600519.SH,贵州茅台,1523.46,12.30,0.81,1234567,1880000000.50,2026-12-03 15:00:05',
        ),
        isTrue,
      );
    });

    test('缺失行情字段留空而非 NaN', () {
      final csv = buildWatchlistCsv([
        WatchlistEntry(thscode: '000001.SZ', name: '平安银行'),
        WatchlistEntry(
          thscode: '399001.SZ',
          name: '',
          quote: _quote(last: double.nan),
        ),
      ]);
      final rows = csv.split('\r\n');
      expect(rows[1], '000001.SZ,平安银行,,,,,,'); // 名称空则回退代码
      expect(rows[2], startsWith('399001.SZ,399001.SZ,,'));
    });

    test('逗号、引号、换行按 RFC 4180 转义', () {
      final csv = buildWatchlistCsv([
        WatchlistEntry(thscode: '600000.SH', name: '浦发 "银行", 特殊'),
      ]);
      expect(csv.contains('"浦发 ""银行"", 特殊"'), isTrue);
    });

    test('空自选只输出表头', () {
      final csv = buildWatchlistCsv(const []);
      final rows = csv
          .replaceFirst('\uFEFF', '')
          .split('\r\n')
          .where((row) => row.isNotEmpty)
          .toList();
      expect(rows, hasLength(1));
      expect(rows.single, watchlistCsvHeader.join(','));
    });

    test('文件名带年月日时分，可排序', () {
      expect(
        watchlistCsvFileName(DateTime(2026, 1, 5, 9, 7)),
        'fin_pulse_watchlist_20260105_0907.csv',
      );
    });
  });
}
