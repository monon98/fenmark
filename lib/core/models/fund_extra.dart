import '../../l10n/l10n.dart';
import 'json_utils.dart';

/// 基金净值点（`/api/fund/performance/nav`）。
class FundNavPoint {
  const FundNavPoint({this.dateMs, this.unitNav, this.adjNav});

  factory FundNavPoint.fromJson(Map<String, Object?> json) => FundNavPoint(
    dateMs: asInt(json['nav_date']),
    unitNav: asDouble(json['unit_nav']),
    adjNav: asDouble(json['adj_nav']),
  );

  final int? dateMs;
  final double? unitNav;
  final double? adjNav;
}

/// 基金最新净值快照（`/api/fund/performance/nav-snapshot`）。
class FundNavSnapshot {
  const FundNavSnapshot({required this.thscode, this.unitNav, this.adjNav});

  factory FundNavSnapshot.fromJson(Map<String, Object?> json) =>
      FundNavSnapshot(
        thscode: asString(json['thscode']) ?? '',
        unitNav: asDouble(json['unit_nav']),
        adjNav: asDouble(json['adj_nav']),
      );

  final String thscode;
  final double? unitNav;
  final double? adjNav;
}

/// 基金净值序列（按日期升序）。
class FundNavSeries {
  const FundNavSeries({this.points = const <FundNavPoint>[]});

  factory FundNavSeries.fromJson(Map<String, Object?> json) => FundNavSeries(
    points: [
      for (final item in asMapList(json['item']))
        if (asInt(item['nav_date']) != null) FundNavPoint.fromJson(item),
    ]..sort((a, b) => (a.dateMs ?? 0).compareTo(b.dateMs ?? 0)),
  );

  final List<FundNavPoint> points;

  bool get hasData => points.length >= 2;
}

/// 基金分红记录。
class FundDividend {
  const FundDividend({
    this.perTenBeforeTax,
    this.perTenAfterTax,
    this.progress,
    this.publishDateMs,
    this.registrationDateMs,
    this.exDividendDateMs,
    this.paymentDateMs,
    this.reinvestmentDateMs,
    this.profitBaseDateMs,
    this.inDividendDateMs,
  });

  factory FundDividend.fromJson(Map<String, Object?> json) => FundDividend(
    perTenBeforeTax: asDouble(json['per_ten_cash_before_tax']),
    perTenAfterTax: asDouble(json['per_ten_cash_after_tax']),
    progress: asString(json['progress']),
    publishDateMs: asInt(json['publish_date_ms']),
    registrationDateMs: asInt(json['registration_date_ms']),
    exDividendDateMs: asInt(json['ex_dividend_date_ms']),
    paymentDateMs: asInt(json['payment_date_ms']),
    reinvestmentDateMs: asInt(json['reinvestment_date_ms']),
    profitBaseDateMs: asInt(json['profit_base_date_ms']),
    inDividendDateMs: asInt(json['in_dividend_date_ms']),
  );

  final double? perTenBeforeTax;
  final double? perTenAfterTax;
  final String? progress;
  final int? publishDateMs;
  final int? registrationDateMs;
  final int? exDividendDateMs;
  final int? paymentDateMs;
  final int? reinvestmentDateMs;
  final int? profitBaseDateMs;
  final int? inDividendDateMs;
}

/// 分红列表（按除息日倒序）。
class FundDividends {
  const FundDividends({this.count = 0, this.total, this.items = const []});

  factory FundDividends.fromJson(Map<String, Object?> json) => FundDividends(
    count: asInt(json['dividend_count']) ?? 0,
    total: asDouble(json['dividend_total']),
    items:
        [
          for (final item in asMapList(json['item']))
            if (asInt(item['ex_dividend_date_ms']) != null ||
                asInt(item['in_dividend_date_ms']) != null ||
                asDouble(item['per_ten_cash_before_tax']) != null ||
                asDouble(item['per_ten_cash_after_tax']) != null)
              FundDividend.fromJson(item),
        ]..sort(
          (a, b) =>
              (b.exDividendDateMs ?? 0).compareTo(a.exDividendDateMs ?? 0),
        ),
  );

  final int count;
  final double? total;
  final List<FundDividend> items;

  bool get hasData => count > 0 && items.isNotEmpty;
}

