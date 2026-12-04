// 真实接口契约冒烟：用真实 Key 把 App 依赖的端点各打一次，核对 code 与关键字段。
//
// 用法（Key 只放环境变量，不落盘、不入库）：
//   HITHINK_API_KEY=sk-xxx dart tool/api_contract_check.dart
//
// 已知限制会被标成 LIMIT（不算失败）：
//   - 指数历史只支持 1d → code=1003（docs/unsupported-features.md U-1）
//   - 分时 intraday 仅同花顺 AI 客户端 → code=2004（U-3）
import 'dart:convert';
import 'dart:io';

const String _base = 'https://fuyao.aicubes.cn';

void main(List<String> args) async {
  final key = Platform.environment['HITHINK_API_KEY']?.trim() ?? '';
  if (key.isEmpty) {
    stderr.writeln('缺少 HITHINK_API_KEY 环境变量（不要写进仓库）。');
    exit(2);
  }
  final now = DateTime.now().millisecondsSinceEpoch;
  final start = now - 200 * 24 * 3600 * 1000;

  final checks = <_Check>[
    _Check('A股快照', '/api/a-share/prices/snapshot', {'thscodes': '600519.SH'}),
    _Check('指数快照', '/api/a-share-index/prices/snapshot', {
      'thscodes': '000001.SH,000300.SH',
    }),
    _Check('单标的日K', '/api/a-share/prices/historical', {
      'thscode': '600519.SH',
      'interval': '1d',
      'start': '$start',
      'end': '$now',
      'adjust': 'forward',
    }),
    _Check('批量周K', '/api/a-share/prices/historical-batch', {
      'thscodes': '600519.SH,000001.SZ',
      'interval': '1w',
      'start': '$start',
      'end': '$now',
    }),
    _Check('估值', '/api/a-share/valuations/snapshot', {
      'thscodes': '600519.SH,000001.SZ',
    }),
    _Check('标的搜索', '/api/meta/tickers/search', {'q': '茅台', 'limit': '3'}),
    _Check('指数周K（预期不支持）', '/api/a-share-index/prices/historical', {
      'thscode': '000300.SH',
      'interval': '1w',
      'start': '$start',
      'end': '$now',
    }, expectedCode: 1003),
    _Check('分时（预期仅 AI 客户端）', '/api/a-share/high-frequency/intraday', {
      'thscode': '600519.SH',
    }, expectedCode: 2004),
  ];

  var failed = 0;
  for (final check in checks) {
    final result = await _get(check.path, check.query, key);
    final ok = check.expectedCode == null
        ? result.code == 0
        : result.code == check.expectedCode;
    if (!ok) {
      failed++;
    }
    final tag = check.expectedCode == null
        ? (ok ? 'PASS' : 'FAIL')
        : (ok ? 'LIMIT' : 'FAIL');
    stdout.writeln(
      '[$tag] ${check.name}: code=${result.code} '
      '${result.message.isEmpty ? '' : '(${result.message})'}',
    );
    if (check.expectedCode == null && result.code == 0) {
      final keys = result.data is Map
          ? (result.data as Map).keys.take(6).join(',')
          : (result.data is List
                ? 'list(${(result.data as List).length})'
                : '');
      if (keys.isNotEmpty) {
        stdout.writeln('        data keys: $keys');
      }
    }
  }
  stdout.writeln(failed == 0 ? '\n全部通过（含已知限制）' : '\n$failed 项失败');
  exit(failed == 0 ? 0 : 1);
}

class _Check {
  const _Check(this.name, this.path, this.query, {this.expectedCode});

  final String name;
  final String path;
  final Map<String, String> query;

  /// 已知限制对应的业务码；非空时不要求 code=0。
  final int? expectedCode;
}

class _Result {
  const _Result(this.code, this.message, this.data);

  final int code;
  final String message;
  final Object? data;
}

Future<_Result> _get(String path, Map<String, String> query, String key) async {
  final uri = Uri.parse('$_base$path').replace(queryParameters: query);
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
  try {
    final request = await client.getUrl(uri);
    request.headers
      ..set('X-api-key', key)
      ..set('Accept', 'application/json');
    final response = await request.close();
    final body = await response.transform(utf8.decoder).join();
    final json = jsonDecode(body) as Map<String, dynamic>;
    return _Result(
      (json['code'] as num?)?.toInt() ?? -1,
      json['message'] as String? ?? '',
      json['data'],
    );
  } catch (e) {
    return _Result(-1, '请求异常：$e', null);
  } finally {
    client.close(force: true);
  }
}
