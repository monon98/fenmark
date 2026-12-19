import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import '../models/valuation.dart';
import '../config/app_config.dart';
import '../error/app_error.dart';
import '../models/financial_snapshot.dart';
import '../models/financial_statement.dart';
import '../models/fund.dart';
import '../models/fund_extra.dart';
import '../models/fund_quota.dart';
import '../models/index_ref.dart';
import '../models/instrument.dart';
import '../models/json_utils.dart';
import '../models/news_article.dart';
import '../models/stock_notice.dart';
import '../models/kline.dart';
import '../models/quote.dart';
import '../models/special_market.dart';
import 'api_envelope.dart';
import 'rate_limit.dart';

/// 同花顺金融数据服务端点（`docs/api-contract.md` §3）。
abstract final class ApiEndpoints {
  static const String aShareSnapshot = '/api/a-share/prices/snapshot';
  static const String aShareHistorical = '/api/a-share/prices/historical';
  static const String aShareHistoricalBatch =
      '/api/a-share/prices/historical-batch';
  static const String aShareValuations = '/api/a-share/valuations/snapshot';
  static const String aShareFinancials = '/api/a-share/financials/indicators';
  static const String aShareIncomeStatements =
      '/api/a-share/financials/income-statements';
  static const String aShareBalanceSheets =
      '/api/a-share/financials/balance-sheets';
  static const String aShareCashFlowStatements =
      '/api/a-share/financials/cash-flow-statements';
  static const String indexConstituents =
      '/api/a-share-index/constituents/ths-stock-list';
  static const String newsHotList = '/api/news/topic/hot-list';
  static const String newsArticleDetail = '/api/news/article/detail';
  static const String newsFlashList = '/api/news/flash/list';
  static const String newsNoticeDetail = '/api/news/notice/detail';
  static const String newsNoticeList = '/api/news/notice/list';
  static const String newsFlashRefresh = '/api/news/flash/refresh';
  static const String newsStockTimeline = '/api/news/stock/timeline-list';
  static const String tradingDays = '/api/a-share/calendar/trading-days';
  static const String fundProfile = '/api/fund/profile/detail';
  static const String fundHoldings = '/api/fund/portfolio/holdings';
  static const String fundSnapshot = '/api/fund/market/snapshot';
  static const String fundQuotaSummary = '/api/fund/quota/summary';
  static const String fundQuotaList = '/api/fund/quota/list';
  static const String fundReturns = '/api/fund/performance/returns';
  static const String fundDrawdowns = '/api/fund/performance/drawdowns';
  static const String fundAssetAllocation =
      '/api/fund/portfolio/asset-allocation';
  static const String fundIndustryAllocation =
      '/api/fund/portfolio/industry-allocation';
  static const String fundDiagnostics = '/api/fund/diagnostics/detail';
  static const String fundNav = '/api/fund/performance/nav';
  static const String fundNavSnapshot = '/api/fund/performance/nav-snapshot';
  static const String fundHistoricalBatch = '/api/fund/market/historical-batch';
  static const String fundPriceHistorical = '/api/fund/market/historical';
  static const String fundDividends = '/api/fund/corporate-actions/dividends';
  static const String fundCompany = '/api/fund/companies/detail';
  static const String fundHolderDetail = '/api/fund/holders/detail';
  static const String fundHolderTop = '/api/fund/holders/top';
  static const String fundManagerDetail = '/api/fund/managers/detail';
  static const String fundManagerExperience = '/api/fund/managers/experience';
  static const String fundManagerPerformance = '/api/fund/managers/performance';
  static const String fundManagerStyle = '/api/fund/managers/investment-style';
  static const String fundOfferings = '/api/fund/offerings/list';
  static const String fundNews = '/api/fund/news/article-list';
  static const String fundFinancialIndicators =
      '/api/fund/financials/indicators';
  static const String fundIncomeStatement =
      '/api/fund/financials/income-statements';
  static const String fundBalanceSheet = '/api/fund/financials/balance-sheets';
  static const String fundIndicatorsHistorical =
      '/api/fund/performance/indicators-historical';
  static const String fundStockHistory = '/api/fund/portfolio/stock-history';
  static const String fundBondHistory = '/api/fund/portfolio/bond-history';
  static const String fundStockReportDates =
      '/api/fund/portfolio/stock-report-dates';
  static const String fundBondReportDates =
      '/api/fund/portfolio/bond-report-dates';
  static const String indexSnapshot = '/api/a-share-index/prices/snapshot';
  static const String indexHistorical = '/api/a-share-index/prices/historical';
  static const String indexHistoricalBatch =
      '/api/a-share-index/prices/historical-batch';
  static const String indexListByStock =
      '/api/a-share-index/constituents/ths-index-list-by-stock';
  static const String indexCatalog =
      '/api/a-share-index/catalog/ths-index-list';
  static const String limitUpStatistics =
      '/api/a-share/special-data/limit-up-statistics';
  static const String limitUpPool = '/api/a-share/special-data/limit-up-pool';
  static const String limitDownPool =
      '/api/a-share/special-data/limit-down-pool';
  static const String limitBreakPool =
      '/api/a-share/special-data/limit-break-pool';
  static const String limitUpLadder =
      '/api/a-share/special-data/limit-up-ladder';
  static const String dragonTigerList =
      '/api/a-share/special-data/dragon-tiger-list';
  static const String hotStockList = '/api/a-share/special-data/hot-stock-list';
  static const String skyrocketList =
      '/api/a-share/special-data/skyrocket-list';
  static const String hotStockHistory =
      '/api/a-share/special-data/hot-stock-list-history';
  static const String hotStockRankTrend =
      '/api/a-share/special-data/hot-stock-rank-trend';
  static const String abnormalMonitorList =
      '/api/a-share/special-data/abnormal-monitor-list';
  static const String ipoCalendarList = '/api/a-share/ipo/calendar-list';
  static const String aShareAuctionSnapshot = '/api/a-share/auction/snapshot';
  static const String aShareAuctionBenchmark =
      '/api/a-share/auction/short-term-benchmark';
  static const String aShareAuctionOpportunities =
      '/api/a-share/special-data/auction-stock-opportunities';
  static const String aShareAuctionOpportunityDates =
      '/api/a-share/special-data/auction-opportunity-dates';
  static const String anomalyAnalysisList =
      '/api/a-share/special-data/anomaly-analysis-list';
  static const String anomalyAnalysisStock =
      '/api/a-share/special-data/anomaly-analysis-stock';
  static const String newsAnomalyAnalysis = '/api/news/anomaly/analysis';
  static const String hkIpoCalendarList = '/api/hk-share/ipo/calendar-list';
  static const String hkIpoApplicationList =
      '/api/hk-share/ipo/application-list';
  static const String hkIpoIssueDetail = '/api/hk-share/ipo/issue-detail';
  static const String dragonTigerInstitution =
      '/api/a-share/special-data/dragon-tiger-stock-institution';
  static const String dragonTigerDepartmentClassic =
      '/api/a-share/special-data/dragon-tiger-department-classic-record';
  static const String dragonTigerDepartmentHistory =
      '/api/a-share/special-data/dragon-tiger-department-history';
  static const String fundBacktestResult = '/api/fund/backtest/result';
  static const String fundBacktestIndicators = '/api/fund/backtest/indicators';
  static const String adjustmentFactors =
      '/api/a-share/corporate-actions/adjustment-factors';
  static const String futuresWarehouseReceipts =
      '/api/futures/warehouse-receipts/historical';
  static const String tickerSearch = '/api/meta/tickers/search';
  static const String tickerList = '/api/meta/tickers/list';
}

