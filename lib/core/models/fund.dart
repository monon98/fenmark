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
    this.ratio,
    this.changePct,
  });

  factory FundHolding.fromJson(Map<String, Object?> json) {
    return FundHolding(
      thscode: asString(json['thscode']) ?? '',
      ticker: asString(json['ticker']),
      name: asString(json['stock_name']),
      ratio: asDouble(json['hold_ratio']),
      changePct: asDouble(json['period_increase_rate_pct']),
    );
  }

  final String thscode;
  final String? ticker;
  final String? name;

  /// 占净值比（%）。
  final double? ratio;

  /// 较上期增减（%）。
  final double? changePct;
}

/// 基金持仓概览（`/api/fund/portfolio/holdings`）。
class FundHoldings {
  const FundHoldings({
    this.stockRatioPct,
    this.mainIndustry,
    this.concentrationRatio,
    this.items = const <FundHolding>[],
  });

  factory FundHoldings.fromJson(Map<String, Object?> json) {
    return FundHoldings(
      stockRatioPct: asDouble(json['stock_ratio_pct']),
      mainIndustry: asString(json['main_industry']),
      concentrationRatio: asDouble(json['concentration_ratio']),
      items: asMapList(json['item'])
          .map(FundHolding.fromJson)
          .toList(growable: false),
    );
  }

  /// 股票仓位（%）。
  final double? stockRatioPct;
  final String? mainIndustry;

  /// 前十大集中度（0–1）。
  final double? concentrationRatio;
  final List<FundHolding> items;

  bool get hasData => items.isNotEmpty;
}

/// 区间指标（收益 / 回撤共用）。
class FundPeriodMetric {
  const FundPeriodMetric({
    required this.label,
    this.value,
    this.peerAverage,
    this.rank,
  });

  final String label;

  /// 收益或回撤（%，接口原值，已是百分数）。
  final double? value;

  /// 同类均值（%），仅收益有。
  final double? peerAverage;

  /// 同类排名（仅收益有）。
  final int? rank;

  bool get hasValue => value != null;
}

/// 基金区间收益（`/api/fund/performance/returns`）。
class FundReturns {
  const FundReturns({this.periods = const <FundPeriodMetric>[]});

