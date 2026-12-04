/// 一条探针的结果（离线分析，不联网）。
class ProbeResult {
  const ProbeResult({
    required this.targetId,
    required this.description,
    required this.at,
    this.markerFound = false,
    this.emptyDataset = false,
    this.emptyReason,
    this.statusCode,
    this.code,
    this.message,
    this.error,
    this.risks = const <String>[],
    this.latencyMs = 0,
    this.sampleCount = 0,
  });

  final String targetId;
  final String description;
  final DateTime at;

  /// 是否取到「有内容的样本」（[ProbeTarget.markerKey] 至少出现一次且非空）。
  final bool markerFound;

  /// 返回 code=0 但没有可用数据（静默空数据，最容易被误认为正常）。
  final bool emptyDataset;
  final String? emptyReason;

  final int? statusCode;
  final int? code;
  final String? message;
  final String? error;
  final List<String> risks;
  final int latencyMs;
  final int sampleCount;

  bool get ok => error == null && code == 0 && markerFound;

  String get summary {
    if (error != null) return '失败：$error';
    if (code != 0) return '业务错误：code=$code ${message ?? ''}'.trim();
    if (emptyDataset) return '空数据：${emptyReason ?? '无样本'}';
    return markerFound ? '正常（样本 $sampleCount 条）' : '无数据';
  }

  Map<String, Object?> toJson() => {
    'target': targetId,
    'ok': ok,
    'summary': summary,
    'code': code,
    'message': message,
    'http_status': statusCode,
    'marker_found': markerFound,
    'empty_dataset': emptyDataset,
    'empty_reason': emptyReason,
    'sample_count': sampleCount,
    'latency_ms': latencyMs,
    'risks': risks,
    'at': at.toIso8601String(),
  };

  @override
  String toString() =>
      '[${ok ? 'OK  ' : 'WARN'}] $targetId：$summary'
      '${risks.isEmpty ? '' : '（${risks.join('、')}）'}';
}

/// 由一次响应分析出探针结果。
///
/// 判定为「正常」需要同时满足：无传输错误、`code == 0`、样本里能找到
/// [ProbeTarget.markerKey]。只有 `code == 0` 但集合为空时标记为**静默空数据**，
/// 它会单独出现在报告的风险栏里。
ProbeResult analyzeProbe({
  required String targetId,
  required String description,
  required String markerKey,
  Map<String, dynamic>? payload,
  int? statusCode,
  String? error,
  int latencyMs = 0,
  DateTime? at,
}) {
  final now = at ?? DateTime.now();
  final code = _asInt(payload?['code']);
  final message =
      payload?['message']?.toString() ?? payload?['msg']?.toString();
  final risks = <String>[];

  if (error != null) {
    risks.add(error);
  }
  if (statusCode != null) {
    if (statusCode == 400) risks.add('HTTP 400（URL 过长或参数非法）');
    if (statusCode == 403) risks.add('HTTP 403（鉴权失败：X-api-key 无效或未授权）');
    if (statusCode == 429) risks.add('HTTP 429（限流）');
    if (statusCode >= 500) risks.add('HTTP $statusCode（服务端异常）');
  }
  if (code != null && code != 0) {
    risks.add(_classifyBusinessCode(code, message));
  }

  final sampleCount = _countSamples(payload);
  final markerFound = payload != null && _findMarker(payload, markerKey);
  final emptyDataset = error == null && code == 0 && !markerFound;

  return ProbeResult(
    targetId: targetId,
    description: description,
    at: now,
    markerFound: markerFound,
    emptyDataset: emptyDataset,
    emptyReason: emptyDataset ? '返回 code=0，但样本里没有非空的 `$markerKey`' : null,
    statusCode: statusCode,
    code: code,
    message: message,
    error: error,
    risks: risks,
    latencyMs: latencyMs,
    sampleCount: sampleCount,
  );
}

String _classifyBusinessCode(int code, String? message) {
  switch (code) {
    case 1001 || 1002:
      return '业务码 $code（参数错误：代码/字段/分页参数可能非法）';
    case 1003 || 429:
      return '业务码 $code（限流，批量过大或频率过高）';
    case 2004:
      return '业务码 2004（端内专用接口，服务端不可调用）';
    default:
      return '业务码 $code${message == null ? '' : '（$message）'}';
  }
}

int? _asInt(Object? value) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value);
  return null;
}

/// 在整棵响应树里寻找 `<markerKey>` 且为非空值的样本。
bool _findMarker(Object? node, String markerKey) {
  if (node is Map) {
    final value = node[markerKey];
    if (value != null &&
        (value is! String || value.trim().isNotEmpty) &&
        value != 0) {
      return true;
    }
    return node.values.any((child) => _findMarker(child, markerKey));
  }
  if (node is List) {
    return node.any((child) => _findMarker(child, markerKey));
  }
  return false;
}

/// 统计 `data` 下最大的列表长度，作为「样本条数」。
int _countSamples(Map<String, dynamic>? payload) {
  if (payload == null) return 0;
  var max = 0;
  void walk(Object? node) {
    if (node is List) {
      if (node.length > max) max = node.length;
      for (final child in node) {
        walk(child);
      }
    } else if (node is Map) {
      for (final child in node.values) {
        walk(child);
      }
    }
  }

  walk(payload);
  return max;
}
