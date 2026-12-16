import '../../core/models/quote.dart';
import '../../core/utils/formatters.dart';

/// 行情/内容摘要文案：无系统分享面板（U-19），客户端提供复制摘要与截图保存。

/// 个股 / 指数行情摘要。
String stockShareSummary({
  required String name,
  required String code,
  Quote? quote,
  DateTime? asOf,
  bool isIndex = false,
}) {
  final buffer = StringBuffer()
    ..writeln('${isIndex ? '指数' : '股票'}｜$name（$code）');
  final price = quote?.lastPrice;
  if (price == null) {
    buffer.writeln('最新 --');
  } else {
    buffer.writeln(
      '最新 ${Fmt.price(price)}  '
      '${Fmt.change(quote?.priceChange)}  '
      '${Fmt.percent(quote?.priceChangeRatioPct)}',
    );
  }
  final time = quote?.asOf ?? asOf;
  if (time != null) {
    buffer.writeln('数据时间 ${Fmt.msDateTime(time.millisecondsSinceEpoch)}');
  }
  buffer.write('来源：Fenmark');
  return buffer.toString();
}

/// 基金行情 / 净值摘要。
String fundShareSummary({
  required String name,
  required String code,
  Quote? quote,
  double? unitNav,
  DateTime? navDate,
  bool navStale = false,
}) {
  final buffer = StringBuffer()..writeln('基金｜$name（$code）');
  if (quote?.lastPrice != null) {
    buffer.writeln(
      '最新 ${Fmt.price(quote?.lastPrice)}  '
      '${Fmt.change(quote?.priceChange)}  '
      '${Fmt.percent(quote?.priceChangeRatioPct)}',
    );
    if (quote?.timestamp != null) {
      buffer.writeln('数据时间 ${Fmt.msDateTime(quote?.timestamp)}');
    }
  } else if (unitNav != null) {
    buffer.writeln('单位净值 ${Fmt.price(unitNav)}');
    if (navDate != null) {
      buffer.writeln(
        '净值日期 ${Fmt.date(navDate)}${navStale ? '（超过 3 个月，仅参考）' : ''}',
      );
    } else {
      buffer.writeln('场外基金无实时行情');
    }
  } else {
    buffer.writeln('数据暂不可用');
  }
  buffer.write('来源：Fenmark');
  return buffer.toString();
}

/// 资讯摘要（标题 + 原文链接）。
String newsShareSummary({
  required String title,
  required String url,
  String? source,
}) {
  final buffer = StringBuffer();
  if (source != null && source.isNotEmpty) {
    buffer.writeln('$source｜$title');
  } else {
    buffer.writeln(title);
  }
  buffer.writeln(url);
  buffer.write('来源：Fenmark');
  return buffer.toString();
}