/// 基金公司详情（`/api/fund/companies/detail`）。
class FundCompany {
  const FundCompany({
    this.id,
    this.name,
    this.type,
    this.establishedDateMs,
    this.fundCount,
    this.scale,
  });

  factory FundCompany.fromJson(Map<String, Object?> json) => FundCompany(
    id: asString(json['company_id']),
    name: asString(json['company_name']),
    type: asString(json['company_type']),
    establishedDateMs: asInt(json['established_date_ms']),
    fundCount: asInt(json['fund_count']),
    scale: asDouble(json['scale']),
  );

  final String? id;
  final String? name;
  final String? type;
  final int? establishedDateMs;
  final int? fundCount;
  final double? scale;
}

/// 持有人结构的单一口径（`merge_scope`）。
class FundHolderEntry {
  const FundHolderEntry({
    this.mergeScope,
    this.reportDateMs,
    this.insPositionPct,
    this.holderAmount,
    this.avgHolderShare,
    this.psnlRatePct,
    this.staffHoldRatePct,
  });

  factory FundHolderEntry.fromJson(Map<String, Object?> json) =>
      FundHolderEntry(
        mergeScope: asString(json['merge_scope']),
        reportDateMs: asInt(json['report_date_ms']),
        insPositionPct: asDouble(json['ins_position']),
        holderAmount: asInt(json['holder_amount']),
        avgHolderShare: asDouble(json['avg_holder_share']),
        psnlRatePct: asDouble(json['psnl_rate']),
        staffHoldRatePct: asDouble(json['mgmt_staff_hold_rate']),
      );

  final String? mergeScope;
  final int? reportDateMs;

  /// 机构投资者占比（%）。
  final double? insPositionPct;

  /// 持有人户数。
  final int? holderAmount;

  /// 户均持有份额。
  final double? avgHolderShare;

  /// 个人投资者占比（%）。
  final double? psnlRatePct;

  /// 管理人员工持有比例（%）。
  final double? staffHoldRatePct;

  String get scopeLabel => switch (mergeScope) {
    'merged' => L10n.current.coreHolderScopeMerged,
    'separate' => L10n.current.coreHolderScopeSeparate,
    _ => L10n.current.coreHolderScopeDisclosure,
  };
}

/// 基金持有人结构（`/api/fund/holders/detail`），`merge_scope=all` 时最多两条。
class FundHolderDetail {
  const FundHolderDetail({
    this.timestampMs,
    this.items = const <FundHolderEntry>[],
  });

  factory FundHolderDetail.fromJson(Map<String, Object?> json) =>
      FundHolderDetail(
        timestampMs: asInt(json['timestamp']),
        items: [
          for (final item in asMapList(json['item']))
            FundHolderEntry.fromJson(item),
        ],
      );

  final int? timestampMs;
  final List<FundHolderEntry> items;

  bool get hasData => items.isNotEmpty;
}

/// 前十大持有人。
class FundTopHolder {
  const FundTopHolder({
    this.rank,
    this.holderCode,
    this.name,
    this.type,
    this.holdShare,
    this.holdRatePct,
    this.reportDateMs,
    this.publishDateMs,
  });

  factory FundTopHolder.fromJson(Map<String, Object?> json) => FundTopHolder(
    rank: asInt(json['rank']),
    holderCode: asString(json['holder_code']),
    name: asString(json['holder_name']),
    type: asString(json['holder_type']),
    holdShare: asDouble(json['hold_share']),
    holdRatePct: asDouble(json['hold_rate_pct']),
    reportDateMs: asInt(json['report_date_ms']),
    publishDateMs: asInt(json['publish_date_ms']),
  );

  final int? rank;
  final String? holderCode;
  final String? name;

  /// `institution` / `individual` 等。
  final String? type;
  final double? holdShare;
  final double? holdRatePct;
  final int? reportDateMs;
  final int? publishDateMs;
}

/// 基金经理资料（`/api/fund/managers/detail`）。
class FundManagerProfile {
  const FundManagerProfile({
    this.id,
    this.name,
    this.sex,
    this.degree,
    this.companyId,
    this.companyName,
    this.resume,
    this.photoUrl,
    this.annualReturnPct,
    this.maxReturnPct,
    this.radarComparison = const <Map<String, Object?>>[],
  });

