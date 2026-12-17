import '../../l10n/l10n.dart';
import 'fund_extra.dart';
import 'json_utils.dart';

/// 基金经理条目（`manager_info[]`）。
class FundManagerEntry {
  const FundManagerEntry({
    this.managerId,
    this.name,
    this.tenureReturnPct,
    this.tenureDays,
    this.startDateMs,
    this.endDateMs,
  });

  factory FundManagerEntry.fromJson(Map<String, Object?> json) {
    return FundManagerEntry(
      managerId: asString(json['manager_id']),
      name: asString(json['manager_name']),
      tenureReturnPct: asDouble(json['tenure_return_pct']),
      tenureDays: asInt(json['tenure_days']),
      startDateMs: asInt(json['start_date_ms']),
      endDateMs: asInt(json['end_date_ms']),
    );
  }

  final String? managerId;
  final String? name;
  final double? tenureReturnPct;
  final int? tenureDays;
  final int? startDateMs;
  final int? endDateMs;
}

/// 基金交易规则（`trade_rule[]`）。
class FundTradeRule {
  const FundTradeRule({this.title, this.displayTime, this.timeMs});

  factory FundTradeRule.fromJson(Map<String, Object?> json) {
    return FundTradeRule(
      title: asString(json['title']),
      displayTime: asString(json['display_time']),
      timeMs: asInt(json['time_ms']),
    );
  }

  final String? title;
  final String? displayTime;
  final int? timeMs;
}

/// 基金费率（`rate_info[]`）。
class FundRateInfo {
  const FundRateInfo({
    this.rateType,
    this.chargeMode,
    this.condition,
    this.standardRate,
    this.discountedRate,
  });

  factory FundRateInfo.fromJson(Map<String, Object?> json) {
    return FundRateInfo(
      rateType: asString(json['rate_type']),
      chargeMode: asString(json['charge_mode']),
      condition: asString(json['condition']),
      standardRate: asString(json['standard_rate']),
      discountedRate: asString(json['discounted_rate']),
    );
  }

  final String? rateType;
  final String? chargeMode;
  final String? condition;
  final String? standardRate;
  final String? discountedRate;
}

/// 基金档案（`/api/fund/profile/detail` 的 `data.item[0]`）。
class FundProfile {
  const FundProfile({
    required this.thscode,
    this.ticker,
    this.name,
    this.estabDateMs,
    this.companyId,
    this.management,
    this.managerName,
    this.managerId,
    this.scale,
    this.unitNav,
    this.managers = const <FundManagerEntry>[],
    this.tradeRules = const <FundTradeRule>[],
    this.rateInfos = const <FundRateInfo>[],
  });

  factory FundProfile.fromJson(Map<String, Object?> json) {
    return FundProfile(
      thscode: asString(json['thscode']) ?? '',
      ticker: asString(json['ticker']),
      name: asString(json['fund_name']),
      estabDateMs: asInt(json['estab_date']),
      companyId: asString(json['company_id']),
      management: asString(json['mgmt_name']),
      managerName: asString(json['manager_name']),
      managerId: () {
        final managers = asMapList(json['manager_info']);
        if (managers.isEmpty) return null;
        return asString(managers.first['manager_id']);
      }(),
      scale: asDouble(json['fund_scale']),
      unitNav: asDouble(json['unit_nav']),
      managers: asMapList(json['manager_info'])
          .map(FundManagerEntry.fromJson)
          .toList(growable: false),
      tradeRules: asMapList(json['trade_rule'])
          .map(FundTradeRule.fromJson)
          .toList(growable: false),
      rateInfos: asMapList(json['rate_info'])
          .map(FundRateInfo.fromJson)
          .toList(growable: false),
    );
  }

  final String thscode;
  final String? ticker;
  final String? name;
  final int? estabDateMs;
  final String? companyId;
  final String? management;
  final String? managerId;
  final String? managerName;
  final double? scale;
  final double? unitNav;
  final List<FundManagerEntry> managers;
  final List<FundTradeRule> tradeRules;
  final List<FundRateInfo> rateInfos;
}

