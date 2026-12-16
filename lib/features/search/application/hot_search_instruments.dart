/// 热门搜索标的（客户端内置，不额外请求接口）。
///
/// 搜索页空查询（无最近搜索）与无结果时展示；全部为已支持详情页的
/// A 股 / 指数 / 场内基金，点击后直接以带交易所后缀的代码检索。
class HotSearchInstrument {
  const HotSearchInstrument({
    required this.code,
    required this.name,
    required this.typeLabel,
  });

  /// 带交易所后缀的 thscode，如 `600519.SH`。
  final String code;

  /// 展示名称。
  final String name;

  /// 类型标签（A股 / 指数 / ETF）。
  final String typeLabel;
}

/// 热门标的清单（按常见关注度排序）。
const List<HotSearchInstrument> kHotSearchInstruments = <HotSearchInstrument>[
  HotSearchInstrument(code: '600519.SH', name: '贵州茅台', typeLabel: 'A股'),
  HotSearchInstrument(code: '300750.SZ', name: '宁德时代', typeLabel: 'A股'),
  HotSearchInstrument(code: '601318.SH', name: '中国平安', typeLabel: 'A股'),
  HotSearchInstrument(code: '000001.SZ', name: '平安银行', typeLabel: 'A股'),
  HotSearchInstrument(code: '000001.SH', name: '上证指数', typeLabel: '指数'),
  HotSearchInstrument(code: '399001.SZ', name: '深证成指', typeLabel: '指数'),
  HotSearchInstrument(code: '399006.SZ', name: '创业板指', typeLabel: '指数'),
  HotSearchInstrument(code: '510300.SH', name: '沪深300ETF', typeLabel: 'ETF'),
  HotSearchInstrument(code: '159915.SZ', name: '创业板ETF', typeLabel: 'ETF'),
  HotSearchInstrument(code: '588000.SH', name: '科创50ETF', typeLabel: 'ETF'),
];
