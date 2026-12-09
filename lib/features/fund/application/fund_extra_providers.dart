import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/models/fund_extra.dart';
import '../../../core/models/kline.dart';

/// 基金数据 5 分钟内复用，切 Tab/滚动不重复请求（与 `fund_providers.dart` 同策略）。
void _keepAlive(Ref ref) {
  final link = ref.keepAlive();
  Timer(const Duration(minutes: 5), link.close);
}

String _isoDate(int millis) {
  final at = DateTime.fromMillisecondsSinceEpoch(millis);
  final month = at.month.toString().padLeft(2, '0');
  final day = at.day.toString().padLeft(2, '0');
  return '${at.year}-$month-$day';
}

/// 净值/价格走势的查询参数。
typedef FundNavQuery = ({String thscode, String range, String navType});

/// 场外基金单位净值序列。
final fundNavProvider = FutureProvider.autoDispose
    .family<FundNavSeries, FundNavQuery>((ref, q) {
      _keepAlive(ref);
      return ref
          .watch(hithinkClientProvider)
          .fetchFundNav(q.thscode, range: q.range, navType: q.navType);
    });

/// 历史分红。
final fundDividendsProvider = FutureProvider.autoDispose
    .family<FundDividends, String>((ref, thscode) {
      _keepAlive(ref);
      return ref.watch(hithinkClientProvider).fetchFundDividends(thscode);
    });

/// 基金公司详情。
final fundCompanyProvider = FutureProvider.autoDispose
    .family<FundCompany?, String>((ref, companyId) {
      _keepAlive(ref);
      return ref.watch(hithinkClientProvider).fetchFundCompany(companyId);
    });

/// 持有人结构（合并/独立两个口径）。
final fundHolderDetailProvider = FutureProvider.autoDispose
    .family<FundHolderDetail, String>((ref, thscode) {
      _keepAlive(ref);
      return ref.watch(hithinkClientProvider).fetchFundHolderDetail(thscode);
    });

/// 前十大持有人。
final fundTopHoldersProvider = FutureProvider.autoDispose
    .family<List<FundTopHolder>, String>((ref, thscode) {
      _keepAlive(ref);
      return ref.watch(hithinkClientProvider).fetchFundTopHolders(thscode);
    });

/// 基金经理资料。
final fundManagerProfileProvider = FutureProvider.autoDispose
    .family<FundManagerProfile?, String>((ref, managerId) {
      _keepAlive(ref);
      return ref
          .watch(hithinkClientProvider)
          .fetchFundManagerProfile(managerId);
    });

/// 基金经理经历（代表持仓）。
final fundManagerExperienceProvider = FutureProvider.autoDispose
    .family<FundManagerExperience, String>((ref, managerId) {
      _keepAlive(ref);
      return ref
          .watch(hithinkClientProvider)
          .fetchFundManagerExperience(managerId);
    });

/// 基金经理风格。
final fundManagerStyleProvider = FutureProvider.autoDispose
    .family<FundManagerStyle, String>((ref, managerId) {
      _keepAlive(ref);
      return ref.watch(hithinkClientProvider).fetchFundManagerStyle(managerId);
    });

/// 经理业绩查询参数（范围默认近一年，枚举见 `docs/llms-full.txt`）。
typedef FundManagerPerformanceQuery = ({String managerId, String range});

/// 基金经理业绩曲线（支持时间范围切换）。
final fundManagerPerformanceProvider = FutureProvider.autoDispose
    .family<FundManagerPerformance, FundManagerPerformanceQuery>((ref, q) {
      _keepAlive(ref);
      return ref
          .watch(hithinkClientProvider)
          .fetchFundManagerPerformance(q.managerId, range: q.range);
    });

/// 基金募集列表：`active` 当前募集 / `upcoming` 即将募集。
final fundOfferingsProvider = FutureProvider.autoDispose
    .family<List<FundOffering>, FundOfferingStatus>((ref, status) {
      _keepAlive(ref);
      return ref
          .watch(hithinkClientProvider)
          .fetchFundOfferings(subscribe: status.wire);
    });

/// 基金财务指标（按报告期倒序）。
final fundFinancialsProvider = FutureProvider.autoDispose
    .family<FundFinancials, String>((ref, thscode) {
      _keepAlive(ref);
      return ref.watch(hithinkClientProvider).fetchFundFinancials(thscode);
    });

/// 基金利润表（最近一期）。
final fundIncomeStatementProvider = FutureProvider.autoDispose
    .family<FundStatementSeries, String>((ref, thscode) {
      _keepAlive(ref);
      return ref.watch(hithinkClientProvider).fetchFundIncomeStatement(thscode);
    });