/// 基金单只持仓（`holdings.item[]`）。
class FundHolding {
  const FundHolding({
    required this.thscode,
    this.ticker,
    this.name,
    this.assetType,
    this.ratio,
    this.changePct,
    this.marketValue,
    this.positionCount,
    this.securityMarketValueRatePct,
    this.rank,
    this.endDateMs,
  });

  factory FundHolding.fromJson(Map<String, Object?> json) {
    return FundHolding(
      thscode: asString(json['thscode']) ?? '',
      ticker: asString(json['ticker']),
      name: asString(json['stock_name']),
      assetType: asString(json['asset_type']),
      ratio: asDouble(json['hold_ratio']),
      changePct: asDouble(json['period_increase_rate_pct']),
      marketValue: asDouble(json['position_capital']),
      positionCount: asDouble(json['position_count']),
      securityMarketValueRatePct: asDouble(
        json['security_market_value_rate_pct'],
      ),
      rank: asInt(json['investment_rank']),
      endDateMs: asInt(json['end_date_ms']),
    );
  }

  final String thscode;
  final String? ticker;
  final String? name;

  /// 资产类型（`stock` / `bond` / `fund`）。
  final String? assetType;

  /// 占净值比（%）。
  final double? ratio;

  /// 较上期增减（%）。
  final double? changePct;

  /// 持仓市值（元）。
  final double? marketValue;

  /// 持仓数量（股/份）。
  final double? positionCount;

  /// 证券市值占比（%）。
  final double? securityMarketValueRatePct;

  /// 持仓排名。
  final int? rank;

  /// 报告期结束日期（毫秒）。
  final int? endDateMs;
}

/// 前十大（`rank` 1–10）按排名，其余 `rank=null` 按持仓占比降序。
int _compareFundHolding(FundHolding a, FundHolding b) {
  final ra = a.rank;
  final rb = b.rank;
  if (ra != null && rb != null) return ra.compareTo(rb);
  if (ra != null) return -1;
  if (rb != null) return 1;
  return (b.ratio ?? -1).compareTo(a.ratio ?? -1);
}

/// 基金持仓概览（`/api/fund/portfolio/holdings`）。
class FundHoldings {
  const FundHoldings({
    this.stockRatioPct,
    this.mainIndustry,
    this.concentrationRatio,
    this.totalStockRatioPct,
    this.totalBondRatioPct,
    this.totalFundRatioPct,
    this.turnoverRatePct,
    this.items = const <FundHolding>[],
  });

  factory FundHoldings.fromJson(Map<String, Object?> json) {
    return FundHoldings(
      stockRatioPct: asDouble(json['stock_ratio_pct']),
      mainIndustry: asString(json['main_industry']),
      concentrationRatio: asDouble(json['concentration_ratio']),
      totalStockRatioPct: asDouble(json['total_stock_ratio_pct']),
      totalBondRatioPct: asDouble(json['total_bond_ratio_pct']),
      totalFundRatioPct: asDouble(json['total_fund_ratio_pct']),
      turnoverRatePct: asDouble(json['turnover_rate_pct']),
      items: asMapList(json['item']).map(FundHolding.fromJson).toList()
        ..sort(_compareFundHolding),
    );
  }

  /// 股票仓位（%）。
  final double? stockRatioPct;
  final String? mainIndustry;

  /// 前十大集中度（0–1）。
  final double? concentrationRatio;

  /// 股票资产占比（%）。
  final double? totalStockRatioPct;

  /// 债券资产占比（%）。
  final double? totalBondRatioPct;

  /// 基金资产占比（%）。
  final double? totalFundRatioPct;

  /// 换手率（%）。
  final double? turnoverRatePct;

  final List<FundHolding> items;

  bool get hasData => items.isNotEmpty;
}

/// 区间指标（收益 / 回撤共用）。
class FundPeriodMetric {
  const FundPeriodMetric({
    this.periodKey,
    String? label,
    this.value,
    this.peerAverage,
    this.rank,
    this.rankTotal,
  }) : _rawLabel = label;

  /// 区间稳定标识（week / month / …），用于跨接口匹配与本地化。
  final String? periodKey;
  final String? _rawLabel;

