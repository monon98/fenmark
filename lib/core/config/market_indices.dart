/// 首页固定展示的指数（`docs/product-architecture-spec.md` MVP 范围）。
///
/// 放在 core 而非 market feature：详情页也要据此判断「是不是指数」，
/// 决定走哪个行情端点（`/api/a-share-index/*` 还是 `/api/a-share/*`）。
typedef MarketIndexDef = ({String code, String name});

const List<MarketIndexDef> kMarketIndices = [
  (code: '000001.SH', name: '上证指数'),
  (code: '399001.SZ', name: '深证成指'),
  (code: '399006.SZ', name: '创业板指'),
  (code: '000300.SH', name: '沪深300'),
  (code: '000016.SH', name: '上证50'),
  (code: '000905.SH', name: '中证500'),
  (code: '000852.SH', name: '中证1000'),
  (code: '000688.SH', name: '科创50'),
  (code: '399673.SZ', name: '创业板50'),
  (code: '399005.SZ', name: '中小100'),
  (code: '899050.BJ', name: '北证50'),
  (code: '000903.SH', name: '中证100'),
  (code: '000906.SH', name: '中证800'),
  (code: '000009.SH', name: '上证380'),
  (code: '000010.SH', name: '上证180'),
  (code: '399004.SZ', name: '深证100'),
  (code: '399101.SZ', name: '中小板综'),
  (code: '399102.SZ', name: '创业板综'),
  (code: '000685.SH', name: '科创综指'),
];

/// 首页默认展示的前 11 个（原有列表），其余可在「编辑」里勾选，或进「展开全部」。
const List<String> kDefaultMarketIndexCodes = [
  '000001.SH',
  '399001.SZ',
  '399006.SZ',
  '000300.SH',
  '000016.SH',
  '000905.SH',
  '000852.SH',
  '000688.SH',
  '399673.SZ',
  '399005.SZ',
  '899050.BJ',
];

final Set<String> _indexCodes = <String>{
  for (final index in kMarketIndices) index.code,
};

/// 是否是首页展示的指数代码。
///
/// 不能只靠 `assetType == marketIndex` 判断：搜索接口不保证返回指数标的，
/// 解析不到名称时会退回 A 股端点，服务端以 `Target not found` 拒绝——
/// 详情页顶部就会一直挂着一条错误提示。
bool isMarketIndexCode(String thscode) {
  final code = thscode.trim().toUpperCase();
  if (_indexCodes.contains(code)) {
    return true;
  }
  // 同业指数（885/881/882/883）、中证/上证系列（000300.SH）、深证系列（399001.SZ）、
  // 北证（899050.BJ）：详情页若按股票端点请求，服务端会直接 Target not found。
  if (code.endsWith('.TI')) {
    return true;
  }
  if (code.endsWith('.SH') && code.startsWith('000')) {
    return true;
  }
  if (code.endsWith('.SZ') && code.startsWith('399')) {
    return true;
  }
  return code.endsWith('.BJ') && code.startsWith('899');
}
