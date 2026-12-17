import '../../l10n/l10n.dart';
import 'json_utils.dart';

/// QDII 额度汇总（`/api/fund/quota/summary` 的 `data[0]`）。
///
/// 数值以字符串原样返回（接口约定），这里保留字符串避免精度丢失。
class QdiiQuotaSummary {
  const QdiiQuotaSummary({
    this.name = '',
    this.unlimited = '',
    this.totalLimit = '',
    this.total = '',
    this.buy = '',
  });

  factory QdiiQuotaSummary.fromJson(Map<String, Object?> json) =>
      QdiiQuotaSummary(
        name: asString(json['name']) ?? '',
        unlimited: asString(json['unlimited']) ?? '',
        totalLimit: asString(json['total_limit']) ?? '',
        total: asString(json['total']) ?? '',
        buy: asString(json['buy']) ?? '',
      );

  final String name;
  final String unlimited;

  /// 展示名（纳指100 / 美股科技 / 标普 / 亚太 / 欧洲）。
  String get label => qdiiQuotaLabelOf(name);
  final String totalLimit;
  final String total;
  final String buy;
}

/// 单只 QDII 基金的额度信息。
class QdiiQuotaFund {
  const QdiiQuotaFund({
    required this.thscode,
    required this.name,
    this.quota,
    this.yearReturn,
    this.classify = const [],
  });

  factory QdiiQuotaFund.fromJson(Map<String, Object?> json) => QdiiQuotaFund(
    thscode: asString(json['thscode']) ?? '',
    name: asString(json['fund_name']) ?? '',
    quota: asString(json['quota']),
    yearReturn: asString(json['year']),
    classify: [
      for (final item in (json['classify'] as List? ?? const []))
        if (item is String) item,
    ],
  );

  final String thscode;
  final String name;

  /// `null` 表示无限额。
  final String? quota;

  /// 近一年收益率（字符串，可能是百分数原值）。
  final String? yearReturn;
  final List<String> classify;

  bool get unlimited => quota == null || quota!.isEmpty;
  double? get yearReturnPct => double.tryParse(yearReturn ?? '');
}

/// 额度列表的一个子分类。
class QdiiQuotaGroup {
  const QdiiQuotaGroup({required this.name, required this.funds});

  factory QdiiQuotaGroup.fromJson(Map<String, Object?> json) => QdiiQuotaGroup(
    name: asString(json['name']) ?? '',
    funds: [
      for (final item in asMapList(json['fund_list']))
        QdiiQuotaFund.fromJson(item),
    ],
  );

  final String name;
  final List<QdiiQuotaFund> funds;
}

/// 额度汇总分类的展示名（接口 `name` 枚举：nazhi100/meigukeji/biaopu/yatai/ouzhou）。
String qdiiQuotaLabelOf(String name) => switch (name) {
  'nazhi100' => L10n.current.coreQdiiQuotaNazhi100,
  'meigukeji' => L10n.current.coreQdiiQuotaMeigukeji,
  'biaopu' => L10n.current.coreQdiiQuotaBiaopu,
  'yatai' => L10n.current.coreQdiiQuotaYatai,
  'ouzhou' => L10n.current.coreQdiiQuotaOuzhou,
  _ => name.isEmpty ? L10n.current.coreQdiiQuotaUncategorized : name,
};

/// 额度列表分类（`/api/fund/quota/list` 的 `tab` 枚举，与汇总分类不同）。
enum QdiiQuotaListTab {
  remen('remen'),
  meiguo('meiguo'),
  yatai('yatai'),
  ouzhou('ouzhou');

  const QdiiQuotaListTab(this.code);

  final String code;

  String get label => switch (this) {
    QdiiQuotaListTab.remen => L10n.current.coreQdiiTabHot,
    QdiiQuotaListTab.meiguo => L10n.current.coreQdiiTabUs,
    QdiiQuotaListTab.yatai => L10n.current.coreQdiiQuotaYatai,
    QdiiQuotaListTab.ouzhou => L10n.current.coreQdiiQuotaOuzhou,
  };
}

/// 额度汇总的全部分类代码（用于一次取全部汇总）。
const List<String> kQdiiQuotaSummaryTabs = <String>[
  'nazhi100',
  'meigukeji',
  'biaopu',
  'yatai',
  'ouzhou',
];