  /// 展示用区间名，随当前语言变化。
  String get label => switch (periodKey) {
    'week' => L10n.current.coreFundPeriod1Week,
    'month' => L10n.current.coreFundPeriod1Month,
    'tmonth' => L10n.current.coreFundPeriod3Months,
    'hyear' => L10n.current.coreFundPeriod6Months,
    'year' => L10n.current.coreFundPeriod1Year,
    'twoyear' => L10n.current.coreFundPeriod2Years,
    'tyear' => L10n.current.coreFundPeriod3Years,
    'fyear' => L10n.current.coreFundPeriod5Years,
    'nowyear' => L10n.current.coreFundPeriodYtd,
    'now' => L10n.current.coreFundPeriodSinceInception,
    _ => _rawLabel ?? '--',
  };

  /// 收益或回撤（%，接口原值，已是百分数）。
  final double? value;

  /// 同类均值（%），仅收益有。
  final double? peerAverage;

  /// 同类排名（仅收益有）。
  final int? rank;

  /// 参与同类排名的基金总数（仅收益的 8 个区间有）。
  final int? rankTotal;

  bool get hasValue => value != null;
}

/// 基金区间收益（`/api/fund/performance/returns`）。
class FundReturns {
  const FundReturns({this.periods = const <FundPeriodMetric>[]});

  factory FundReturns.fromJson(Map<String, Object?> json) {
    final item =
        asMapList(json['item']).firstOrNull ?? const <String, Object?>{};
    const specs = <(String, String, String, String, String)>[
      (
        'week',
        'return_week',
        'peer_average_week',
        'rank_week',
        'rank_total_week',
      ),
      (
        'month',
        'return_month',
        'peer_average_month',
        'rank_month',
        'rank_total_month',
      ),
      (
        'tmonth',
        'return_tmonth',
        'peer_average_tmonth',
        'rank_tmonth',
        'rank_total_tmonth',
      ),
      (
        'hyear',
        'return_hyear',
        'peer_average_hyear',
        'rank_hyear',
        'rank_total_hyear',
      ),
      (
        'year',
        'return_year',
        'peer_average_year',
        'rank_year',
        'rank_total_year',
      ),
      (
        'twoyear',
        'return_twoyear',
        'peer_average_twoyear',
        'rank_twoyear',
        'rank_total_twoyear',
      ),
      (
        'tyear',
        'return_tyear',
        'peer_average_tyear',
        'rank_tyear',
        'rank_total_tyear',
      ),
      (
        'fyear',
        'return_fyear',
        'peer_average_fyear',
        'rank_fyear',
        'rank_total_fyear',
      ),
      ('nowyear', 'return_nowyear', '', '', ''),
      ('now', 'return_now', '', '', ''),
    ];
    return FundReturns(
      periods: [
        for (final (periodKey, valueKey, peerKey, rankKey, totalKey) in specs)
          FundPeriodMetric(
            periodKey: periodKey,
            value: asDouble(item[valueKey]),
            peerAverage: asDouble(item[peerKey]),
            rank: asInt(item[rankKey]),
            rankTotal: asInt(item[totalKey]),
          ),
      ],
    );
  }

  final List<FundPeriodMetric> periods;

  bool get hasData => periods.any((metric) => metric.hasValue);
}

/// 基金最大回撤（`/api/fund/performance/drawdowns`）。
class FundDrawdowns {
  const FundDrawdowns({this.periods = const <FundPeriodMetric>[]});

  factory FundDrawdowns.fromJson(Map<String, Object?> json) {
    final item =
        asMapList(json['item']).firstOrNull ?? const <String, Object?>{};
    const specs = <String>[
      'week',
      'month',
      'tmonth',
      'hyear',
      'year',
      'twoyear',
      'tyear',
      'fyear',
    ];
    return FundDrawdowns(
      periods: [
        for (final key in specs)
          FundPeriodMetric(periodKey: key, value: asDouble(item[key])),
      ],
    );
  }

  final List<FundPeriodMetric> periods;

  bool get hasData => periods.any((metric) => metric.hasValue);
}

/// 资产配置的某个报告期。
class FundAssetAllocationRow {
  const FundAssetAllocationRow({
    this.reportDateMs,
    this.stockPct,
    this.bondPct,
    this.depositPct,
    this.otherPct,
  });

