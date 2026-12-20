import '../../core/models/quote.dart';
import '../../core/utils/formatters.dart';
import '../../l10n/l10n.dart';

/// 行情/内容摘要文案：无系统分享面板（U-19），客户端提供复制摘要与截图保存。

/// 追加行情细节：仅输出上游确实返回的字段，缺失项不猜测也不以 `--` 占位。
void _writeQuoteDetails(StringBuffer buffer, Quote? quote) {
  if (quote == null) {
    return;
  }
  final prices = <String>[
    if (quote.openPrice != null)
      '${L10n.current.stockOpen} ${Fmt.price(quote.openPrice)}',
    if (quote.highPrice != null)
      '${L10n.current.stockHigh} ${Fmt.price(quote.highPrice)}',
    if (quote.lowPrice != null)
      '${L10n.current.stockLow} ${Fmt.price(quote.lowPrice)}',
    if (quote.prevPrice != null)
      '${L10n.current.stockPrevClose} ${Fmt.price(quote.prevPrice)}',
  ];
  if (prices.isNotEmpty) {
    buffer.writeln(prices.join('  '));
  }
  final activity = <String>[
    if (quote.volume != null)
      '${L10n.current.stockVolume} ${Fmt.compact(quote.volume)}',
    if (quote.turnover != null)
      '${L10n.current.stockTurnover} ${Fmt.amount(quote.turnover)}',
  ];
  if (activity.isNotEmpty) {
    buffer.writeln(activity.join('  '));
  }
}

/// 个股 / 指数行情摘要。
String stockShareSummary({
  required String name,
  required String code,
  Quote? quote,
  DateTime? asOf,
  bool isIndex = false,
}) {
  final buffer = StringBuffer()
    ..writeln(
      isIndex
          ? L10n.current.sharedShareIndexHeader(name, code)
          : L10n.current.sharedShareStockHeader(name, code),
    );
  final price = quote?.lastPrice;
  if (price == null) {
    buffer.writeln(L10n.current.sharedShareLatestUnavailable);
  } else {
    buffer.writeln(
      L10n.current.sharedShareLatestQuote(
        Fmt.price(price),
        Fmt.change(quote?.priceChange),
        Fmt.percent(quote?.priceChangeRatioPct),
      ),
    );
  }
  _writeQuoteDetails(buffer, quote);
  final time = quote?.asOf ?? asOf;
  if (time != null) {
    buffer.writeln(
      L10n.current.sharedShareDataTime(
        Fmt.msDateTime(time.millisecondsSinceEpoch),
      ),
    );
  }
  buffer.write(L10n.current.sharedShareSourceFenmark);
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
  final buffer = StringBuffer()
    ..writeln(L10n.current.sharedShareFundHeader(name, code));
  if (quote?.lastPrice != null) {
    buffer.writeln(
      L10n.current.sharedShareLatestQuote(
        Fmt.price(quote?.lastPrice),
        Fmt.change(quote?.priceChange),
        Fmt.percent(quote?.priceChangeRatioPct),
      ),
    );
    _writeQuoteDetails(buffer, quote);
    if (quote?.timestamp != null) {
      buffer.writeln(
        L10n.current.sharedShareDataTime(Fmt.msDateTime(quote?.timestamp)),
      );
    }
  } else if (unitNav != null) {
    buffer.writeln(L10n.current.sharedShareUnitNav(Fmt.price(unitNav)));
    if (navDate != null) {
      final date = Fmt.date(navDate);
      buffer.writeln(
        navStale
            ? L10n.current.sharedShareNavDateStale(date)
            : L10n.current.sharedShareNavDate(date),
      );
    } else {
      buffer.writeln(L10n.current.sharedShareOtcNoRealtime);
    }
  } else {
    buffer.writeln(L10n.current.sharedShareDataUnavailable);
  }
  buffer.write(L10n.current.sharedShareSourceFenmark);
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
  buffer.write(L10n.current.sharedShareSourceFenmark);
  return buffer.toString();
}