  factory FundReturns.fromJson(Map<String, Object?> json) {
    final item =
        asMapList(json['item']).firstOrNull ?? const <String, Object?>{};
    const specs = <(String, String, String, String, String)>[
      ('week', '近1周', 'return_week', 'peer_average_week', 'rank_week'),
      ('month', '近1月', 'return_month', 'peer_average_month', 'rank_month'),
      ('tmonth', '近3月', 'return_tmonth', 'peer_average_tmonth', 'rank_tmonth'),
      ('hyear', '近半年', 'return_hyear', 'peer_average_hyear', 'rank_hyear'),
      ('year', '近1年', 'return_year', 'peer_average_year', 'rank_year'),
      (
        'twoyear',
        '近2年',
        'return_twoyear',
        'peer_average_twoyear',
        'rank_twoyear',
      ),
      ('tyear', '近3年', 'return_tyear', 'peer_average_tyear', 'rank_tyear'),
      ('fyear', '近5年', 'return_fyear', 'peer_average_fyear', 'rank_fyear'),
    ];
    return FundReturns(
      periods: [
        for (final (_, label, valueKey, peerKey, rankKey) in specs)
          FundPeriodMetric(
            label: label,
            value: asDouble(item[valueKey]),
            peerAverage: asDouble(item[peerKey]),
            rank: asInt(item[rankKey]),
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
    const specs = <(String, String)>[
      ('week', '近1周'),
      ('month', '近1月'),
      ('tmonth', '近3月'),
      ('hyear', '近半年'),
      ('year', '近1年'),
      ('twoyear', '近2年'),
      ('tyear', '近3年'),
      ('fyear', '近5年'),
    ];
    return FundDrawdowns(
      periods: [
        for (final (key, label) in specs)
          FundPeriodMetric(label: label, value: asDouble(item[key])),
      ],
    );
  }

  final List<FundPeriodMetric> periods;

  bool get hasData => periods.any((metric) => metric.hasValue);
}

/// 基金资产配置（`/api/fund/portfolio/asset-allocation`）。
class FundAssetAllocation {
  const FundAssetAllocation({
    this.stockPct,
    this.bondPct,
    this.depositPct,
    this.otherPct,
  });

  factory FundAssetAllocation.fromJson(Map<String, Object?> json) {
    // 接口会返回多行，部分行全为 0；取合计最大的一行作为最新配置。
    Map<String, Object?> best = const <String, Object?>{};
    var bestSum = -1.0;
    for (final item in asMapList(json['item'])) {
      final sum =
          (asDouble(item['stock_ratio_pct']) ?? 0) +
          (asDouble(item['bond_ratio_pct']) ?? 0) +
          (asDouble(item['deposit_ratio_pct']) ?? 0) +
          (asDouble(item['other_ratio_pct']) ?? 0);
      if (sum > bestSum) {
        bestSum = sum;
        best = item;
      }
    }
    return FundAssetAllocation(
      stockPct: asDouble(best['stock_ratio_pct']),
      bondPct: asDouble(best['bond_ratio_pct']),
      depositPct: asDouble(best['deposit_ratio_pct']),
      otherPct: asDouble(best['other_ratio_pct']),
    );
  }

  final double? stockPct;
  final double? bondPct;
  final double? depositPct;
  final double? otherPct;

  bool get hasData =>
      stockPct != null ||
      bondPct != null ||
      depositPct != null ||
      otherPct != null;
}

/// 行业配置的一项。
class FundIndustryWeight {
  const FundIndustryWeight({required this.name, this.ratioPct});

  final String name;
  final double? ratioPct;
}

/// 基金行业配置（`/api/fund/portfolio/industry-allocation`），取最新报告期。
class FundIndustryAllocation {
  const FundIndustryAllocation({
    this.reportPeriod,
    this.items = const <FundIndustryWeight>[],
  });

  factory FundIndustryAllocation.fromJson(Map<String, Object?> json) {
    final byPeriod = <String, List<Map<String, Object?>>>{};
    for (final item in asMapList(json['item'])) {
      final period = asString(item['report_period']) ?? '';
      if (period.isEmpty) continue;
      byPeriod.putIfAbsent(period, () => <Map<String, Object?>>[]).add(item);
    }
    if (byPeriod.isEmpty) return const FundIndustryAllocation();
    // `2026Q3` 这类报告期按字符串比较即可取到最新。
    final latest = byPeriod.keys.reduce((a, b) => a.compareTo(b) >= 0 ? a : b);
    final rows = byPeriod[latest]!;
    rows.sort(
      (a, b) => (asDouble(b['ratio_pct']) ?? 0).compareTo(
        asDouble(a['ratio_pct']) ?? 0,
      ),
    );
    return FundIndustryAllocation(
      reportPeriod: latest,
      items: [
        for (final row in rows.take(10))
          FundIndustryWeight(
            name: asString(row['industry_name']) ?? '--',
            ratioPct: asDouble(row['ratio_pct']),
          ),
      ],
    );
  }

  final String? reportPeriod;
  final List<FundIndustryWeight> items;

  bool get hasData => items.isNotEmpty;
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

/// 基金诊断（`/api/fund/diagnostics/detail`）。
class FundDiagnostics {
  const FundDiagnostics({
    this.years = const <FundDiagnosticYear>[],
    this.peerYears = const <FundDiagnosticYear>[],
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
      resiliences: [
        for (final row in asMapList(item['resilience']))
          FundResilience.fromJson(row, peers: peerRows),
      ],
    );
  }

  final List<FundDiagnosticYear> years;

  /// 同类平均（`peer_dimensions`），用于「本基金 vs 同类」对比。
  final List<FundDiagnosticYear> peerYears;

  /// 韧性指标（最大回撤 / 夏普，含同类夏普）。
  final List<FundResilience> resiliences;

  bool get hasData => years.isNotEmpty;
}