/// `X-api-key` 授权失败时的 HTTP 状态码（`docs/api-contract.md` §1.2）。
const int kForbiddenCode = 403;

/// 同花顺金融数据 HTTP 客户端。
///
/// 职责边界：
/// - 只负责「发请求 + 拆信封 + 映射 DTO」，不做缓存、不做业务编排（Repository 负责）。
/// - 所有异常统一转成 [AppException]（携带 [AppError]），UI 只消费 `AppError`。
class HithinkFinanceClient {
  HithinkFinanceClient({required Dio dio}) : _dio = dio;

  final Dio _dio;

  // ---------------------------------------------------------------------------
  // 行情
  // ---------------------------------------------------------------------------

  /// 批量行情快照（A 股，按 [AppConfig.batchCodeLimit] 自动分批；`docs/api-contract.md` §3.1）。
  Future<List<Quote>> fetchQuotes(List<String> thscodes) async {
    if (thscodes.isEmpty) {
      return const <Quote>[];
    }
    return _fetchSnapshotBatch(thscodes, endpoint: ApiEndpoints.aShareSnapshot);
  }

  /// 指数行情快照（大盘卡片，`docs/api-contract.md` §3.5）。
  Future<List<Quote>> fetchIndexQuotes(List<String> thscodes) async {
    if (thscodes.isEmpty) {
      return const <Quote>[];
    }
    return _fetchSnapshotBatch(thscodes, endpoint: ApiEndpoints.indexSnapshot);
  }

  Future<List<Quote>> _fetchSnapshotBatch(
    List<String> thscodes, {
    required String endpoint,
  }) async {
    final quotes = <Quote>[];
    for (final chunk in _chunk(thscodes, AppConfig.snapshotBatchLimit)) {
      final data = await _getObject(
        endpoint,
        query: {'thscodes': chunk.join(',')},
      );
      final readyAt = _asInt(data['timestamp']);
      for (final item in _asList(data['item'])) {
        final quote = Quote.fromJson(item);
        quotes.add(
          quote.copyWith(
            timestamp: quote.timestamp ?? readyAt,
            cachedAt: DateTime.now().millisecondsSinceEpoch,
          ),
        );
      }
    }
    return quotes;
  }

  /// 单标的日 K 线（`docs/api-contract.md` §3.2：interval 仅支持 `1d`）。
  Future<List<Kline>> fetchHistory(
    String thscode, {
    required DateTime start,
    required DateTime end,
    AdjustType adjust = AdjustType.forward,
    KlineInterval interval = KlineInterval.day,
    bool isIndex = false,
  }) async {
    // 指数必须走 `/api/a-share-index/*`：用 A 股端点查指数代码会返回参数错误。
    final data = await _getObject(
      isIndex ? ApiEndpoints.indexHistorical : ApiEndpoints.aShareHistorical,
      query: {
        'thscode': thscode,
        'interval': interval.wire,
        'start': start.millisecondsSinceEpoch,
        'end': end.millisecondsSinceEpoch,
        'adjust': adjust.wire,
      },
    );
    return _mapBars(
      _asList(data['item']),
      thscode: thscode,
      interval: interval,
      adjust: adjust,
    );
  }

  /// 批量历史 K 线（≤10 个 thscode，支持 1d/1w/1mo，`docs/api-contract.md` §3.3）。
  Future<Map<String, List<Kline>>> fetchHistoryBatch(
    List<String> thscodes, {
    required DateTime start,
    required DateTime end,
    KlineInterval interval = KlineInterval.day,
    AdjustType adjust = AdjustType.forward,
  }) async {
    final result = <String, List<Kline>>{};
    for (final chunk in _chunk(thscodes, AppConfig.batchCodeLimit)) {
      final data = await _getObject(
        ApiEndpoints.aShareHistoricalBatch,
        query: {
          'thscodes': chunk.join(','),
          'interval': interval.wire,
          'start': start.millisecondsSinceEpoch,
          'end': end.millisecondsSinceEpoch,
          'adjust': adjust.wire,
        },
      );
      for (final group in _asList(data['item'])) {
        final code = group['thscode'] as String? ?? '';
        if (code.isEmpty) {
          continue;
        }
        result[code] = _mapBars(
          _asList(group['item'] ?? group['bars']),
          thscode: code,
          interval: interval,
          adjust: adjust,
        );
      }
    }
    return result;
  }

  // ---------------------------------------------------------------------------
  // 估值
  // ---------------------------------------------------------------------------

  /// 批量估值快照（`GET /api/a-share/valuations/snapshot`）。
  ///
  /// 接口上限为 100 个 token，这里仍复用 [AppConfig.batchCodeLimit] 分批：
  /// 与行情 / K 线保持同一批次口径，便于统一限流与重试观察。
  /// 服务端未返回的标的不会出现在结果里；单条字段缺失由 [Valuation] 映射为 `null`，
  /// 不在此层抛错——估值只是详情页增强信息，不应拖垮主行情。
  Future<Map<String, Valuation>> fetchValuations(List<String> thscodes) async {
    if (thscodes.isEmpty) {
      return const <String, Valuation>{};
    }
    final result = <String, Valuation>{};
    for (final chunk in _chunk(thscodes, AppConfig.batchCodeLimit)) {
      final data = await _getObject(
        ApiEndpoints.aShareValuations,
        query: {'thscodes': chunk.join(',')},
      );
      for (final item in _asList(data['item'])) {
        final valuation = Valuation.fromJson(item);
        if (valuation.thscode.isEmpty) {
          continue;
        }
        result[valuation.thscode] = valuation;
      }
    }
    return result;
  }

  /// 财报指标（单报告期，`docs/api-contract.md` §4.9 / 计划 4.9）。
  Future<FinancialSnapshot> fetchFinancials(
    String thscode, {
    required String report,
  }) async {
    final data = await _getObject(
      ApiEndpoints.aShareFinancials,
      query: {'thscode': thscode, 'report': report},
    );
    return FinancialSnapshot.fromJson({
      'thscode': data['thscode'] ?? thscode,
      'report': data['report'] ?? report,
      'abilities': data['abilities'],
    });
  }

  /// 利润表（`period=annual|quarterly`，接口按报告期倒序返回多期）。
  Future<FinancialStatement> fetchIncomeStatement(
    String thscode, {
    StatementPeriod period = StatementPeriod.annual,
  }) => _fetchStatement(
    ApiEndpoints.aShareIncomeStatements,
    thscode,
    period,
    incomeStatementFields,
  );

  /// 资产负债表。
  Future<FinancialStatement> fetchBalanceSheet(
    String thscode, {
    StatementPeriod period = StatementPeriod.annual,
  }) => _fetchStatement(
    ApiEndpoints.aShareBalanceSheets,
    thscode,
    period,
    balanceSheetFields,
  );

  /// 现金流量表。
  Future<FinancialStatement> fetchCashFlowStatement(
    String thscode, {
    StatementPeriod period = StatementPeriod.annual,
  }) => _fetchStatement(
    ApiEndpoints.aShareCashFlowStatements,
    thscode,
    period,
    cashFlowStatementFields,
  );

  Future<FinancialStatement> _fetchStatement(
    String path,
    String thscode,
    StatementPeriod period,
    List<StatementField> fields,
  ) async {
    final data = await _getObject(
      path,
      // 上限 20 期（接口范围 [1,20]），覆盖近 20 个报告期。
      query: {'thscode': thscode, 'period': period.wire, 'limit': 20},
    );
    return FinancialStatement.fromJson(
      data: data,
      period: period,
      fields: fields,
    );
  }