  factory FundAssetAllocationRow.fromJson(Map<String, Object?> json) =>
      FundAssetAllocationRow(
        reportDateMs: asInt(json['report_date_ms']),
        stockPct: asDouble(json['stock_ratio_pct']),
        bondPct: asDouble(json['bond_ratio_pct']),
        depositPct: asDouble(json['deposit_ratio_pct']),
        otherPct: asDouble(json['other_ratio_pct']),
      );

  final int? reportDateMs;
  final double? stockPct;
  final double? bondPct;
  final double? depositPct;
  final double? otherPct;

  bool get hasData =>
      (stockPct ?? 0) > 0 ||
      (bondPct ?? 0) > 0 ||
      (depositPct ?? 0) > 0 ||
      (otherPct ?? 0) > 0;
}

/// 基金资产配置（`/api/fund/portfolio/asset-allocation`），接口返回多个报告期。
class FundAssetAllocation {
  const FundAssetAllocation({this.rows = const <FundAssetAllocationRow>[]});

  factory FundAssetAllocation.fromJson(Map<String, Object?> json) {
    final rows =
        <FundAssetAllocationRow>[
          for (final item in asMapList(json['item']))
            FundAssetAllocationRow.fromJson(item),
        ].where((row) => row.hasData).toList()..sort(
          (a, b) => (b.reportDateMs ?? 0).compareTo(a.reportDateMs ?? 0),
        );
    // 上游 report_date_ms 目前恒为 null，无法区分报告期：只保留首个报告期，
    // API 修复返回多期报告日后自动恢复多行切换（见 U-22）。
    if (rows.length > 1 && rows.every((row) => row.reportDateMs == null)) {
      return FundAssetAllocation(rows: [rows.first]);
    }
    return FundAssetAllocation(rows: rows);
  }

  /// 按报告日倒序；全 0 行已剔除。
  final List<FundAssetAllocationRow> rows;

  bool get hasData => rows.isNotEmpty;

  FundAssetAllocationRow? get latest => rows.isEmpty ? null : rows.first;
}

/// 行业配置的一项。
class FundIndustryWeight {
  const FundIndustryWeight({required this.name, this.ratioPct});

  final String name;
  final double? ratioPct;
}

/// 行业配置的某个报告期。
class FundIndustryPeriod {
  const FundIndustryPeriod({
    required this.reportPeriod,
    this.items = const <FundIndustryWeight>[],
  });

  final String reportPeriod;

  /// 按占比降序。
  final List<FundIndustryWeight> items;
}

/// 基金行业配置（`/api/fund/portfolio/industry-allocation`），接口返回多个报告期。
class FundIndustryAllocation {
  const FundIndustryAllocation({this.periods = const <FundIndustryPeriod>[]});

  factory FundIndustryAllocation.fromJson(Map<String, Object?> json) {
    final byPeriod = <String, List<Map<String, Object?>>>{};
    for (final item in asMapList(json['item'])) {
      final period = asString(item['report_period']) ?? '';
      if (period.isEmpty) continue;
      byPeriod.putIfAbsent(period, () => <Map<String, Object?>>[]).add(item);
    }
    final periods = <FundIndustryPeriod>[
      for (final entry in byPeriod.entries)
        FundIndustryPeriod(
          reportPeriod: entry.key,
          items: [
            for (final row
                in entry.value..sort(
                  (a, b) => (asDouble(b['ratio_pct']) ?? 0).compareTo(
                    asDouble(a['ratio_pct']) ?? 0,
                  ),
                ))
              FundIndustryWeight(
                name: asString(row['industry_name']) ?? '--',
                ratioPct: asDouble(row['ratio_pct']),
              ),
          ],
        ),
    ]..sort((a, b) => b.reportPeriod.compareTo(a.reportPeriod));
    return FundIndustryAllocation(periods: periods);
  }

  /// 按报告期倒序（`2026Q3` > `2026Q2`）。
  final List<FundIndustryPeriod> periods;

  bool get hasData => periods.any((period) => period.items.isNotEmpty);

  FundIndustryPeriod? get latest => periods.isEmpty ? null : periods.first;
}