  factory FundManagerProfile.fromJson(Map<String, Object?> json) =>
      FundManagerProfile(
        id: asString(json['manager_id']),
        name: asString(json['manager_name']),
        sex: asString(json['sex']),
        degree: asString(json['degree']),
        companyId: asString(json['company_id']),
        companyName: asString(json['company_name']),
        resume: asString(json['resume']),
        photoUrl: asString(json['photo_url']),
        annualReturnPct: asDouble(json['annual_return_pct']),
        maxReturnPct: asDouble(json['maximum_return_pct']),
        radarComparison: asMapList(json['radar_comparison']),
      );

  final String? id;
  final String? name;

  /// 性别（上游原值 `m` / `f`）。
  final String? sex;

  /// 学历。
  final String? degree;
  final String? companyId;
  final String? companyName;
  final String? resume;

  /// 头像链接。
  final String? photoUrl;

  /// 年化收益率（百分数原值）。
  final double? annualReturnPct;

  /// 最大收益率（百分数原值）。
  final double? maxReturnPct;

  /// 雷达图对比数据；上游未定义字段，保留原始结构。
  final List<Map<String, Object?>> radarComparison;
}

/// 经理重仓股。
class FundManagerHolding {
  const FundManagerHolding({this.name, this.code, this.scalePct});

  factory FundManagerHolding.fromJson(Map<String, Object?> json) =>
      FundManagerHolding(
        name: asString(json['trade_name']),
        code: asString(json['trade_code']),
        scalePct: asDouble(json['scale']),
      );

  final String? name;
  final String? code;

  /// 占净值比（%）。
  final double? scalePct;
}

/// 经理任职经历（`investment_history` 一项）。
class FundManagerCareer {
  const FundManagerCareer({
    this.code,
    this.name,
    this.type,
    this.start,
    this.end,
  });

  factory FundManagerCareer.fromJson(Map<String, Object?> json) =>
      FundManagerCareer(
        code: asString(json['code']),
        name: asString(json['name']),
        type: asString(json['type']),
        start: asString(json['start']),
        end: asString(json['end']),
      );

  final String? code;
  final String? name;

  /// 基金类型，如「混合型」。
  final String? type;
  final String? start;
  final String? end;
}

/// 经理获奖经历（`awards[]`）。
class FundManagerAward {
  const FundManagerAward({this.year, this.name, this.companyName});

  factory FundManagerAward.fromJson(Map<String, Object?> json) =>
      FundManagerAward(
        year: asString(json['award_year']),
        name: asString(json['award_name']),
        companyName: asString(json['company_name']),
      );

  final String? year;
  final String? name;
  final String? companyName;
}

/// 经理经历（`/api/fund/managers/experience`）。
class FundManagerExperience {
  const FundManagerExperience({
    this.holdings = const [],
    this.careers = const [],
    this.awards = const [],
  });

  factory FundManagerExperience.fromJson(Map<String, Object?> json) {
    final heavyList = asMapList(json['heavy_assets']);
    final heavyMap = asMap(json['heavy_assets']);
    final stock = heavyList.isNotEmpty
        ? asMapList(heavyList.first['stock'])
        : asMapList(heavyMap?['stock']);
    final history =
        asMap(json['investment_history']) ?? const <String, Object?>{};
    return FundManagerExperience(
      holdings: [
        for (final item in stock.take(5)) FundManagerHolding.fromJson(item),
      ],
      careers: [
        for (final value in history.values)
          if (asMap(value) != null) FundManagerCareer.fromJson(asMap(value)!),
      ],
      awards: [
        for (final item in asMapList(json['awards']))
          FundManagerAward.fromJson(item),
      ],
    );
  }

  final List<FundManagerHolding> holdings;
  final List<FundManagerCareer> careers;
  final List<FundManagerAward> awards;

  bool get hasData =>
      holdings.isNotEmpty || careers.isNotEmpty || awards.isNotEmpty;
}

/// 行业偏好记录（`industry_preferences[]`，年度/季度一条）。
class FundIndustryPreference {
  const FundIndustryPreference({
    this.reportTag,
    this.percents = const <double>[],
    this.totalFundScale,
  });

