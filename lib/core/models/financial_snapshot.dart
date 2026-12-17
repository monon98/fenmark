import '../../l10n/l10n.dart';
import 'json_utils.dart';

/// 财报指标（`GET /api/a-share/financials/indicators`）。
///
/// 服务端按「能力」分组返回，指标值是字符串（可能为 `null`），这里统一转成 double。
class FinancialSnapshot {
  const FinancialSnapshot({
    required this.thscode,
    required this.report,
    required this.groups,
  });

  factory FinancialSnapshot.fromJson(Map<String, Object?> json) {
    final groups = <AbilityGroup>[];
    for (final raw in asMapList(json['abilities'])) {
      final ability = asString(raw['ability']) ?? '';
      final metrics = <FinancialMetric>[];
      for (final item in asMapList(raw['indicators'])) {
        final id = asString(item['index_id']) ?? '';
        if (id.isEmpty) {
          continue;
        }
        metrics.add(
          FinancialMetric(indexId: id, value: asDouble(item['value'])),
        );
      }
      if (ability.isNotEmpty) {
        groups.add(AbilityGroup(ability: ability, metrics: metrics));
      }
    }
    return FinancialSnapshot(
      thscode: asString(json['thscode']) ?? '',
      report: asString(json['report']) ?? '',
      groups: groups,
    );
  }

  final String thscode;

  /// 报告期，形如 `2025-3`（1 一季报 / 2 中报 / 3 三季报 / 4 年报）。
  final String report;
  final List<AbilityGroup> groups;

  bool get hasData => groups.any(
    (group) => group.metrics.any((metric) => metric.value != null),
  );

  /// 指标值；不存在或为 null 都返回 null。
  double? value(String indexId) {
    for (final group in groups) {
      for (final metric in group.metrics) {
        if (metric.indexId == indexId) {
          return metric.value;
        }
      }
    }
    return null;
  }

  /// 展示用报告期：「2025-3」→「2025 三季报」。
  String get reportLabel {
    final parts = report.split('-');
    if (parts.length != 2) {
      return report;
    }
    final name = switch (parts[1]) {
      '1' => L10n.current.coreReportFirstQuarter,
      '2' => L10n.current.coreReportInterim,
      '3' => L10n.current.coreReportThirdQuarter,
      '4' => L10n.current.coreReportAnnual,
      _ => null,
    };
    return name == null ? report : '${parts[0]} $name';
  }
}

class AbilityGroup {
  const AbilityGroup({required this.ability, required this.metrics});

  final String ability;
  final List<FinancialMetric> metrics;
}

class FinancialMetric {
  const FinancialMetric({required this.indexId, this.value});

  final String indexId;
  final double? value;
}