  /// 基金档案（单只，`data.item[0]`；不存在返回 null）。
  Future<FundProfile?> fetchFundProfile(String thscode) async {
    final data = await _getObject(
      ApiEndpoints.fundProfile,
      query: {'thscode': thscode},
    );
    final items = _asList(data['item']);
    if (items.isEmpty) {
      return null;
    }
    return FundProfile.fromJson(items.first);
  }

  /// 基金持仓（前十大 + 仓位/集中度）。
  Future<FundHoldings> fetchFundHoldings(String thscode) async {
    final data = await _getObject(
      ApiEndpoints.fundHoldings,
      query: {'thscode': thscode},
    );
    return FundHoldings.fromJson(data);
  }

  /// 基金行情快照（字段与 A 股快照一致）。
  /// 基金区间收益（周/月/3月/半年/1/2/3/5 年 + 同类均值与排名）。
  Future<FundReturns> fetchFundReturns(String thscode) async {
    final data = await _getObject(
      ApiEndpoints.fundReturns,
      query: {'thscode': thscode},
    );
    return FundReturns.fromJson(data);
  }

  /// 基金最大回撤（8 个区间）。
  Future<FundDrawdowns> fetchFundDrawdowns(String thscode) async {
    final data = await _getObject(
      ApiEndpoints.fundDrawdowns,
      query: {'thscode': thscode},
    );
    return FundDrawdowns.fromJson(data);
  }

  /// 基金资产配置（股票/债券/现金/其他）。
  Future<FundAssetAllocation> fetchFundAssetAllocation(String thscode) async {
    final data = await _getObject(
      ApiEndpoints.fundAssetAllocation,
      query: {'thscode': thscode},
    );
    return FundAssetAllocation.fromJson(data);
  }

  /// 基金行业配置（取最新报告期，按占比降序）。
  Future<FundIndustryAllocation> fetchFundIndustryAllocation(
    String thscode,
  ) async {
    final data = await _getObject(
      ApiEndpoints.fundIndustryAllocation,
      query: {'thscode': thscode},
    );
    return FundIndustryAllocation.fromJson(data);
  }

  /// 基金诊断（1/3/5 年五维评分）。
  Future<FundDiagnostics> fetchFundDiagnostics(String thscode) async {
    final data = await _getObject(
      ApiEndpoints.fundDiagnostics,
      query: {'thscode': thscode},
    );
    return FundDiagnostics.fromJson(data);
  }

  /// 净值序列（单位/复权），`range` 为空时只返回最新一条。
  Future<FundNavSeries> fetchFundNav(
    String thscode, {
    String range = 'year',
    String navType = 'unit',
  }) async {
    final data = await _getObject(
      ApiEndpoints.fundNav,
      query: {'thscode': thscode, 'range': range, 'nav_type': navType},
    );
    return FundNavSeries.fromJson(data);
  }

  /// 历史分红记录。
  Future<FundDividends> fetchFundDividends(String thscode) async {
    final data = await _getObject(
      ApiEndpoints.fundDividends,
      query: {'thscode': thscode},
    );
    return FundDividends.fromJson(data);
  }

  /// 基金公司详情。
  Future<FundCompany?> fetchFundCompany(String companyId) async {
    final data = await _getObject(
      ApiEndpoints.fundCompany,
      query: {'company_id': companyId},
    );
    final items = asMapList(data['item']);
    return items.isEmpty ? null : FundCompany.fromJson(items.first);
  }

  /// 持有人结构（`merge_scope=all` 时返回合并/独立两条）。
  Future<FundHolderDetail> fetchFundHolderDetail(String thscode) async {
    final data = await _getObject(
      ApiEndpoints.fundHolderDetail,
      query: {'thscode': thscode, 'merge_scope': 'all'},
    );
    return FundHolderDetail.fromJson(data);
  }

  /// 前十大持有人。
  Future<List<FundTopHolder>> fetchFundTopHolders(
    String thscode, {
    int limit = 10,
  }) async {
    final data = await _getObject(
      ApiEndpoints.fundHolderTop,
      query: {'thscode': thscode, 'limit': limit},
    );
    return [
      for (final item in asMapList(data['item'])) FundTopHolder.fromJson(item),
    ];
  }

  Future<FundManagerProfile?> fetchFundManagerProfile(String managerId) async {
    final data = await _getObject(
      ApiEndpoints.fundManagerDetail,
      query: {'manager_id': managerId},
    );
    final items = asMapList(data['item']);
    return items.isEmpty ? null : FundManagerProfile.fromJson(items.first);
  }

  Future<FundManagerExperience> fetchFundManagerExperience(
    String managerId,
  ) async {
    final data = await _getObject(
      ApiEndpoints.fundManagerExperience,
      query: {'manager_id': managerId},
    );
    return FundManagerExperience.fromJson(data);
  }

  Future<FundManagerStyle> fetchFundManagerStyle(String managerId) async {
    final data = await _getObject(
      ApiEndpoints.fundManagerStyle,
      query: {'manager_id': managerId},
    );
    return FundManagerStyle.fromJson(data);
  }

  Future<FundManagerPerformance> fetchFundManagerPerformance(
    String managerId, {
    String range = 'year',
  }) async {
    final data = await _getObject(
      ApiEndpoints.fundManagerPerformance,
      query: {'manager_id': managerId, 'range': range},
    );
    return FundManagerPerformance.fromJson(data);
  }

  /// 基金募集列表（`subscribe=active` 当前募集 / `upcoming` 即将募集）。
  Future<List<FundOffering>> fetchFundOfferings({
    String subscribe = 'active',
  }) async {
    final data = await _getObject(
      ApiEndpoints.fundOfferings,
      query: {'subscribe': subscribe},
    );
    return [
      for (final item in asMapList(data['item'])) FundOffering.fromJson(item),
    ];
  }

  /// 基金资讯（按时间倒序，最多 20 条）。
  Future<List<FundNewsItem>> fetchFundNews(
    String thscode, {
    int limit = 20,
  }) async {
    final page = await fetchFundNewsPage(thscode, limit: limit);
    return page.items;
  }

  /// 基金资讯分页（`offset` 原样回传上一页 `data.offset`）。
  Future<FundNewsPage> fetchFundNewsPage(
    String thscode, {
    int limit = 20,
    String? offset,
  }) async {
    final data = await _getObject(
      ApiEndpoints.fundNews,
      query: {
        'thscode': thscode,
        'limit': limit,
        if (offset != null && offset.isNotEmpty) 'offset': offset,
      },
    );
    return FundNewsPage.fromJson(data);
  }

  /// 基金财务指标（按报告期倒序）。
  Future<FundFinancials> fetchFundFinancials(String thscode) async {
    final data = await _getObject(
      ApiEndpoints.fundFinancialIndicators,
      query: {'thscode': thscode},
    );
    return FundFinancials.fromJson(data);
  }

  /// 基金利润表（最近一期关键行）。
  Future<FundStatementSeries> fetchFundIncomeStatement(String thscode) async {
    final data = await _getObject(
      ApiEndpoints.fundIncomeStatement,
      query: {'thscode': thscode},
    );
    return FundStatementSeries.fromJson(data, fields: fundIncomeFields);
  }

  /// 基金资产负债表（最近一期关键行）。
  Future<FundStatementSeries> fetchFundBalanceSheet(String thscode) async {
    final data = await _getObject(
      ApiEndpoints.fundBalanceSheet,
      query: {'thscode': thscode},
    );
    return FundStatementSeries.fromJson(data, fields: fundBalanceFields);
  }

  /// 业绩指标历史（Rsi / 唐奇安通道 / 跟踪指数 PE 五年分位）。
  Future<FundIndicatorHistory> fetchFundIndicatorHistory(
    String thscode, {
    required DateTime start,
    required DateTime end,
  }) async {
    final data = await _getObject(
      ApiEndpoints.fundIndicatorsHistorical,
      query: {
        'thscode': thscode,
        'start': start.millisecondsSinceEpoch,
        'end': end.millisecondsSinceEpoch,
      },
    );
    return FundIndicatorHistory.fromJson(data);
  }