  factory FundIndustryPreference.fromJson(Map<String, Object?> json) {
    final raw = json['percent'];
    final percents = <double>[];
    if (raw is List) {
      for (final value in raw) {
        final num = asDouble(value);
        if (num != null) percents.add(num);
      }
    }
    return FundIndustryPreference(
      reportTag: asString(json['report_tag']),
      percents: percents,
      totalFundScale: asDouble(json['total_fund_scale']),
    );
  }

  /// 报告期标签，如 `2026Q3`。
  final String? reportTag;

  /// 各行业占比（0–1 小数，顺序由上游定义）。
  final List<double> percents;

  /// 报告期管理规模（元）。
  final double? totalFundScale;
}

/// 经理投资风格（`/api/fund/managers/investment-style`）。
class FundManagerStyle {
  const FundManagerStyle({
    this.representativeFundThscode,
    this.representativeFundTicker,
    this.representativeFundName,
    this.investmentIdea,
    this.totalFundScale,
    this.industryPreferences = const <FundIndustryPreference>[],
  });

  factory FundManagerStyle.fromJson(Map<String, Object?> json) =>
      FundManagerStyle(
        representativeFundThscode: asString(
          json['representative_fund_thscode'],
        ),
        representativeFundTicker: asString(json['representative_fund_ticker']),
        representativeFundName: asString(json['representative_fund_name']),
        investmentIdea: asString(json['investment_idea']),
        totalFundScale: asDouble(json['total_fund_scale']),
        industryPreferences: asMapList(json['industry_preferences'])
            .map(FundIndustryPreference.fromJson)
            .toList(growable: false),
      );

  final String? representativeFundThscode;
  final String? representativeFundTicker;
  final String? representativeFundName;

  /// 投资理念。
  final String? investmentIdea;

  /// 管理基金总规模（元）。
  final double? totalFundScale;

  /// 行业偏好（保留上游顺序）。
  final List<FundIndustryPreference> industryPreferences;
}

/// 经理业绩点：经理/同类（%）对比。
class FundManagerPerformancePoint {
  const FundManagerPerformancePoint({
    this.dateMs,
    this.managerPct,
    this.peerPct,
    this.benchmarkPct,
  });

  factory FundManagerPerformancePoint.fromJson(Map<String, Object?> json) =>
      FundManagerPerformancePoint(
        dateMs: asInt(json['date_ms']),
        managerPct: asDouble(json['manager_return_pct']),
        peerPct: asDouble(json['peer_return_pct']),
        benchmarkPct: asDouble(json['benchmark_return_pct']),
      );

  final int? dateMs;

  /// 基金经理收益率（百分数原值）。
  final double? managerPct;

  /// 同类收益率（百分数原值）。
  final double? peerPct;

  /// 基准收益率（百分数原值）。
  final double? benchmarkPct;
}

/// 经理业绩序列。
class FundManagerPerformance {
  const FundManagerPerformance({this.points = const []});

  factory FundManagerPerformance.fromJson(Map<String, Object?> json) =>
      FundManagerPerformance(
        points: [
          for (final item in asMapList(json['item']))
            if (asInt(item['date_ms']) != null)
              FundManagerPerformancePoint.fromJson(item),
        ]..sort((a, b) => (a.dateMs ?? 0).compareTo(b.dateMs ?? 0)),
      );

  final List<FundManagerPerformancePoint> points;

  bool get hasData => points.length >= 2;
}

/// 基金募集状态（`offerings/list` 的 `subscribe` 参数）。
enum FundOfferingStatus {
  active('active'),
  upcoming('upcoming');

  const FundOfferingStatus(this.wire);

  final String wire;

  String get label => switch (this) {
    FundOfferingStatus.active => L10n.current.coreFundOfferingActive,
    FundOfferingStatus.upcoming => L10n.current.coreFundOfferingUpcoming,
  };
}

/// 基金募集（`/api/fund/offerings/list`）。
class FundOffering {
  const FundOffering({
    required this.thscode,
    this.ticker,
    this.startMs,
    this.endMs,
  });

  factory FundOffering.fromJson(Map<String, Object?> json) => FundOffering(
    thscode: asString(json['thscode']) ?? '',
    ticker: asString(json['ticker']),
    startMs: asInt(json['subscription_start_ms']),
    endMs: asInt(json['subscription_end_ms']),
  );

