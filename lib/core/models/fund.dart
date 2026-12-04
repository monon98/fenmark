import 'json_utils.dart';

/// 基金经理条目（`manager_info[]`）。
class FundManagerEntry {
  const FundManagerEntry({this.name, this.tenureReturnPct, this.tenureDays});

  factory FundManagerEntry.fromJson(Map<String, Object?> json) {
    return FundManagerEntry(
      name: asString(json['manager_name']),
      tenureReturnPct: asDouble(json['tenure_return_pct']),
      tenureDays: asInt(json['tenure_days']),
    );
  }

  final String? name;
  final double? tenureReturnPct;
  final int? tenureDays;
}

/// 基金档案（`/api/fund/profile/detail` 的 `data.item[0]`）。
class FundProfile {
  const FundProfile({
    required this.thscode,
    this.ticker,
    this.name,
    this.estabDateMs,
    this.management,
    this.managerName,
    this.scale,
    this.unitNav,
    this.managers = const <FundManagerEntry>[],
  });

  factory FundProfile.fromJson(Map<String, Object?> json) {
    return FundProfile(
      thscode: asString(json['thscode']) ?? '',
      ticker: asString(json['ticker']),
      name: asString(json['fund_name']),
      estabDateMs: asInt(json['estab_date']),
      management: asString(json['mgmt_name']),
      managerName: asString(json['manager_name']),
      scale: asDouble(json['fund_scale']),
      unitNav: asDouble(json['unit_nav']),
      managers: asMapList(json['manager_info'])
          .map(FundManagerEntry.fromJson)
          .toList(growable: false),
    );
  }

  final String thscode;
  final String? ticker;
  final String? name;
  final int? estabDateMs;
  final String? management;
  final String? managerName;
  final double? scale;
  final double? unitNav;
  final List<FundManagerEntry> managers;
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
