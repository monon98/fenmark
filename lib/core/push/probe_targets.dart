import '../../l10n/l10n.dart';

/// 一个探针目标：描述一个「服务端可调用」的接口 + 用来判断是否取到真实样本的字段。
///
/// 只描述接口，不发请求；取数细节由调用方（CLI / 测试的 fake fetcher）实现。
class ProbeTarget {
  const ProbeTarget({
    required this.id,
    required this.description,
    required this.markerKey,
    required this.sample,
    this.path = '',
  });

  final String id;
  final String description;

  /// 真实样本里必然出现且非空的字段名，用于区分「code=0 空壳」与「真数据」。
  final String markerKey;

  /// 调用示例参数（仅展示/日志用）。
  final Map<String, String> sample;

  /// 对应的 API 路径（仅展示/日志用）。
  final String path;

  @override
  String toString() =>
      '$id（$path ${sample.entries.map((e) => '${e.key}=${e.value}').join('&')}）';
}

/// 覆盖 App 全部实时数据源的探针清单。
///
/// 每项都在「服务端能拿到数据」的前提下验证：接口可调、返回结构未变、
/// 批量/参数没被限流。新增数据源时同步加一项，探针报告会覆盖到。
List<ProbeTarget> get kProbeTargets => <ProbeTarget>[
  ProbeTarget(
    id: 'quote_snapshot',
    description: L10n.current.coreInfraProbeQuoteSnapshot,
    path: '/api/a-share/prices/snapshot',
    markerKey: 'thscode',
    sample: {'thscodes': '600519.SH,000001.SZ'},
  ),
  ProbeTarget(
    id: 'index_snapshot',
    description: L10n.current.coreInfraProbeIndexSnapshot,
    path: '/api/a-share-index/prices/snapshot',
    markerKey: 'thscode',
    sample: {'thscodes': '000300.SH,000001.SH'},
  ),
  ProbeTarget(
    id: 'kline_daily',
    description: L10n.current.coreInfraProbeKlineDaily,
    path: '/api/a-share/prices/historical',
    markerKey: 'date',
    sample: {'thscode': '600519.SH', 'interval': '1d'},
  ),
  ProbeTarget(
    id: 'valuations',
    description: L10n.current.coreInfraProbeValuations,
    path: '/api/a-share/valuations/snapshot',
    markerKey: 'pe_ttm',
    sample: {'thscodes': '600519.SH'},
  ),
  ProbeTarget(
    id: 'financials',
    description: L10n.current.coreInfraProbeFinancials,
    path: '/api/a-share/financials/indicators',
    markerKey: 'report_period',
    sample: {'thscode': '600519.SH'},
  ),
  ProbeTarget(
    id: 'index_constituents',
    description: L10n.current.coreInfraProbeIndexConstituents,
    path: '/api/a-share-index/constituents/ths-stock-list',
    markerKey: 'thscode',
    sample: {'thscode': '000300.SH'},
  ),
  ProbeTarget(
    id: 'fund_profile',
    description: L10n.current.coreInfraProbeFundProfile,
    path: '/api/fund/profile/detail',
    markerKey: 'fund_name',
    sample: {'thscode': '510300.SH'},
  ),
  ProbeTarget(
    id: 'fund_holdings',
    description: L10n.current.coreInfraProbeFundHoldings,
    path: '/api/fund/portfolio/holdings',
    markerKey: 'stock_name',
    sample: {'thscode': '510300.SH'},
  ),
  ProbeTarget(
    id: 'fund_snapshot',
    description: L10n.current.coreInfraProbeFundSnapshot,
    path: '/api/fund/market/snapshot',
    markerKey: 'last_price',
    sample: {'thscode': '510300.SH'},
  ),
  ProbeTarget(
    id: 'news_hot_list',
    description: L10n.current.coreInfraProbeNewsHotList,
    path: '/api/news/topic/hot-list',
    markerKey: 'title',
    sample: <String, String>{},
  ),
  ProbeTarget(
    id: 'news_flash',
    description: L10n.current.coreInfraProbeNewsFlash,
    path: '/api/news/flash/list',
    markerKey: 'content',
    sample: {'tag_id': '21103'},
  ),
  ProbeTarget(
    id: 'news_stock_timeline',
    description: L10n.current.coreInfraProbeNewsStockTimeline,
    path: '/api/news/stock/timeline-list',
    markerKey: 'title',
    sample: {'thscode': '600519'},
  ),
  ProbeTarget(
    id: 'ticker_search',
    description: L10n.current.coreInfraProbeTickerSearch,
    path: '/api/meta/tickers/search',
    markerKey: 'thscode',
    sample: {'q': '600519'},
  ),
];