  final String thscode;
  final String? ticker;
  final int? startMs;
  final int? endMs;
}

/// 基金财务指标（`/api/fund/financials/indicators`）。
class FundFinancialPeriod {
  const FundFinancialPeriod({
    this.startDateMs,
    this.endDateMs,
    this.publishDateMs,
    this.distributionProfit,
    this.currentProfit,
    this.currentIncome,
    this.distributionShareProfit,
    this.averageNavProfitMargin,
    this.averageShareCurrentProfit,
    this.shareNav,
    this.sumShareNav,
    this.assetNav,
    this.sumNavRate,
    this.navRate,
  });

  factory FundFinancialPeriod.fromJson(Map<String, Object?> json) =>
      FundFinancialPeriod(
        startDateMs: asInt(json['start_date_ms']),
        endDateMs: asInt(json['end_date_ms']),
        publishDateMs: asInt(json['publish_date_ms']),
        distributionProfit: asDouble(json['distribution_profit']),
        currentProfit: asDouble(json['current_profit']),
        currentIncome: asDouble(json['current_income']),
        distributionShareProfit: asDouble(json['distribution_share_profit']),
        averageNavProfitMargin: asDouble(json['average_nav_profit_margin']),
        averageShareCurrentProfit: asDouble(
          json['average_share_current_profit'],
        ),
        shareNav: asDouble(json['share_nav']),
        sumShareNav: asDouble(json['sum_share_nav']),
        assetNav: asDouble(json['asset_nav']),
        sumNavRate: asDouble(json['sum_nav_rate']),
        navRate: asDouble(json['nav_rate']),
      );

  final int? startDateMs;
  final int? endDateMs;
  final int? publishDateMs;

  /// 可分配利润。
  final double? distributionProfit;
  final double? currentProfit;
  final double? currentIncome;

  /// 每份可分配利润。
  final double? distributionShareProfit;

  /// 平均净值利润率（百分数原值）。
  final double? averageNavProfitMargin;

  /// 平均每份本期利润。
  final double? averageShareCurrentProfit;
  final double? shareNav;

  /// 累计单位净值。
  final double? sumShareNav;

  /// 基金资产净值。
  final double? assetNav;

  /// 累计净值增长率（百分数原值）。
  final double? sumNavRate;

  /// 净值增长率（百分数原值）。
  final double? navRate;
}

/// 基金财务指标序列（按报告期倒序，取最近若干期）。
class FundFinancials {
  const FundFinancials({this.periods = const []});

  factory FundFinancials.fromJson(Map<String, Object?> json) => FundFinancials(
    periods: [
      for (final item in asMapList(json['item']))
        if (asInt(item['end_date_ms']) != null)
          FundFinancialPeriod.fromJson(item),
    ]..sort((a, b) => (b.endDateMs ?? 0).compareTo(a.endDateMs ?? 0)),
  );

  final List<FundFinancialPeriod> periods;

  bool get hasData => periods.isNotEmpty;
}

/// 三表的一行（固定字段名 + 数值）。
class FundStatementRow {
  const FundStatementRow({this.labelKey, String? label, this.value})
    : _rawLabel = label;

  /// 词条键后缀（省略 `core` 前缀）；为 null 时回退到 [label] 原文。
  final String? labelKey;
  final String? _rawLabel;
  final double? value;