/// 诊断某一年的五维评分。
class FundDiagnosticYear {
  const FundDiagnosticYear({
    required this.year,
    this.performance,
    this.antiRisk,
    this.fundamentals,
    this.company,
    this.manager,
    this.integrate,
  });

  factory FundDiagnosticYear.fromJson(Map<String, Object?> json) =>
      FundDiagnosticYear(
        year: asString(json['year']) ?? '',
        performance: asDouble(json['performance_capability_score']),
        antiRisk: asDouble(json['anti_risk_score']),
        fundamentals: asDouble(json['fundamentals_score']),
        company: asDouble(json['company_score']),
        manager: asDouble(json['manager_score']),
        integrate: asDouble(json['integrate_score']),
      );

  final String year;
  final double? performance;
  final double? antiRisk;
  final double? fundamentals;
  final double? company;
  final double? manager;
  final double? integrate;
}

/// 诊断里的概率 / 盈利区间条目（`profits` 为 0–1 小数）。
class FundDiagnosticOutlook {
  const FundDiagnosticOutlook({this.timeType, this.profits});

  factory FundDiagnosticOutlook.fromJson(Map<String, Object?> json) =>
      FundDiagnosticOutlook(
        timeType: asString(json['time_type']),
        profits: asDouble(json['profits']),
      );

  final String? timeType;
  final double? profits;

  String get label => switch (timeType) {
    'oMonth' => L10n.current.coreFundPeriod1Month,
    'tMonth' => L10n.current.coreFundPeriod3Months,
    'hYear' => L10n.current.coreFundPeriod6Months,
    'oYear' => L10n.current.coreFundPeriod1Year,
    'twoYear' => L10n.current.coreFundPeriod2Years,
    'tYear' => L10n.current.coreFundPeriod3Years,
    'fYear' => L10n.current.coreFundPeriod5Years,
    _ => timeType ?? '--',
  };
}

/// 基金诊断（`/api/fund/diagnostics/detail`）。
class FundDiagnostics {
  const FundDiagnostics({
    this.years = const <FundDiagnosticYear>[],
    this.peerYears = const <FundDiagnosticYear>[],
    this.probabilities = const <FundDiagnosticOutlook>[],
    this.ranges = const <FundDiagnosticOutlook>[],
    this.resiliences = const <FundResilience>[],
  });

  factory FundDiagnostics.fromJson(Map<String, Object?> json) {
    final item =
        asMapList(json['item']).firstOrNull ?? const <String, Object?>{};
    final peerRows = asMapList(item['peer_resilience']);
    return FundDiagnostics(
      years: [
        for (final row in asMapList(item['dimensions']))
          if ((asString(row['year']) ?? '').isNotEmpty)
            FundDiagnosticYear.fromJson(row),
      ],
      peerYears: [
        for (final row in asMapList(item['peer_dimensions']))
          if ((asString(row['year']) ?? '').isNotEmpty)
            FundDiagnosticYear.fromJson(row),
      ],
      probabilities: [
        for (final row in asMapList(item['probabilities']))
          FundDiagnosticOutlook.fromJson(row),
      ],
      ranges: [
        for (final row in asMapList(item['ranges']))
          FundDiagnosticOutlook.fromJson(row),
      ],
      resiliences: [
        for (final row in asMapList(item['resilience']))
          FundResilience.fromJson(row, peers: peerRows),
      ],
    );
  }

  final List<FundDiagnosticYear> years;

  /// 同类平均（`peer_dimensions`），用于「本基金 vs 同类」对比。
  final List<FundDiagnosticYear> peerYears;

  /// 上涨概率（`probabilities`，`profits` 为 0–1 小数）。
  final List<FundDiagnosticOutlook> probabilities;

  /// 盈利区间（`ranges`，`profits` 为 0–1 小数）。
  final List<FundDiagnosticOutlook> ranges;

  /// 韧性指标（最大回撤 / 夏普，含同类值）。
  final List<FundResilience> resiliences;

  bool get hasData =>
      years.isNotEmpty ||
      peerYears.isNotEmpty ||
      probabilities.isNotEmpty ||
      ranges.isNotEmpty ||
      resiliences.isNotEmpty;
}
