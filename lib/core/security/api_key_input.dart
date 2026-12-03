/// API Key 输入清洗：兼容从控制台 / 文档 / 聊天工具复制时带入的
/// 换行、空白行与首尾引号。
///
/// - 纯函数、无 IO，不做合法性校验（长度与有效性以页面 / 服务端为准）。
/// - 只在「粘贴」与「提交」时调用，避免逐字符格式化导致光标跳动。
abstract final class ApiKeyInput {
  /// 常见中英文引号，复制时可能成对或单侧出现。
  static const String _quotes = '"\'`“”‘’';

  /// 清洗规则：
  /// 1. 按换行拆分，逐行 `trim()`；
  /// 2. 丢弃空行后无分隔拼接（兼容长 Key 被换行折断的情况）；
  /// 3. 去掉首尾引号并再次 `trim()`。
  static String normalize(String raw) {
    final lines = raw
        .split(RegExp(r'\r\n|\r|\n'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList(growable: false);
    if (lines.isEmpty) {
      return '';
    }
    return _stripQuotes(lines.join()).trim();
  }

  /// 去掉首尾任意引号字符（可能是单侧，如只复制到开头引号）。
  static String _stripQuotes(String value) {
    var start = 0;
    var end = value.length;
    while (start < end && _quotes.contains(value[start])) {
      start++;
    }
    while (end > start && _quotes.contains(value[end - 1])) {
      end--;
    }
    return value.substring(start, end);
  }
}