  /// 展示用指标名，随当前语言变化。
  String get label => switch (labelKey) {
    'fundIncome' => L10n.current.coreFundIncome,
    'fundIncomeTotal' => L10n.current.coreFundIncomeTotal,
    'fundIncomeInvestment' => L10n.current.coreFundIncomeInvestment,
    'fundIncomeStockInvestment' => L10n.current.coreFundIncomeStockInvestment,
    'fundIncomeBondInvestment' => L10n.current.coreFundIncomeBondInvestment,
    'fundIncomeFundInvestment' => L10n.current.coreFundIncomeFundInvestment,
    'fundIncomeDividend' => L10n.current.coreFundIncomeDividend,
    'fundIncomeInterest' => L10n.current.coreFundIncomeInterest,
    'fundIncomeFairValue' => L10n.current.coreFundIncomeFairValue,
    'fundIncomeExchange' => L10n.current.coreFundIncomeExchange,
    'fundIncomeOther' => L10n.current.coreFundIncomeOther,
    'fundIncomeFee' => L10n.current.coreFundIncomeFee,
    'fundIncomeTotalFee' => L10n.current.coreFundIncomeTotalFee,
    'fundIncomeManagerReward' => L10n.current.coreFundIncomeManagerReward,
    'fundIncomeCustodianFee' => L10n.current.coreFundIncomeCustodianFee,
    'fundIncomeTransactionCost' => L10n.current.coreFundIncomeTransactionCost,
    'fundIncomeTaxSurcharge' => L10n.current.coreFundIncomeTaxSurcharge,
    'fundIncomeProfitTotal' => L10n.current.coreFundIncomeProfitTotal,
    'fundIncomeNetProfit' => L10n.current.coreFundIncomeNetProfit,
    'fundBalanceTotalAssets' => L10n.current.coreFundBalanceTotalAssets,
    'fundBalanceBankDeposit' => L10n.current.coreFundBalanceBankDeposit,
    'fundBalanceFundInvestment' => L10n.current.coreFundBalanceFundInvestment,
    'fundBalanceStockInvestment' => L10n.current.coreFundBalanceStockInvestment,
    'fundBalanceBondInvestment' => L10n.current.coreFundBalanceBondInvestment,
    'fundBalanceTransactionalFinancialAssets' =>
      L10n.current.coreFundBalanceTransactionalFinancialAssets,
    'fundBalanceOtherAssets' => L10n.current.coreFundBalanceOtherAssets,
    'fundBalanceTotalLiability' => L10n.current.coreFundBalanceTotalLiability,
    'fundBalanceOtherLiability' => L10n.current.coreFundBalanceOtherLiability,
    'fundBalanceOwnerTotalEquity' =>
      L10n.current.coreFundBalanceOwnerTotalEquity,
    'fundBalanceUndistributedProfit' =>
      L10n.current.coreFundBalanceUndistributedProfit,
    'fundBalanceLiabilityAndOwnerEquity' =>
      L10n.current.coreFundBalanceLiabilityAndOwnerEquity,
    _ => _rawLabel ?? labelKey ?? '--',
  };
}

/// 基金三表的一期（报告期 + 固定字段行）。
class FundStatementPeriod {
  const FundStatementPeriod({
    this.startDateMs,
    this.endDateMs,
    this.publishDateMs,
    this.rows = const [],
  });

  final int? startDateMs;
  final int? endDateMs;
  final int? publishDateMs;
  final List<FundStatementRow> rows;

  bool get hasData => rows.any((row) => row.value != null);
}

/// 基金三表序列（按报告期倒序，展示全部返回期数）。
class FundStatementSeries {
  const FundStatementSeries({this.periods = const []});

  factory FundStatementSeries.fromJson(
    Map<String, Object?> json, {
    required List<(String, String)> fields,
  }) {
    final periods = [
      for (final item in asMapList(json['item']))
        if (asInt(item['end_date_ms']) != null)
          FundStatementPeriod(
            startDateMs: asInt(item['start_date_ms']),
            endDateMs: asInt(item['end_date_ms']),
            publishDateMs: asInt(item['publish_date_ms']),
            rows: [
              for (final (key, labelKey) in fields)
                FundStatementRow(
                  labelKey: labelKey,
                  value: asDouble(item[key]),
                ),
            ],
          ),
    ]..sort((a, b) => (b.endDateMs ?? 0).compareTo(a.endDateMs ?? 0));
    return FundStatementSeries(periods: periods);
  }

  final List<FundStatementPeriod> periods;

  bool get hasData => periods.isNotEmpty;
}

/// 业绩指标历史点（Rsi / 唐奇安通道 / 跟踪指数 PE 五年分位）。
class FundIndicatorPoint {
  const FundIndicatorPoint({
    this.dateMs,
    this.rsi,
    this.donchian,
    this.pePercentile,
  });

  factory FundIndicatorPoint.fromJson(Map<String, Object?> json) =>
      FundIndicatorPoint(
        dateMs: asInt(json['date_ms']),
        rsi: asDouble(json['rsi_pct']),
        donchian: asDouble(json['donchian_channel']),
        pePercentile: asDouble(json['track_index_pe_ttm_five_year_percentile']),
      );

