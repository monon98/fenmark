import 'json_utils.dart';

/// 单只 A 股估值快照。
///
/// 数据来自 `GET /api/a-share/valuations/snapshot`（契约见 `docs/api-contract.md`）：
/// 服务端只提供 5 个估值比率，不提供总市值 / 流通市值，因此这里不臆造市值字段。
///
/// 所有指标均可空：上游对负利润、负净资产、无数据等情况返回 `null`，
/// 解析时统一走 [asDouble] 容错，缺失即 `null`，由 UI 决定占位符。
class Valuation {
  const Valuation({
    required this.thscode,
    this.ticker,
    this.name,
    this.peTtm,
    this.peMrq,
    this.pbMrq,
    this.psTtm,
    this.pcfTtm,
  });

  factory Valuation.fromJson(Map<String, dynamic> json) => Valuation(
    thscode: asString(json['thscode']) ?? '',
    ticker: asString(json['ticker']),
    name: asString(json['name']),
    peTtm: asDouble(json['pe_ttm']),
    peMrq: asDouble(json['pe_mrq']),
    pbMrq: asDouble(json['pb_mrq']),
    psTtm: asDouble(json['ps_ttm']),
    pcfTtm: asDouble(json['pcf_ttm']),
  );

  /// 完整 thscode，如 `600519.SH`。
  final String thscode;

  /// 六位代码，如 `600519`。
  final String? ticker;

  /// 代码表中的中文名，服务端可能不返回。
  final String? name;

  /// 市盈率（TTM）。
  final double? peTtm;

  /// 市盈率（MRQ）。
  final double? peMrq;

  /// 市净率（MRQ）。
  final double? pbMrq;

  /// 市销率（TTM）。
  final double? psTtm;

  /// 市现率（TTM）。
  final double? pcfTtm;

  /// 是否至少有一个有效指标：全空时展示「估值」区块只会是一排 `--`，页面直接隐藏。
  bool get hasAnyMetric =>
      peTtm != null ||
      peMrq != null ||
      pbMrq != null ||
      psTtm != null ||
      pcfTtm != null;

  @override
  String toString() => 'Valuation($thscode, peTtm=$peTtm, pbMrq=$pbMrq)';
}
