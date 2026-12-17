import 'package:intl/intl.dart';

import '../../l10n/l10n.dart';

/// 金融数值格式化（展示层唯一入口，禁止业务代码各写一套）。
abstract final class Fmt {
  static final NumberFormat _price = NumberFormat('#,##0.00');
  static final NumberFormat _priceHq = NumberFormat('#,##0.000');
  static final NumberFormat _int = NumberFormat('#,##0');
  static final DateFormat _dateTime = DateFormat('MM-dd HH:mm');
  static final DateFormat _fullDateTime = DateFormat('yyyy-MM-dd HH:mm:ss');
  static final DateFormat _date = DateFormat('yyyy-MM-dd');
  static final DateFormat _dateTimeEn = DateFormat('MMM d, HH:mm');
  static final DateFormat _fullDateTimeEn = DateFormat('MMM d, yyyy HH:mm:ss');
  static final DateFormat _dateEn = DateFormat('MMM d, yyyy');

  static bool get _isEnglish =>
      L10n.current.localeName.toLowerCase().startsWith('en');

  /// 价格：`1,234.56`；空值显示 `--`。
  static String price(double? value, {bool highPrecision = false}) {
    if (value == null) {
      return '--';
    }
    return (highPrecision ? _priceHq : _price).format(value);
  }

  /// 涨跌额：带 `+` / `-` 符号。
  static String change(double? value) {
    if (value == null) {
      return '--';
    }
    final sign = value > 0 ? '+' : '';
    return '$sign${_price.format(value)}';
  }

  /// 涨跌幅：`+1.74%` / `-0.32%`。
  static String percent(double? value) {
    if (value == null) {
      return '--';
    }
    final sign = value > 0 ? '+' : '';
    return '$sign${_price.format(value)}%';
  }

  /// 比例（0–100，不带 `+` 号）：`64.79%`，用于封板率、晋级率等。
  static String ratio(double? value) {
    if (value == null) {
      return '--';
    }
    return '${_price.format(value)}%';
  }

  /// 成交量：自动换算 万 / 亿（A 股习惯，单位「手」由调用方决定）。
  static String compact(double? value) {
    if (value == null) {
      return '--';
    }
    final abs = value.abs();
    final l10n = L10n.current;
    if (abs >= 100000000) {
      return '${(value / 100000000).toStringAsFixed(2)}${l10n.coreInfraUnitYi}';
    }
    if (abs >= 10000) {
      return '${(value / 10000).toStringAsFixed(2)}${l10n.coreInfraUnitWan}';
    }
    return _int.format(value);
  }

  /// 成交额（元）→ 亿/万。
  static String amount(double? value) => compact(value);

  /// 中文 `MM-dd HH:mm`，英文 `MMM d, HH:mm`。
  static String dateTime(DateTime? value) => value == null
      ? '--'
      : (_isEnglish ? _dateTimeEn : _dateTime).format(value);

  /// 中文 `yyyy-MM-dd HH:mm:ss`，英文 `MMM d, yyyy HH:mm:ss`。
  static String fullDateTime(DateTime? value) => value == null
      ? '--'
      : (_isEnglish ? _fullDateTimeEn : _fullDateTime).format(value);

  /// 中文 `yyyy-MM-dd`，英文 `MMM d, yyyy`。
  static String date(DateTime? value) =>
      value == null ? '--' : (_isEnglish ? _dateEn : _date).format(value);

  /// 毫秒时间戳 → 本地化日期时间。
  static String msDateTime(int? ms) =>
      ms == null ? '--' : dateTime(DateTime.fromMillisecondsSinceEpoch(ms));

  /// 交易所代码中文化：`SH` → 上交所，`SZ` → 深交所，`BJ` → 北交所；其余原样。
  static String exchange(String? code) {
    final value = code?.trim().toUpperCase() ?? '';
    return switch (value) {
      'SH' => L10n.current.coreInfraExchangeSh,
      'SZ' => L10n.current.coreInfraExchangeSz,
      'BJ' => L10n.current.coreInfraExchangeBj,
      '' => '--',
      _ => value,
    };
  }

  /// 数据时效提示（离线 / 过期）。
  static String freshness(DateTime? asOf) {
    if (asOf == null) {
      return L10n.current.coreInfraFreshnessUnknown;
    }
    final diff = DateTime.now().difference(asOf);
    if (diff.inMinutes < 1) {
      return L10n.current.coreInfraFreshnessJustNow;
    }
    if (diff.inHours < 1) {
      return L10n.current.coreInfraFreshnessMinutesAgo(diff.inMinutes);
    }
    if (diff.inDays < 1) {
      return L10n.current.coreInfraFreshnessHoursAgo(diff.inHours);
    }
    return L10n.current.coreInfraFreshnessDaysAgo(diff.inDays);
  }
}
