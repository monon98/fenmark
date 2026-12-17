import 'package:fenmark/core/data/watchlist_repository.dart';
import 'package:fenmark/core/models/instrument.dart';
import 'package:fenmark/core/models/quote.dart';
import 'package:fenmark/features/settings/data/watchlist_csv.dart';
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
        'fenmark_watchlist_20260105_0907.csv',
      );
    });
  });

  group('parseWatchlistCsv', () {
    test('读取代码与名称列，支持 BOM、引号和 CRLF', () {
      const csv =
          '\uFEFF代码,名称,最新价\r\n'
          '600519.sh,"贵州茅台, 特殊",1523.46\r\n'
          '000001.SZ,平安银行,\r\n';
      final parsed = parseWatchlistCsv(csv);
      expect(parsed.invalidRows, 0);
      expect(parsed.duplicateRows, 0);
      expect(parsed.rows, hasLength(2));
      expect(parsed.rows[0].thscode, '600519.SH');
      expect(parsed.rows[0].name, '贵州茅台, 特殊');
      expect(parsed.rows[1].thscode, '000001.SZ');
      expect(parsed.rows[1].name, '平安银行');
    });

    test('列顺序可变，支持英文表头', () {
      const csv = 'Name,Code\n贵州茅台,600519.SH\n';
      final parsed = parseWatchlistCsv(csv);
      expect(parsed.rows.single.thscode, '600519.SH');
      expect(parsed.rows.single.name, '贵州茅台');
    });

    test('跳过文件内重复与无效行并计数', () {
      const csv =
          '代码,名称\n'
          '600519.SH,贵州茅台\n'
          '600519.sh,重复\n'
          ',空代码\n'
          '600519,缺少后缀\n'
          '000001.SZ,平安银行\n';
      final parsed = parseWatchlistCsv(csv);
      expect(parsed.rows.map((row) => row.thscode), ['600519.SH', '000001.SZ']);
      expect(parsed.duplicateRows, 1);
      expect(parsed.invalidRows, 2);
    });

    test('缺少代码列或只有空表头时抛 FormatException', () {
      expect(
        () => parseWatchlistCsv('名称,最新价\n贵州茅台,1523\n'),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('代码'),
          ),
        ),
      );
      expect(() => parseWatchlistCsv('\uFEFF\n'), throwsFormatException);
    });

    test('按代码推断导入类别', () {
      expect(watchlistImportCategory('600519.SH'), AssetType.stock);
      expect(watchlistImportCategory('000300.SH'), AssetType.marketIndex);
      expect(watchlistImportCategory('161725.OF'), AssetType.fund);
    });
  });
}