  /// 定期报告的股票持仓（`end_date` 取 `yyyy-MM-dd`）。
  Future<FundHoldingHistory> fetchFundStockHistory(
    String thscode, {
    String reportType = 'quarter',
    required String endDate,
  }) async {
    final data = await _getObject(
      ApiEndpoints.fundStockHistory,
      query: {
        'thscode': thscode,
        'report_type': reportType,
        'end_date': endDate,
      },
    );
    return FundHoldingHistory.fromJson(data);
  }

  /// 定期报告的债券持仓。
  Future<FundHoldingHistory> fetchFundBondHistory(
    String thscode, {
    String reportType = 'quarter',
    required String endDate,
  }) async {
    final data = await _getObject(
      ApiEndpoints.fundBondHistory,
      query: {
        'thscode': thscode,
        'report_type': reportType,
        'end_date': endDate,
      },
    );
    return FundHoldingHistory.fromJson(data);
  }

  /// 股票/债券持仓的可选报告期。
  Future<List<FundReportDate>> fetchFundReportDates(
    String thscode, {
    String kind = 'stock',
    String reportType = 'quarter',
  }) async {
    final data = await _getObject(
      kind == 'bond'
          ? ApiEndpoints.fundBondReportDates
          : ApiEndpoints.fundStockReportDates,
      query: {'thscode': thscode, 'report_type': reportType},
    );
    return [
      for (final item in asMapList(data['item'])) FundReportDate.fromJson(item),
    ];
  }

  Future<Quote?> fetchFundSnapshot(String thscode) async {
    final data = await _getObject(
      ApiEndpoints.fundSnapshot,
      query: {'thscode': thscode},
    );
    final items = _asList(data['item']);
    if (items.isEmpty) {
      return null;
    }
    return Quote.fromJson(items.first);
  }

  /// 基金行情快照（批量）：服务端单次上限 100（超出返回 1003），按上限分片。
  Future<List<Quote>> fetchFundSnapshots(
    List<String> thscodes, {
    int chunkSize = AppConfig.fundSnapshotBatchLimit,
  }) async {
    if (thscodes.isEmpty) {
      return const <Quote>[];
    }
    final quotes = <Quote>[];
    for (final chunk in _chunk(thscodes, chunkSize)) {
      final data = await _getObject(
        ApiEndpoints.fundSnapshot,
        query: {'thscode': chunk.join(',')},
      );
      quotes.addAll(_asList(data['item']).map(Quote.fromJson));
    }
    return quotes;
  }

  /// 基金最新净值快照（场内 / 场外均支持，单批 ≤20）。
  Future<Map<String, FundNavSnapshot>> fetchFundNavSnapshots(
    List<String> thscodes,
  ) async {
    if (thscodes.isEmpty) {
      return const <String, FundNavSnapshot>{};
    }
    final snapshots = <String, FundNavSnapshot>{};
    for (final chunk in _chunk(thscodes, 20)) {
      final data = await _getObject(
        ApiEndpoints.fundNavSnapshot,
        query: {'thscodes': chunk.join(',')},
      );
      for (final item in asMapList(data['item'])) {
        final snapshot = FundNavSnapshot.fromJson(item);
        if (snapshot.thscode.isNotEmpty) {
          snapshots[snapshot.thscode] = snapshot;
        }
      }
    }
    return snapshots;
  }

  /// 场内基金批量前复权日线（单批 ≤10 只，窗口 ≤5 年）。
  Future<Map<String, List<Kline>>> fetchFundPriceBatch(
    List<String> thscodes, {
    required DateTime start,
    required DateTime end,
  }) async {
    if (thscodes.isEmpty) {
      return const <String, List<Kline>>{};
    }
    final series = <String, List<Kline>>{};
    for (final chunk in _chunk(thscodes, AppConfig.batchCodeLimit)) {
      final data = await _getObject(
        ApiEndpoints.fundHistoricalBatch,
        query: {
          'thscodes': chunk.join(','),
          'interval': '1d',
          'start': start.millisecondsSinceEpoch,
          'end': end.millisecondsSinceEpoch,
        },
      );
      for (final item in asMapList(data['item'])) {
        final code = asString(item['thscode']);
        if (code == null || code.isEmpty) {
          continue;
        }
        series[code] = [
          for (final bar in asMapList(item['item'])) Kline.fromJson(bar),
        ];
      }
    }
    return series;
  }

  /// 指数成分股（`data.item`：thscode / ticker / name）。
  ///
  /// 服务端忽略 `limit`，一次返回全部成分（如沪深 300 为 300 条）。
  /// 同花顺指数目录（`/api/a-share-index/catalog/ths-index-list`）。
  ///
  /// 实测固定返回 390 条、字段仅 `thscode/name`；`limit/offset/type` 参数会被忽略
  /// （始终返回同一批），因此不做分页，客户端一次取全量后本地搜索/排序。
  Future<List<Instrument>> fetchIndexCatalog({
    String tag = 'cn_concept',
  }) async {
    final data = await _getObject(
      ApiEndpoints.indexCatalog,
      query: {'tag': tag},
    );
    final result = <Instrument>[];
    for (final item in _asList(data['item'])) {
      final code = (item['thscode'] as String?) ?? '';
      if (code.isEmpty) {
        continue;
      }
      result.add(
        Instrument(
          thscode: code,
          ticker: item['ticker'] as String?,
          name: (item['name'] as String?) ?? code,
          assetType: AssetType.marketIndex,
        ),
      );
    }
    return result;
  }

  /// 指数成分股（一次最多返回 300 条，仅 `thscode/ticker/name`）。
  Future<List<Instrument>> fetchIndexConstituents(String thscode) async {
    final data = await _getObject(
      ApiEndpoints.indexConstituents,
      query: {'thscode': thscode},
    );
    final result = <Instrument>[];
    for (final item in _asList(data['item'])) {
      final code = (item['thscode'] as String?) ?? '';
      if (code.isEmpty) {
        continue;
      }
      result.add(
        Instrument(
          thscode: code,
          ticker: item['ticker'] as String?,
          name: (item['name'] as String?) ?? code,
        ),
      );
    }
    return result;
  }

  /// 场内基金前复权日线（`GET /api/fund/market/historical`，窗口最长 5 年）。
  ///
  /// 上游只对 ETF 返回数据；LOF/封闭式/REITs 返回 `3004`。批量接口
  /// `fund/market/historical-batch` 混入非 ETF 时静默省略。
  Future<List<Kline>> fetchFundPriceHistory(
    String thscode, {
    required DateTime start,
    required DateTime end,
  }) async {
    final data = await _getObject(
      ApiEndpoints.fundPriceHistorical,
      query: {
        'thscode': thscode,
        'interval': '1d',
        'start': start.millisecondsSinceEpoch,
        'end': end.millisecondsSinceEpoch,
      },
    );
    return [for (final item in asMapList(data['item'])) Kline.fromJson(item)];
  }

