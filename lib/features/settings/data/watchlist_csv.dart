import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../../core/config/market_indices.dart';
import '../../../core/data/watchlist_repository.dart';
import '../../../core/models/instrument.dart';
import '../../../l10n/l10n.dart';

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

/// 导出文件名：`fenmark_watchlist_20261203_2359.csv`。
String watchlistCsvFileName(DateTime now) {
  String two(int v) => v.toString().padLeft(2, '0');
  return 'fenmark_watchlist_${now.year}${two(now.month)}${two(now.day)}'
      '_${two(now.hour)}${two(now.minute)}.csv';
}

/// CSV 导入解析出的一行自选。
class WatchlistCsvRow {
  const WatchlistCsvRow({required this.thscode, required this.name});

  final String thscode;
  final String name;
}

/// 自选 CSV 解析结果：有效代码 + 跳过统计。
class WatchlistCsvImport {
  const WatchlistCsvImport({
    required this.rows,
    required this.invalidRows,
    required this.duplicateRows,
  });

  final List<WatchlistCsvRow> rows;

  /// 代码为空或不符合 thscode 格式的行数。
  final int invalidRows;

  /// 文件内重复出现、只保留首次的代码行数。
  final int duplicateRows;
}

final RegExp _thscodePattern = RegExp(r'^[A-Z0-9_]+(\.[A-Z0-9_]+)+$');

/// 解析自选 CSV：只依赖「代码」列（名称列可选），支持 BOM、引号与 CRLF。
///
/// 表头缺失或没有「代码」列时抛 [FormatException]，由页面提示用户。
WatchlistCsvImport parseWatchlistCsv(String content) {
  final rows = _parseCsvRows(content);
  if (rows.isEmpty) {
    throw FormatException(L10n.current.settingsCsvEmpty);
  }
  final header = rows.first.map((cell) => cell.trim().toLowerCase()).toList();
  var codeIndex = header.indexOf('代码');
  if (codeIndex < 0) {
    codeIndex = header.indexWhere(
      (cell) => cell == 'thscode' || cell == 'code' || cell == '证券代码',
    );
  }
  if (codeIndex < 0) {
    throw FormatException(L10n.current.settingsCsvMissingCodeColumn);
  }
  final nameIndex = header.indexWhere(
    (cell) => cell == '名称' || cell == 'name' || cell == '证券名称',
  );

  final parsed = <WatchlistCsvRow>[];
  final seen = <String>{};
  var invalidRows = 0;
  var duplicateRows = 0;
  for (final row in rows.skip(1)) {
    final rawCode = codeIndex < row.length ? row[codeIndex].trim() : '';
    if (rawCode.isEmpty) {
      invalidRows++;
      continue;
    }
    final code = rawCode.toUpperCase();
    if (!_thscodePattern.hasMatch(code)) {
      invalidRows++;
      continue;
    }
    if (!seen.add(code)) {
      duplicateRows++;
      continue;
    }
    final name = nameIndex >= 0 && nameIndex < row.length
        ? row[nameIndex].trim()
        : '';
    parsed.add(WatchlistCsvRow(thscode: code, name: name));
  }
  return WatchlistCsvImport(
    rows: parsed,
    invalidRows: invalidRows,
    duplicateRows: duplicateRows,
  );
}

/// 导入时按代码后缀推断自选类别（场外基金 / 指数 / 其余按 A 股）。
///
/// 与自选仓库的兜底分类保持一致，只用于占位标的与分组兜底。
AssetType watchlistImportCategory(String thscode) {
  final code = thscode.trim().toUpperCase();
  if (code.endsWith('.OF')) {
    return AssetType.fund;
  }
  if (isMarketIndexCode(code)) {
    return AssetType.marketIndex;
  }
  return AssetType.stock;
}

/// 把解析结果写入自选仓库：跳过当前列表已有代码并返回统计。
class WatchlistCsvApplyResult {
  const WatchlistCsvApplyResult({
    required this.added,
    required this.skippedExisting,
  });

  final int added;
  final int skippedExisting;
}

/// 按给定分组（默认当前激活分组）导入自选代码。
Future<WatchlistCsvApplyResult> applyWatchlistCsv({
  required WatchlistRepository repository,
  required WatchlistCsvImport parsed,
  int? listId,
}) async {
  final existing = (await repository.listCodes()).toSet();
  var added = 0;
  var skipped = 0;
  for (final row in parsed.rows) {
    if (existing.contains(row.thscode)) {
      skipped++;
      continue;
    }
    await repository.add(
      row.thscode,
      name: row.name.isEmpty ? null : row.name,
      category: watchlistImportCategory(row.thscode),
      listId: listId,
    );
    existing.add(row.thscode);
    added++;
  }
  return WatchlistCsvApplyResult(added: added, skippedExisting: skipped);
}

/// 轻量 RFC 4180 解析：支持引号内逗号/换行、双引号转义与 CRLF / LF。
List<List<String>> _parseCsvRows(String input) {
  final text = input.startsWith('\uFEFF') ? input.substring(1) : input;
  final rows = <List<String>>[];
  var row = <String>[];
  final field = StringBuffer();
  var inQuotes = false;

  void endRow() {
    row.add(field.toString());
    field.clear();
    if (row.any((value) => value.trim().isNotEmpty)) {
      rows.add(row);
    }
    row = <String>[];
  }

  for (var i = 0; i < text.length; i++) {
    final char = text[i];
    if (inQuotes) {
      if (char == '"') {
        if (i + 1 < text.length && text[i + 1] == '"') {
          field.write('"');
          i++;
        } else {
          inQuotes = false;
        }
      } else {
        field.write(char);
      }
      continue;
    }
    if (char == '"' && field.isEmpty) {
      inQuotes = true;
      continue;
    }
    if (char == ',') {
      row.add(field.toString());
      field.clear();
      continue;
    }
    if (char == '\r' || char == '\n') {
      if (char == '\r' && i + 1 < text.length && text[i + 1] == '\n') {
        i++;
      }
      endRow();
      continue;
    }
    field.write(char);
  }
  if (field.isNotEmpty || row.isNotEmpty) {
    endRow();
  }
  return rows;
}

/// 生成 CSV 后弹系统保存框让用户选择位置，返回保存结果供 UI 展示。
///
/// 临时文件先落在系统临时目录，再由 [saveExportAs] 写入用户选择的位置，
/// 避免直接把半截文件暴露在目标目录里。
Future<SavedExport> writeWatchlistCsv(
  List<WatchlistEntry> entries, {
  ExportSaveDialog? saveDialog,
}) async {
  final temp = await getTemporaryDirectory();
  final fileName = watchlistCsvFileName(DateTime.now());
  final tempFile = File(p.join(temp.path, fileName));
  await tempFile.writeAsString(buildWatchlistCsv(entries), encoding: utf8);
  return saveExportAs(
    sourcePath: tempFile.path,
    fileName: fileName,
    saveDialog: saveDialog,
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