  final int? dateMs;
  final double? rsi;
  final double? donchian;
  final double? pePercentile;
}

/// 业绩指标历史序列。
class FundIndicatorHistory {
  const FundIndicatorHistory({this.points = const []});

  factory FundIndicatorHistory.fromJson(Map<String, Object?> json) =>
      FundIndicatorHistory(
        points: [
          for (final item in asMapList(json['item']))
            if (asInt(item['date_ms']) != null)
              FundIndicatorPoint.fromJson(item),
        ]..sort((a, b) => (a.dateMs ?? 0).compareTo(b.dateMs ?? 0)),
      );

  final List<FundIndicatorPoint> points;

  bool get hasData => points.isNotEmpty;
}

/// 基金定期报告的股票/债券持仓历史条目。
class FundHoldingHistoryItem {
  const FundHoldingHistoryItem({
    this.code,
    this.name,
    this.ratioPct,
    this.marketValue,
    this.changePct,
    this.rank,
  });

  factory FundHoldingHistoryItem.fromJson(Map<String, Object?> json) =>
      FundHoldingHistoryItem(
        code: asString(json['thscode']),
        name: asString(json['name']),
        ratioPct: asDouble(json['hold_ratio']),
        marketValue: asDouble(json['market_value']),
        changePct: asDouble(json['period_increase_pct']),
        rank: asInt(json['rank']),
      );

  final String? code;
  final String? name;
  final double? ratioPct;
  final double? marketValue;
  final double? changePct;
  final int? rank;
}

/// 某一报告期的持仓历史。
class FundHoldingHistory {
  const FundHoldingHistory({
    this.reportType,
    this.endDateMs,
    this.items = const [],
  });

  factory FundHoldingHistory.fromJson(Map<String, Object?> json) {
    final items = asMapList(json['item']);
    final first = items.isEmpty ? const <String, Object?>{} : items.first;
    return FundHoldingHistory(
      reportType: asString(first['report_type']),
      endDateMs: asInt(first['end_date_ms']),
      items: ([for (final item in items) FundHoldingHistoryItem.fromJson(item)])
        ..sort(_compareHistoryItem),
    );
  }

  final String? reportType;
  final int? endDateMs;
  final List<FundHoldingHistoryItem> items;

  bool get hasData => items.isNotEmpty;
}

/// 前十大（`rank` 1–10）按排名，其余 `rank=null` 按持仓占比降序。
int _compareHistoryItem(FundHoldingHistoryItem a, FundHoldingHistoryItem b) {
  final ra = a.rank;
  final rb = b.rank;
  if (ra != null && rb != null) return ra.compareTo(rb);
  if (ra != null) return -1;
  if (rb != null) return 1;
  return (b.ratioPct ?? -1).compareTo(a.ratioPct ?? -1);
}

/// 报告期（`stock-report-dates` / `bond-report-dates`）。
class FundReportDate {
  const FundReportDate({
    this.type,
    this.typeName,
    this.startDateMs,
    this.endDateMs,
  });

  factory FundReportDate.fromJson(Map<String, Object?> json) => FundReportDate(
    type: asString(json['report_type']),
    typeName: asString(json['report_type_name']),
    startDateMs: asInt(json['start_date_ms']),
    endDateMs: asInt(json['end_date_ms']),
  );

  final String? type;
  final String? typeName;
  final int? startDateMs;
  final int? endDateMs;
}

/// 基金诊断里的同类对比与韧性指标。
class FundResilience {
  const FundResilience({
    this.timeType,
    this.maxDown,
    this.peerMaxDown,
    this.sharpe,
    this.peerSharpe,
  });

  factory FundResilience.fromJson(
    Map<String, Object?> json, {
    required List<Map<String, Object?>> peers,
  }) {
    final timeType = asString(json['time_type']);
    final peer = peers.firstWhere(
      (item) => asString(item['time_type']) == timeType,
      orElse: () => const <String, Object?>{},
    );
    return FundResilience(
      timeType: timeType,
      maxDown: asDouble(json['max_down']),
      peerMaxDown: asDouble(peer['max_down']),
      sharpe: asDouble(json['sharpe']),
      peerSharpe: asDouble(peer['sharpe']),
    );
  }