  /// 批量指数日 K（`GET /api/a-share-index/prices/historical-batch`）。
  ///
  /// 指数批量接口只支持 `interval=1d`（周/月 → `1003`），也没有复权概念；
  /// 返回里每个指数一组 `item[]`，与 A 股批量结构一致。用于 K 线「对比图」
  /// 一次性拉沪深300/上证/深证三条基准，避免三次单标的请求。
  Future<Map<String, List<Kline>>> fetchIndexHistoryBatch(
    List<String> thscodes, {
    required DateTime start,
    required DateTime end,
  }) async {
    final result = <String, List<Kline>>{};
    if (thscodes.isEmpty) {
      return result;
    }
    for (final chunk in _chunk(thscodes, AppConfig.batchCodeLimit)) {
      final data = await _getObject(
        ApiEndpoints.indexHistoricalBatch,
        query: {
          'thscodes': chunk.join(','),
          'interval': '1d',
          // 指数批量接口要求毫秒时间戳，且仅接受 1d。
          'start': start.millisecondsSinceEpoch,
          'end': end.millisecondsSinceEpoch,
        },
      );
      for (final group in _asList(data['item'])) {
        final code = group['thscode'] as String? ?? '';
        if (code.isEmpty) {
          continue;
        }
        final bars = _mapBars(
          _asList(group['item'] ?? group['bars']),
          thscode: code,
          interval: KlineInterval.day,
          adjust: AdjustType.none,
        );
        result[code] = bars;
      }
    }
    return result;
  }

  /// 个股所属指数/板块（`ths-index-list-by-stock`）。
  ///
  /// 返回体为 `data.item[0].index_list[]`，数量可能较多（实测 600519 有 24 条），
  /// 由调用方决定展示前几条。
  Future<List<IndexRef>> fetchStockIndexList(String thscode) async {
    final data = await _getObject(
      ApiEndpoints.indexListByStock,
      query: {'thscode': thscode},
    );
    final result = <IndexRef>[];
    for (final group in _asList(data['item'])) {
      for (final item in _asList(group['index_list'])) {
        final ref = IndexRef.fromJson(item);
        if (ref.thscode.isEmpty || ref.name.isEmpty) {
          continue;
        }
        result.add(ref);
      }
    }
    return result;
  }

  // ---------------------------------------------------------------------------
  // 特色数据（市场情绪 / 龙虎榜 / 热股 / 异动 / 新股 / 竞价）
  // ---------------------------------------------------------------------------

  /// 涨停统计（封板率、涨停/触板/开板数、连板层级晋升率）。
  ///
  /// [date] 为交易日（`YYYY-MM-DD`）：接口省略时按「当天或最近交易日」
  /// 返回，凌晨盘前会拿到当天空数据，业务层应显式传入上一交易日。
  Future<LimitUpStatistics> fetchLimitUpStatistics({DateTime? date}) async {
    final data = await _getObject(
      ApiEndpoints.limitUpStatistics,
      query: {if (date != null) 'date': _ymdDash(date)},
    );
    return LimitUpStatistics.fromJson(data);
  }

  /// 连板天梯（最近 30 个交易日，每日按二板~七板以上分组）。
  Future<LimitUpLadder> fetchLimitUpLadder() async {
    final data = await _getObject(ApiEndpoints.limitUpLadder);
    return LimitUpLadder.fromJson(data);
  }

  /// 龙虎榜（`board_type` 默认 all；`date` 省略时服务端取上一交易日）。
  Future<DragonTigerList> fetchDragonTigerList({
    String boardType = 'all',
    DateTime? date,
  }) async {
    final data = await _getObject(
      ApiEndpoints.dragonTigerList,
      query: {
        'board_type': boardType,
        if (date != null) 'date': _ymdDash(date),
      },
    );
    return DragonTigerList.fromJson(data);
  }

  /// 个股龙虎榜机构交易详情（`date` 用 `yyyy-MM-dd`；省略取最近交易日）。
  Future<DragonTigerInstitution> fetchDragonTigerInstitution(
    String thscode, {
    String? date,
  }) async {
    final data = await _getObject(
      ApiEndpoints.dragonTigerInstitution,
      query: {'thscode': thscode, 'date': ?date},
    );
    return DragonTigerInstitution.fromJson(data);
  }

  /// 营业部经典战绩。
  Future<DepartmentClassicRecord> fetchDragonTigerDepartmentClassic(
    String departmentId,
  ) async {
    final data = await _getObject(
      ApiEndpoints.dragonTigerDepartmentClassic,
      query: {'department_id': departmentId},
    );
    return DepartmentClassicRecord.fromJson(data);
  }

  /// 营业部历史记录（`size` 1–30）。
  Future<DepartmentHistoryPage> fetchDragonTigerDepartmentHistory(
    String departmentId, {
    int page = 1,
    int size = 30,
    int? minNetBuyAmount,
    String sortField = 'trade_date',
    String sortDir = 'desc',
  }) async {
    final data = await _getObject(
      ApiEndpoints.dragonTigerDepartmentHistory,
      query: {
        'department_id': departmentId,
        'page': page,
        'size': size,
        'min_net_buy_amount': ?minNetBuyAmount,
        'sort_field': sortField,
        'sort_dir': sortDir,
      },
    );
    return DepartmentHistoryPage.fromJson(data);
  }

  /// 基金在线回测（条件用 JSON 编码传入）。
  Future<FundBacktestResult> fetchFundBacktest({
    required String thscode,
    required Object buyConditions,
    required Object sellConditions,
    String frequency = 'WEEKLY',
    int maxBuyTimes = 5,
    num perBuyAmount = 100,
  }) async {
    final data = await _getObject(
      ApiEndpoints.fundBacktestResult,
      query: {
        'thscode': thscode,
        'buy_conditions': jsonEncode(buyConditions),
        'sell_conditions': jsonEncode(sellConditions),
        'buy_frequency_type': frequency,
        'max_buy_times': maxBuyTimes,
        'per_buy_amount': perBuyAmount,
      },
    );
    return FundBacktestResult.fromJson(data);
  }

  /// 回测可用指标。
  Future<List<FundBacktestIndicator>> fetchFundBacktestIndicators() async {
    final data = await _getRaw(ApiEndpoints.fundBacktestIndicators);
    return [
      for (final item in _asList(data)) FundBacktestIndicator.fromJson(item),
    ];
  }

  /// A 股复权因子事件（单只代码，`from`/`to` 为 `yyyy-MM-dd`）。
  Future<List<AdjustmentEvent>> fetchAdjustmentFactors(
    String thscode, {
    String? from,
    String? to,
  }) async {
    final data = await _getObject(
      ApiEndpoints.adjustmentFactors,
      query: {'thscode': thscode, 'from': ?from, 'to': ?to},
    );
    return [
      for (final item in _asList(data['item'])) AdjustmentEvent.fromJson(item),
    ];
  }

  /// 期货历史仓单。
  Future<List<WarehouseReceiptPoint>> fetchWarehouseReceipts(
    String thscode, {
    required String startDate,
    required String endDate,
  }) async {
    final data = await _getObject(
      ApiEndpoints.futuresWarehouseReceipts,
      query: {'thscode': thscode, 'start_date': startDate, 'end_date': endDate},
    );
    return [
      for (final item in _asList(data['item']))
        WarehouseReceiptPoint.fromJson(item),
    ];
  }

  /// 热股榜（`period` 日榜/小时榜，`limit` 1–100）。
  Future<List<HotStock>> fetchHotStocks({
    HotListPeriod period = HotListPeriod.day,
    int limit = 100,
  }) async {
    final data = await _getObject(
      ApiEndpoints.hotStockList,
      query: {'period': period.wire, 'limit': '${limit.clamp(1, 100)}'},
    );
    return [for (final item in _asList(data['item'])) HotStock.fromJson(item)];
  }

  /// 飙升榜（参数与热股榜一致，`limit` 1–100）。
  Future<List<HotStock>> fetchSkyrocketList({
    HotListPeriod period = HotListPeriod.day,
    int limit = 100,
  }) async {
    final data = await _getObject(
      ApiEndpoints.skyrocketList,
      query: {'period': period.wire, 'limit': '${limit.clamp(1, 100)}'},
    );
    return [for (final item in _asList(data['item'])) HotStock.fromJson(item)];
  }