/// 基金资产负债表（最近一期）。
final fundBalanceSheetProvider = FutureProvider.autoDispose
    .family<FundStatementSeries, String>((ref, thscode) {
      _keepAlive(ref);
      return ref.watch(hithinkClientProvider).fetchFundBalanceSheet(thscode);
    });

/// 业绩指标历史查询（窗口天数：30/90/365/1826）。
typedef FundIndicatorQuery = ({String thscode, int days});

final fundIndicatorHistoryProvider = FutureProvider.autoDispose
    .family<FundIndicatorHistory, FundIndicatorQuery>((ref, query) {
      _keepAlive(ref);
      final now = DateTime.now();
      return ref
          .watch(hithinkClientProvider)
          .fetchFundIndicatorHistory(
            query.thscode,
            start: now.subtract(Duration(days: query.days)),
            end: now,
          );
    });

/// 持仓可选报告期。
typedef FundReportKind = ({String thscode, String kind, String reportType});
typedef FundHoldingQuery = ({
  String thscode,
  String kind,
  String reportType,
  int? endDateMs,
});

final fundReportDatesProvider = FutureProvider.autoDispose
    .family<List<FundReportDate>, FundReportKind>((ref, q) {
      _keepAlive(ref);
      return ref
          .watch(hithinkClientProvider)
          .fetchFundReportDates(
            q.thscode,
            kind: q.kind,
            reportType: q.reportType,
          );
    });

/// 某个报告期的股票/债券持仓（`endDateMs` 为空时取最新一期）。
final fundHoldingHistoryProvider = FutureProvider.autoDispose
    .family<FundHoldingHistory, FundHoldingQuery>((ref, q) async {
      _keepAlive(ref);
      var endMs = q.endDateMs;
      if (endMs == null) {
        final dates = await ref.watch(
          fundReportDatesProvider((
            thscode: q.thscode,
            kind: q.kind,
            reportType: q.reportType,
          )).future,
        );
        if (dates.isEmpty) return const FundHoldingHistory();
        endMs = dates.first.endDateMs;
      }
      if (endMs == null) return const FundHoldingHistory();
      final client = ref.watch(hithinkClientProvider);
      final endDate = _isoDate(endMs);
      return q.kind == 'bond'
          ? client.fetchFundBondHistory(
              q.thscode,
              reportType: q.reportType,
              endDate: endDate,
            )
          : client.fetchFundStockHistory(
              q.thscode,
              reportType: q.reportType,
              endDate: endDate,
            );
    });

/// 基金资讯：`offset` 游标逐页累加，详情页首屏取前 3 条、全量页滚动加载。
class FundNewsController
    extends FamilyAsyncNotifier<List<FundNewsItem>, String> {
  String? _offset;
  bool _hasMore = false;
  bool _loadingMore = false;

  @override
  Future<List<FundNewsItem>> build(String arg) async {
    _keepAlive(ref);
    final page = await ref.watch(hithinkClientProvider).fetchFundNewsPage(arg);
    _offset = page.nextOffset;
    _hasMore = page.hasMore;
    return page.items;
  }

  bool get hasMore => _hasMore;
  bool get loadingMore => _loadingMore;

  Future<void> loadMore() async {
    final offset = _offset;
    if (_loadingMore || !_hasMore || offset == null) return;
    _loadingMore = true;
    try {
      final page = await ref
          .read(hithinkClientProvider)
          .fetchFundNewsPage(arg, offset: offset);
      _offset = page.nextOffset;
      _hasMore = page.hasMore;
      final current = state.valueOrNull ?? const <FundNewsItem>[];
      state = AsyncData([...current, ...page.items]);
    } catch (_) {
      // 保留已加载内容。
    } finally {
      _loadingMore = false;
    }
  }
}

final fundNewsProvider =
    AsyncNotifierProvider.family<
      FundNewsController,
      List<FundNewsItem>,
      String
    >(FundNewsController.new);

/// 基金对比查询：代码集合 + 窗口天数（不同组合独立缓存）。
class FundCompareQuery {
  const FundCompareQuery({required this.codes, required this.days});

  final List<String> codes;
  final int days;

  String get _key => '${codes.join(',')}|$days';

  @override
  bool operator ==(Object other) =>
      other is FundCompareQuery && other._key == _key;

  @override
  int get hashCode => _key.hashCode;
}

/// 场内基金批量前复权日线（对比页一次拉齐，窗口按天数回推）。
final fundCompareProvider = FutureProvider.autoDispose
    .family<Map<String, List<Kline>>, FundCompareQuery>((ref, query) {
      _keepAlive(ref);
      final client = ref.watch(hithinkClientProvider);
      final end = DateTime.now();
      final start = end.subtract(Duration(days: query.days));
      return client.fetchFundPriceBatch(query.codes, start: start, end: end);
    });
