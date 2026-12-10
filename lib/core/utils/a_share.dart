/// 是否为 A 股代码（`600000.SH` / `000001.SZ` / `430047.BJ`）。
final RegExp _aSharePattern = RegExp(r'^\d{6}\.(SH|SZ|BJ)$');

bool isAShareThscode(String? thscode) {
  final code = thscode?.trim().toUpperCase();
  return code != null && _aSharePattern.hasMatch(code);
}