  /// 历史热股排行（`date` 必填，`yyyy-MM-dd`，一年内）。
  Future<HotStockHistory> fetchHotStockHistory({required DateTime date}) async {
    final data = await _getObject(
      ApiEndpoints.hotStockHistory,
      query: {'date': _ymdDash(date)},
    );
    return HotStockHistory.fromJson(data);
  }

  /// 个股热榜排名走势（自然日窗口，窗口与日期都须在一年内）。
  Future<HotStockRankTrend> fetchHotStockRankTrend(
    String thscode, {
    required DateTime start,
    required DateTime end,
  }) async {
    final data = await _getObject(
      ApiEndpoints.hotStockRankTrend,
      query: {
        'thscode': thscode,
        'start_date': _ymdDash(start),
        'end_date': _ymdDash(end),
      },
    );
    return HotStockRankTrend.fromJson(data);
  }

  /// 异动监控（`state`：current 当前 / history 历史；`page`/`size` 分页）。
  Future<AbnormalMonitorPage> fetchAbnormalMonitor({
    AbnMonitorState state = AbnMonitorState.current,
    int page = 1,
    int size = 30,
  }) async {
    final data = await _getObject(
      ApiEndpoints.abnormalMonitorList,
      query: {'state': state.wire, 'page': '$page', 'size': '$size'},
    );
    return AbnormalMonitorPage.fromJson(data);
  }

  /// 新股日历（`market`：sh_sz/bj；`status`：upcoming/subscribable/awaiting_listing）。
  Future<List<IpoCalendarItem>> fetchIpoCalendar({
    required String market,
    required String status,
  }) async {
    final data = await _getObject(
      ApiEndpoints.ipoCalendarList,
      query: {'market': market, 'status': status},
    );
    return [
      for (final item in _asList(data['item'])) IpoCalendarItem.fromJson(item),
    ];
  }

  /// 集合竞价快照（服务端单次上限 100 个 thscode，按 100 分片）。
  ///
  /// 分片响应合并为一个快照：时间戳/阶段/状态取首个分片，`total` 为实际返回条数。
  Future<AuctionSnapshot> fetchAuctionSnapshots(
    List<String> thscodes, {
    String stage = 'final',
  }) async {
    if (thscodes.isEmpty) {
      return const AuctionSnapshot();
    }
    final items = <AuctionQuote>[];
    int? timestamp;
    var phase = '';
    var dataStatus = '';
    for (final chunk in _chunk(thscodes, 100)) {
      final data = await _getObject(
        ApiEndpoints.aShareAuctionSnapshot,
        query: {'thscodes': chunk.join(','), 'stage': stage},
      );
      final snapshot = AuctionSnapshot.fromJson(data);
      timestamp ??= snapshot.timestamp;
      if (phase.isEmpty) {
        phase = snapshot.phase;
      }
      if (dataStatus.isEmpty) {
        dataStatus = snapshot.dataStatus;
      }
      items.addAll(snapshot.items);
    }
    return AuctionSnapshot(
      timestamp: timestamp,
      phase: phase,
      dataStatus: dataStatus,
      total: items.length,
      items: items,
    );
  }

  /// 短线风向标竞价基准（`GET /api/a-share/auction/short-term-benchmark`）。
  ///
  /// 省略 [date] 时服务端按上海时区当日查询，显式非交易日不会自动回退，
  /// 因此调用方应传 `MarketClock.tradeDate()`。
  Future<AuctionBenchmark> fetchShortTermBenchmark({DateTime? date}) async {
    final data = await _getObject(
      ApiEndpoints.aShareAuctionBenchmark,
      query: {if (date != null) 'date': _ymdDash(date)},
    );
    return AuctionBenchmark.fromJson(data);
  }

  /// 集合竞价机会筛选（`GET /api/a-share/special-data/auction-stock-opportunities`）。
  Future<AuctionOpportunityList> fetchAuctionOpportunities({
    DateTime? date,
    List<String> warnTypes = const [],
    String market = 'a_share',
    bool excludeSt = false,
    int page = 1,
    int size = 20,
    String sortBy = 'warn_time',
    String sortOrder = 'desc',
  }) async {
    final data = await _getObject(
      ApiEndpoints.aShareAuctionOpportunities,
      query: {
        if (date != null) 'date': _ymdDash(date),
        if (warnTypes.isNotEmpty) 'warn_types': warnTypes.join(','),
        'market': market,
        'exclude_st': '$excludeSt',
        'page': '$page',
        'size': '$size',
        'sort_by': sortBy,
        'sort_order': sortOrder,
      },
    );
    return AuctionOpportunityList.fromJson(data);
  }

  /// 集合竞价可选交易日期（升序返回，含 `latest_date`）。
  Future<AuctionOpportunityDates> fetchAuctionOpportunityDates() async {
    final data = await _getObject(ApiEndpoints.aShareAuctionOpportunityDates);
    return AuctionOpportunityDates.fromJson(data);
  }

  /// 个股异动原因列表（`GET /api/a-share/special-data/anomaly-analysis-list`）。
  /// 仅返回当日记录；`tagCodes` 取值见接口文档的六种异动标签。
  Future<AnomalyAnalysis> fetchAnomalyAnalysisList({
    List<String> tagCodes = const [],
  }) async {
    final data = await _getObject(
      ApiEndpoints.anomalyAnalysisList,
      query: {if (tagCodes.isNotEmpty) 'tag_codes': tagCodes.join(',')},
    );
    return AnomalyAnalysis.fromJson(data);
  }

  /// 按股票批量查询当日异动原因；去重前最多 50 个代码，按请求顺序返回匹配记录。
  Future<List<AnomalyItem>> fetchAnomalyAnalysisStock(
    List<String> thscodes,
  ) async {
    if (thscodes.isEmpty) {
      return const <AnomalyItem>[];
    }
    final result = <AnomalyItem>[];
    for (final chunk in _chunk(thscodes, 50)) {
      final data = await _getObject(
        ApiEndpoints.anomalyAnalysisStock,
        query: {'thscodes': chunk.join(',')},
      );
      result.addAll(AnomalyAnalysis.fromJson(data).items);
    }
    return result;
  }

  /// 日期区间异动解读（单次跨度 ≤30 天，全量最多 30 天）。
  Future<AnomalyNewsPage> fetchAnomalyNews({
    required DateTime begin,
    required DateTime end,
  }) async {
    final data = await _getObject(
      ApiEndpoints.newsAnomalyAnalysis,
      query: {'begin_date': _ymdDash(begin), 'end_date': _ymdDash(end)},
    );
    return AnomalyNewsPage.fromJson(data);
  }

  /// 港股认购与待上市日历；`status` ∈ subscribable / awaiting_listing。
  Future<List<HkIpoCalendarItem>> fetchHkIpoCalendar(String status) async {
    final data = await _getObject(
      ApiEndpoints.hkIpoCalendarList,
      query: {'status': status},
    );
    return [
      for (final item in _asList(data['item']))
        HkIpoCalendarItem.fromJson(item),
    ];
  }

  /// 港股递表记录；页码从 1 开始、每页 50 条，总数未知时为 null。
  Future<HkIpoApplicationPage> fetchHkIpoApplications({int page = 1}) async {
    final data = await _getObject(
      ApiEndpoints.hkIpoApplicationList,
      query: {'page': '$page'},
    );
    return HkIpoApplicationPage.fromJson(data);
  }

