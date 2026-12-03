/// 敏感信息脱敏（`docs/security-privacy.md` §10）。
///
/// 约定：
/// - 纯 Dart 实现，无 IO、无第三方依赖，可安全用于日志 / 崩溃上报 / 错误提示。
/// - 只做展示层掩码，不改变原始值；原始值仍应只存在于安全存储与内存。
/// - 日志中禁止出现完整 API Key、手机号、邮箱，统一先过本类。
abstract final class Redact {
  /// 长度不足以保留前后可见字符时的兜底掩码。
  static const String _fallback = '***';

  /// 手机号 / API Key 中间的固定掩码长度。
  static const String _middle = '****';

  /// 邮箱正则：本地部分 + @ + 域名（宽松匹配，覆盖常见字符）。
  static final RegExp _emailPattern = RegExp(
    r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}',
  );

  /// 11 位手机号（`\b` 避免匹配到更长的数字串中间）。
  static final RegExp _phonePattern = RegExp(r'\b1[3-9]\d{9}\b');

  /// 疑似 API Key：连续 32 位以上的字母数字，且同时含字母和数字。
  static final RegExp _keyPattern = RegExp(r'[A-Za-z0-9]{32,}');

  /// API Key 掩码：保留前 3 位与后 4 位，中间固定 4 个 `*`。
  ///
  /// - `null` / 空串返回空串；
  /// - 去空白后长度 < 8（无法安全保留前后字符）整体返回 `***`。
  static String apiKey(String? key) {
    if (key == null) {
      return '';
    }
    final value = key.trim();
    if (value.isEmpty) {
      return '';
    }
    if (value.length < 8) {
      return _fallback;
    }
    return '${value.substring(0, 3)}$_middle'
        '${value.substring(value.length - 4)}';
  }

  /// 手机号掩码：保留前 3 位与后 4 位。
  ///
  /// 长度不足 8 位无法同时保留前后，整体返回 `***`。
  static String phone(String? s) {
    if (s == null) {
      return '';
    }
    final value = s.trim();
    if (value.isEmpty) {
      return '';
    }
    if (value.length < 8) {
      return _fallback;
    }
    return '${value.substring(0, 3)}$_middle'
        '${value.substring(value.length - 4)}';
  }

  /// 邮箱掩码：本地部分只保留首字符 + `***`，域名原样保留。
  ///
  /// 非法邮箱（无 `@`、缺本地部分或域名）整体返回 `***`。
  static String email(String? s) {
    if (s == null) {
      return '';
    }
    final value = s.trim();
    if (value.isEmpty) {
      return '';
    }
    final at = value.indexOf('@');
    if (at <= 0 || at == value.length - 1) {
      return _fallback;
    }
    final local = value.substring(0, at);
    final domain = value.substring(at);
    final first = String.fromCharCode(local.runes.first);
    return '$first***$domain';
  }

  /// 整段文本脱敏：依次替换邮箱、手机号、疑似 API Key。
  ///
  /// 顺序很重要：先替换邮箱，避免邮箱本地部分被当成疑似 Key 二次处理；
  /// 掩码结果只含 `*` 与字母数字片段，重复调用不会继续变化（幂等）。
  static String text(String s) {
    if (s.isEmpty) {
      return s;
    }
    var result = s.replaceAllMapped(_emailPattern, (m) => email(m[0]));
    result = result.replaceAllMapped(_phonePattern, (m) => phone(m[0]));
    result = result.replaceAllMapped(_keyPattern, (m) {
      final token = m[0]!;
      if (!_hasLetter(token) || !_hasDigit(token)) {
        // 纯字母 / 纯数字长串（如普通单词、流水号）不视为 Key。
        return token;
      }
      return _fallback;
    });
    return result;
  }

  static bool _hasLetter(String value) => RegExp('[A-Za-z]').hasMatch(value);

  static bool _hasDigit(String value) => RegExp(r'\d').hasMatch(value);
}
