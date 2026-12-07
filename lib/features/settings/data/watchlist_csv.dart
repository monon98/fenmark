import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/data/watchlist_repository.dart';

import 'export_saver.dart';

/// 自选股 CSV 导出（纯函数 + 落盘两步，便于单测覆盖格式与转义）。
///
/// 列顺序与同花顺/东方财富导出的自选表接近，方便用户直接粘进 Excel。
/// 首行写 UTF-8 BOM，否则 Windows Excel 打开中文列名会乱码。
const List<String> watchlistCsvHeader = [
  '代码',
  '名称',
  '最新价',
  '涨跌额',
  '涨跌幅(%)',
  '成交量',
  '成交额',
  '数据时间',
];

/// 生成 CSV 文本（含 BOM，`CRLF` 换行符合 RFC 4180）。
String buildWatchlistCsv(List<WatchlistEntry> entries) {
  final rows = <List<String>>[watchlistCsvHeader];
  for (final entry in entries) {
    final quote = entry.quote;
    rows.add([
      entry.thscode,
      entry.label,
      _num(quote?.lastPrice, 2),
      _num(quote?.priceChange, 2),
      _num(quote?.priceChangeRatioPct, 2),
      _num(quote?.volume, 0),
      _num(quote?.turnover, 2),
      _time(quote?.timestamp),
    ]);
  }
  final buffer = StringBuffer('\uFEFF');
  for (final row in rows) {
    buffer.write(row.map(_escape).join(','));
    buffer.write('\r\n');
  }
  return buffer.toString();
}

/// 导出文件名：`fin_pulse_watchlist_20261203_2359.csv`。
String watchlistCsvFileName(DateTime now) {
  String two(int v) => v.toString().padLeft(2, '0');
  return 'fin_pulse_watchlist_${now.year}${two(now.month)}${two(now.day)}'
      '_${two(now.hour)}${two(now.minute)}.csv';
}

/// 生成 CSV 后写到用户可见的「下载」目录，返回保存结果供 UI 展示。
///
/// 临时文件先落在系统临时目录，再由 [saveExportToUserFolder] 搬到用户目录，
/// 避免直接把半截文件暴露在下载目录里。
Future<SavedExport> writeWatchlistCsv(List<WatchlistEntry> entries) async {
  final temp = await getTemporaryDirectory();
  final fileName = watchlistCsvFileName(DateTime.now());
  final tempFile = File(p.join(temp.path, fileName));
  await tempFile.writeAsString(buildWatchlistCsv(entries), encoding: utf8);
  return saveExportToUserFolder(
    sourcePath: tempFile.path,
    fileName: fileName,
    mimeType: 'text/csv',
  );
}

String _num(double? value, int decimals) {
  if (value == null || value.isNaN || value.isInfinite) {
    return '';
  }
  return value.toStringAsFixed(decimals);
}

String _time(int? timestamp) {
  if (timestamp == null || timestamp <= 0) {
    return '';
  }
  final d = DateTime.fromMillisecondsSinceEpoch(timestamp);
  String two(int v) => v.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)} '
      '${two(d.hour)}:${two(d.minute)}:${two(d.second)}';
}

/// RFC 4180：含逗号、双引号、换行的字段必须整段加引号，内部引号翻倍。
String _escape(String value) {
  if (value.contains(',') ||
      value.contains('"') ||
      value.contains('\n') ||
      value.contains('\r')) {
    return '"${value.replaceAll('"', '""')}"';
  }
  return value;
}