  /// 港股新股发行详情：招股价格区间、每手股数与入场费，不代表当前可认购。
  Future<HkIpoIssueDetail> fetchHkIpoIssueDetail(String issueCode) async {
    final data = await _getObject(
      ApiEndpoints.hkIpoIssueDetail,
      query: {'issue_code': issueCode},
    );
    return HkIpoIssueDetail.fromJson(data);
  }

  /// 热门话题首页 / 翻页。
  ///
  /// 上游 2026-12 起不再接受 `tab_id`（传即 `1002 Invalid parameter format`），
  /// 热门话题合并成一条流；这里不再传栏目，靠 `cursor` 翻页（见 U-20）。
  Future<NewsFeedPage> fetchHotTopics({
    String? cursor,
    int limit = 10,
    bool importantOnly = false,
  }) async {
    final data = await _getObject(
      ApiEndpoints.newsHotList,
      query: {
        'limit': '$limit',
        if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
        if (importantOnly) 'important_only': 'true',
      },
    );
    return NewsFeedPage.fromJson(data);
  }

  /// 资讯正文；`encodedSeq` 来自文章 URL 末段密文（如 `d99f04512552460424c`）。
  Future<NewsArticleDetail> fetchArticleDetail(
    String encodedSeq, {
    String clientType = 'WEB',
  }) async {
    final data = await _getObject(
      ApiEndpoints.newsArticleDetail,
      query: {'client_type': clientType, 'encoded_seq': encodedSeq},
    );
    return NewsArticleDetail.fromJson(data);
  }

  /// 资讯正文，依次尝试 WEB → PC → WEB_ENCRYPTED；
  /// 正文接口只接受新版密文 id（如 `d99f...`），旧版 `c682566591` 会返回 1002。
  Future<NewsArticleDetail> fetchArticleDetailWithFallback(
    String encodedSeq,
  ) async {
    AppException? first;
    for (final clientType in const ['WEB', 'PC', 'WEB_ENCRYPTED']) {
      try {
        return await fetchArticleDetail(encodedSeq, clientType: clientType);
      } on AppException catch (error) {
        first ??= error;
      }
    }
    throw first ?? const AppException(UnknownError());
  }

  /// 快讯列表；文档写 `seq='0'` 取首屏，但实测 0 返回 `1002`（栏目 seq 从 1 起）。
  Future<List<FlashItem>> fetchFlashList({
    int tagId = 21103,
    String seq = '0',
  }) async {
    final data = await _getObject(
      ApiEndpoints.newsFlashList,
      query: {'tag_id': '$tagId', 'seq': seq},
    );
    return [
      for (final item in _asList(data['items'])) FlashItem.fromJson(item),
    ];
  }

  /// 个股新闻；首屏 `offset='first'`，翻页用返回的 offset。
  Future<StockTimelinePage> fetchStockTimeline(
    String thscode, {
    String offset = 'first',
    int size = 20,
  }) async {
    final data = await _getObject(
      ApiEndpoints.newsStockTimeline,
      query: {'thscode': thscode, 'offset': offset, 'size': '$size'},
    );
    return StockTimelinePage.fromJson(data);
  }

  /// 快讯增量刷新：从已知最新 seq / 创建时间开始，只返回更新的条目。
  Future<List<FlashItem>> refreshFlash({
    required String seq,
    required int createTimeMs,
    int tagId = 21103,
  }) async {
    final data = await _getObject(
      ApiEndpoints.newsFlashRefresh,
      query: {
        'tag_id': '$tagId',
        'seq': seq,
        'create_time_ms': '$createTimeMs',
      },
    );
    return [
      for (final item in asMapList(data['items'])) FlashItem.fromJson(item),
    ];
  }

  /// 个股公告列表；`ctime` 为不透明游标（首屏 `0`），`classify` 取 `types[].value`。
  Future<StockNoticePage> fetchStockNotices(
    String thscode, {
    String ctime = '0',
    String classify = 'all',
    int limit = 20,
  }) async {
    final data = await _getObject(
      ApiEndpoints.newsNoticeList,
      query: {
        'thscode': thscode,
        'ctime': ctime,
        'classify': classify,
        'limit': '$limit',
      },
    );
    return StockNoticePage.fromJson(data);
  }

  /// 公告详情与结构化解读；`seq` 为调用方提供的公告序号。
  Future<NewsNoticeDetail> fetchNoticeDetail(String seq) async {
    final data = await _getObject(
      ApiEndpoints.newsNoticeDetail,
      query: {'seq': seq},
    );
    return NewsNoticeDetail.fromJson(data);
  }

  // ---------------------------------------------------------------------------
  // 元数据
  // ---------------------------------------------------------------------------

  /// 标的检索（名称 / 代码模糊搜索，`docs/api-contract.md` §3.4）。
  Future<List<Instrument>> searchTickers(
    String keyword, {
    int limit = 10,
    List<String>? assetTypes,
    String? exchange,
  }) async {
    final query = keyword.trim();
    if (query.isEmpty) {
      return const <Instrument>[];
    }
    final data = await _getObject(
      ApiEndpoints.tickerSearch,
      query: {
        'q': query,
        'limit': limit.clamp(1, AppConfig.searchLimitMax),
        if (assetTypes != null && assetTypes.isNotEmpty)
          'asset_type': assetTypes.join(','),
        if (exchange != null && exchange.isNotEmpty) 'exchange': exchange,
      },
    );
    final now = DateTime.now().millisecondsSinceEpoch;
    return _asList(data['item'])
        .map((item) => Instrument.fromJson(item).copyWith(updatedAt: now))
        .toList(growable: false);
  }

  /// 全量标的表的一页（`GET /api/meta/tickers/list`，上限 10000/页）。
  Future<List<Instrument>> fetchTickerCatalogPage({
    int limit = 10000,
    int offset = 0,
  }) async {
    final data = await _getObject(
      ApiEndpoints.tickerList,
      query: {'limit': limit, 'offset': offset},
    );
    final now = DateTime.now().millisecondsSinceEpoch;
    return _asList(data['item'])
        .map((item) => Instrument.fromJson(item).copyWith(updatedAt: now))
        .toList(growable: false);
  }

  /// 交易日历（`GET /api/a-share/calendar/trading-days`）。
  ///
  /// `start`/`end` 必须成对传入，跨度 ≤ 10 年；省略则服务端返回
  /// `[今日-1 年, 今日]`。返回的日期已去重升序，且截断到「日」精度。
  Future<List<DateTime>> fetchTradingDays({
    DateTime? start,
    DateTime? end,
  }) async {
    if ((start == null) != (end == null)) {
      throw ArgumentError('start 与 end 必须同时提供或同时省略');
    }
    final data = await _getObject(
      ApiEndpoints.tradingDays,
      query: {
        if (start != null && end != null) 'start_date': _ymd(start),
        if (start != null && end != null) 'end_date': _ymd(end),
      },
    );
    final days = <DateTime>{};
    for (final item in _asList(data['item'])) {
      final text = asString(item['date']);
      if (text != null && text.length == 8) {
        final year = int.tryParse(text.substring(0, 4));
        final month = int.tryParse(text.substring(4, 6));
        final day = int.tryParse(text.substring(6, 8));
        if (year != null && month != null && day != null) {
          days.add(DateTime(year, month, day));
          continue;
        }
      }
      final millis = asInt(item['date_ms']);
      if (millis != null) {
        // 服务端 date_ms 表示北京时间当日零点；按 UTC+8 取日历日，
        // 避免设备处于非中国时区时把交易日算到前一天。
        final parsed = DateTime.fromMillisecondsSinceEpoch(
          millis,
          isUtc: true,
        ).add(const Duration(hours: 8));
        days.add(DateTime(parsed.year, parsed.month, parsed.day));
      }
    }
    final sorted = days.toList()..sort();
    return sorted;
  }

