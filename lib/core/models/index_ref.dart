import '../../l10n/l10n.dart';
import 'json_utils.dart';

/// 个股所属的指数/板块（`GET /api/a-share-index/constituents/ths-index-list-by-stock`）。
///
/// 服务端 `type` 实测四类：
/// - `tszs`：同花顺特色/规模指数（沪深300、中证500 等，数量最多）；
/// - `cn_concept`：概念板块；
/// - `industry`：行业板块；
/// - `region`：地域板块。
class IndexRef {
  const IndexRef({required this.thscode, required this.name, this.type = ''});

  factory IndexRef.fromJson(Map<String, dynamic> json) => IndexRef(
    thscode: asString(json['thscode']) ?? '',
    name: asString(json['name']) ?? '',
    type: asString(json['type']) ?? '',
  );

  /// 指数代码，如 `881273.TI` / `000300.SH`。
  final String thscode;

  final String name;

  /// 服务端原始类型：`tszs` / `cn_concept` / `industry` / `region`。
  final String type;

  /// 类型中文名；未知类型回退「板块」。
  String get typeLabel => switch (type) {
    'industry' => L10n.current.coreIndexTypeIndustry,
    'region' => L10n.current.coreIndexTypeRegion,
    'cn_concept' => L10n.current.coreIndexTypeConcept,
    'tszs' => L10n.current.coreIndexTypeIndex,
    _ => L10n.current.coreIndexTypeBoard,
  };
}
