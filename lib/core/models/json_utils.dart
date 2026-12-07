/// JSON 容错解析工具：服务端可能把数值返回为 `num` / `String` / `null`，
/// 模型层统一走这里，避免每个 `fromJson` 重复写类型判断。
library;

double? asDouble(Object? value) {
  if (value == null) {
    return null;
  }
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse(value.toString());
}

int? asInt(Object? value) {
  if (value == null) {
    return null;
  }
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(value.toString());
}

String? asString(Object? value) {
  if (value == null) {
    return null;
  }
  final text = value.toString().trim();
  return text.isEmpty ? null : text;
}

bool asBool(Object? value, {bool fallback = false}) {
  if (value is bool) {
    return value;
  }
  if (value is num) {
    return value != 0;
  }
  if (value is String) {
    return value == 'true' || value == '1';
  }
  return fallback;
}

/// 宽松取对象：非 Map 返回 null。
Map<String, Object?>? asMap(Object? value) {
  if (value is Map) return Map<String, Object?>.from(value);
  return null;
}

/// 宽松取字符串列表：忽略非字符串与空字符串。
List<String> asStringList(Object? value) {
  if (value is List) {
    return [
      for (final item in value)
        if (asString(item) != null) asString(item)!,
    ];
  }
  return const <String>[];
}

/// 取 Map 里第一个非空值（兼容 `item` / `list` / `records` 等键名差异）。
List<Map<String, dynamic>> asMapList(Object? value) {
  if (value is List) {
    return value
        .whereType<Map>()
        .map(Map<String, dynamic>.from)
        .toList(growable: false);
  }
  return const <Map<String, dynamic>>[];
}