  // ---------------------------------------------------------------------------
  // 内部工具
  // ---------------------------------------------------------------------------

  /// `yyyyMMdd`（交易日历等日期型 query 参数）。
  String _ymd(DateTime value) {
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}$month$day';
  }

  /// `yyyy-MM-dd`（特色数据的 `date` 参数）。
  String _ymdDash(DateTime value) {
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '${value.year}-$month-$day';
  }

  /// 发 GET、拆信封、返回 `data` 对象（非对象结构视为空对象）。
  Future<Map<String, dynamic>> _getObject(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    try {
      final response = await _dio.get<Object?>(
        path,
        queryParameters: query,
        options: Options(responseType: ResponseType.json),
      );
      final envelope = ApiEnvelope.parse<Map<String, dynamic>>(
        response.data,
        (raw) => raw is Map<String, dynamic> ? raw : <String, dynamic>{},
        allowEmptyData: true,
      );
      return envelope.data ?? <String, dynamic>{};
    } on DioException catch (e) {
      throw AppException(_mapDioException(e), e.stackTrace);
    } on TimeoutException {
      throw AppException(const NetworkError(isTimeout: true));
    }
  }

  List<Kline> _mapBars(
    List<Map<String, dynamic>> items, {
    required String thscode,
    required KlineInterval interval,
    required AdjustType adjust,
  }) {
    final now = DateTime.now().millisecondsSinceEpoch;
    return items
        .map(
          (item) => Kline.fromJson(item).copyWith(
            thscode: thscode,
            interval: interval,
            adjust: adjust,
            cachedAt: now,
          ),
        )
        .toList(growable: false);
  }

  AppError _mapDioException(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const NetworkError(isTimeout: true);
      case DioExceptionType.connectionError:
        return const OfflineError();
      case DioExceptionType.badCertificate:
        return const UnknownError(message: '证书校验失败');
      case DioExceptionType.cancel:
        return const UnknownError(message: '请求已取消');
      case DioExceptionType.badResponse:
        final status = e.response?.statusCode ?? 0;
        if (status == 401 || status == kForbiddenCode) {
          return AuthError(code: status);
        }
        if (status == 429) {
          return RateLimitError(
            retryAfter: _retryAfter(e.response),
            dailyLimited: isDailyLimitedPayload(e.response?.data),
          );
        }
        if (status >= 500) {
          return const NetworkError();
        }
        return UnknownError(message: '请求失败（HTTP $status）');
      case DioExceptionType.unknown:
        // 响应体无法解析（非 JSON）时 Dio 抛 unknown + FormatException，归为网络错误。
        if (e.error is FormatException) {
          return const NetworkError();
        }
        return const OfflineError();
      case DioExceptionType.transformTimeout:
        return const NetworkError(isTimeout: true);
    }
  }

  Duration? _retryAfter(Response<Object?>? response) {
    final raw = response?.headers.value('retry-after');
    final seconds = int.tryParse(raw ?? '');
    return seconds == null ? null : Duration(seconds: seconds);
  }

  static int? _asInt(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse('$value');
  }

  /// 服务端列表字段兼容：`item` 可能是 List，也可能是 `{list: []}` / `{item: []}`。
  static List<Map<String, dynamic>> _asList(Object? raw) {
    if (raw is List) {
      return raw.whereType<Map<String, dynamic>>().toList(growable: false);
    }
    if (raw is Map) {
      for (final key in const ['list', 'item', 'record', 'records']) {
        final nested = raw[key];
        if (nested is List) {
          return nested.whereType<Map<String, dynamic>>().toList(
            growable: false,
          );
        }
      }
    }
    return const <Map<String, dynamic>>[];
  }

  Iterable<List<T>> _chunk<T>(List<T> items, int size) sync* {
    for (var i = 0; i < items.length; i += size) {
      yield items.sublist(i, i + size > items.length ? items.length : i + size);
    }
  }

  /// 涨停股票池（`GET /api/a-share/special-data/limit-up-pool`）。
  Future<MarketPoolPage<LimitUpPoolItem>> fetchLimitUpPool({
    int? dateMs,
    int page = 1,
    int size = 50,
    String sortField = 'limit_up_time',
    String sortDir = 'desc',
  }) async {
    final data = await _getObject(
      ApiEndpoints.limitUpPool,
      query: {
        'date_ms': ?dateMs,
        'page': page,
        'size': size,
        'sort_field': sortField,
        'sort_dir': sortDir,
      },
    );
    return MarketPoolPage.fromJson(data, LimitUpPoolItem.fromJson);
  }

  /// 跌停股票池（`GET /api/a-share/special-data/limit-down-pool`）。
  Future<MarketPoolPage<LimitDownPoolItem>> fetchLimitDownPool({
    int? dateMs,
    int page = 1,
    int size = 50,
    String sortField = 'last_limit_time',
    String sortDir = 'desc',
  }) async {
    final data = await _getObject(
      ApiEndpoints.limitDownPool,
      query: {
        'date_ms': ?dateMs,
        'page': page,
        'size': size,
        'sort_field': sortField,
        'sort_dir': sortDir,
      },
    );
    return MarketPoolPage.fromJson(data, LimitDownPoolItem.fromJson);
  }

  /// 炸板股票池（`GET /api/a-share/special-data/limit-break-pool`）。
  Future<MarketPoolPage<LimitBreakPoolItem>> fetchLimitBreakPool({
    int? dateMs,
    int page = 1,
    int size = 50,
    String sortField = 'price_change_ratio_pct',
    String sortDir = 'desc',
  }) async {
    final data = await _getObject(
      ApiEndpoints.limitBreakPool,
      query: {
        'date_ms': ?dateMs,
        'page': page,
        'size': size,
        'sort_field': sortField,
        'sort_dir': sortDir,
      },
    );
    return MarketPoolPage.fromJson(data, LimitBreakPoolItem.fromJson);
  }

  /// QDII 额度汇总（`tab` 为单个分类，如 `nazhi100`）。
  Future<List<QdiiQuotaSummary>> fetchQdiiQuotaSummary(
    List<String> tabs,
  ) async {
    final items = _asList(
      await _getRaw(
        ApiEndpoints.fundQuotaSummary,
        query: {'tab': jsonEncode(tabs)},
      ),
    );
    return [for (final item in items) QdiiQuotaSummary.fromJson(item)];
  }

  /// QDII 额度列表（`data[].sub_tab[].fund_list[]`）。
  Future<List<QdiiQuotaGroup>> fetchQdiiQuotaList(
    String tab, {
    bool buy = false,
  }) async {
    final items = _asList(
      await _getRaw(
        ApiEndpoints.fundQuotaList,
        query: {
          'tab': jsonEncode([tab]),
          if (buy) 'buy': 'true',
        },
      ),
    );
    return [
      for (final item in items)
        for (final sub in asMapList(item['sub_tab']))
          QdiiQuotaGroup.fromJson(sub),
    ];
  }

  /// 取信封里的 `data` 原始值（可能是 List，`_getObject` 只处理对象）。
  Future<Object?> _getRaw(String path, {Map<String, dynamic>? query}) async {
    try {
      final response = await _dio.get<Object?>(
        path,
        queryParameters: query,
        options: Options(responseType: ResponseType.json),
      );
      final envelope = ApiEnvelope.parse<Object?>(
        response.data,
        (raw) => raw,
        allowEmptyData: true,
      );
      return envelope.data;
    } on DioException catch (e) {
      throw AppException(_mapDioException(e), e.stackTrace);
    } on TimeoutException {
      throw AppException(const NetworkError(isTimeout: true));
    }
  }
}