  final String? timeType;
  final double? maxDown;
  final double? peerMaxDown;
  final double? sharpe;
  final double? peerSharpe;

  String get label => switch (timeType) {
    'hYear' => L10n.current.coreFundPeriod6Months,
    'oYear' => L10n.current.coreFundPeriod1Year,
    'twoYear' => L10n.current.coreFundPeriod2Years,
    'tYear' => L10n.current.coreFundPeriod3Years,
    'fYear' => L10n.current.coreFundPeriod5Years,
    _ => timeType ?? '--',
  };
}

/// 利润表关键行（接口字段 → 词条键后缀）。
const List<(String, String)> fundIncomeFields = [
  ('income', 'fundIncome'),
  ('total_income', 'fundIncomeTotal'),
  ('investment_income', 'fundIncomeInvestment'),
  ('stock_investment_income', 'fundIncomeStockInvestment'),
  ('bond_investment_income', 'fundIncomeBondInvestment'),
  ('fund_investment_income', 'fundIncomeFundInvestment'),
  ('dividend_income', 'fundIncomeDividend'),
  ('interest_income', 'fundIncomeInterest'),
  ('fair_value_income', 'fundIncomeFairValue'),
  ('exchange_income', 'fundIncomeExchange'),
  ('other_income', 'fundIncomeOther'),
  ('fee', 'fundIncomeFee'),
  ('total_fee', 'fundIncomeTotalFee'),
  ('manager_reward', 'fundIncomeManagerReward'),
  ('custodian_fee', 'fundIncomeCustodianFee'),
  ('transaction_cost', 'fundIncomeTransactionCost'),
  ('tax_surcharge', 'fundIncomeTaxSurcharge'),
  ('total_profit', 'fundIncomeProfitTotal'),
  ('net_profit', 'fundIncomeNetProfit'),
];

/// 资产负债表全部行。
const List<(String, String)> fundBalanceFields = [
  ('total_assets', 'fundBalanceTotalAssets'),
  ('bank_deposit', 'fundBalanceBankDeposit'),
  ('fund_investment', 'fundBalanceFundInvestment'),
  ('stock_investment', 'fundBalanceStockInvestment'),
  ('bond_investment', 'fundBalanceBondInvestment'),
  ('transactional_financial_assets', 'fundBalanceTransactionalFinancialAssets'),
  ('other_assets', 'fundBalanceOtherAssets'),
  ('total_liability', 'fundBalanceTotalLiability'),
  ('other_liability', 'fundBalanceOtherLiability'),
  ('owner_total_equity', 'fundBalanceOwnerTotalEquity'),
  ('undistributed_profit', 'fundBalanceUndistributedProfit'),
  ('liability_and_owner_equity', 'fundBalanceLiabilityAndOwnerEquity'),
];

/// 基金资讯条目（`GET /api/fund/news/article-list`）。
/// 基金资讯分页（`/api/fund/news/article-list`，`offset` 为不透明游标）。
class FundNewsPage {
  const FundNewsPage({
    this.items = const <FundNewsItem>[],
    this.nextOffset,
    this.hasMore = false,
  });

  factory FundNewsPage.fromJson(Map<String, Object?> json) => FundNewsPage(
    items: [
      for (final item in asMapList(json['item'])) FundNewsItem.fromJson(item),
    ],
    nextOffset: asString(json['offset']),
    hasMore: json['has_more'] == true,
  );

  final List<FundNewsItem> items;

  /// 下一页游标；`hasMore=false` 时为 null。
  final String? nextOffset;
  final bool hasMore;
}

class FundNewsItem {
  const FundNewsItem({
    this.id,
    this.title,
    this.url,
    this.source,
    this.createdAtMs,
  });

  factory FundNewsItem.fromJson(Map<String, Object?> json) => FundNewsItem(
    id: asString(json['id']),
    title: asString(json['title']),
    url: asString(json['url']) ?? asString(json['jump_url']),
    source: asString(json['source']) ?? asString(json['author']),
    createdAtMs:
        asInt(json['create_time_ms']) ?? asInt(json['publish_time_ms']),
  );

  final String? id;
  final String? title;
  final String? url;
  final String? source;
  final int? createdAtMs;
}
