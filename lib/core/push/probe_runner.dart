import '../../l10n/l10n.dart';
import 'probe_result.dart';
import 'probe_targets.dart';

/// 一次取数的原始结果（由调用方提供，通常是 Dio 响应或异常）。
class ProbeFetch {
  const ProbeFetch({this.payload, this.statusCode, this.error});

  final Map<String, dynamic>? payload;
  final int? statusCode;
  final String? error;
}

typedef ProbeFetcher = Future<ProbeFetch> Function(ProbeTarget target);

/// 探针报告：全部结果 + 聚合统计。
class ProbeReport {
  const ProbeReport({required this.results, required this.startedAt});

  final List<ProbeResult> results;
  final DateTime startedAt;

  int get total => results.length;
  int get passed => results.where((r) => r.ok).length;
  int get failed => total - passed;

  /// 所有需要人看的风险（空数据、业务错误、限流、鉴权失败…）。
  List<ProbeResult> get warnings =>
      results.where((r) => !r.ok || r.risks.isNotEmpty).toList();

  bool get healthy => warnings.isEmpty;

  Map<String, Object?> toJson() => {
    'started_at': startedAt.toIso8601String(),
    'total': total,
    'passed': passed,
    'failed': failed,
    'healthy': healthy,
    'probes': results.map((r) => r.toJson()).toList(),
  };

  String toMarkdown() {
    final l10n = L10n.current;
    final buffer = StringBuffer()
      ..writeln(l10n.coreInfraProbeReportHeader)
      ..writeln('| --- | --- | ---: | ---: | --- |');
    for (final result in results) {
      buffer.writeln(
        '| ${result.targetId} | ${result.summary} | ${result.sampleCount} | '
        '${result.latencyMs}ms | ${result.risks.isEmpty ? '-' : result.risks.join('；')} |',
      );
    }
    buffer.writeln();
    buffer.writeln(
      l10n.coreInfraProbeReportSummary(passed, total, warnings.length),
    );
    return buffer.toString();
  }
}

/// 跑单条探针：调用 [fetch] 并分析。异常被吞进结果，不向调用方抛出。
Future<ProbeResult> runProbe(ProbeTarget target, ProbeFetcher fetch) async {
  final stopwatch = Stopwatch()..start();
  ProbeFetch fetched;
  try {
    fetched = await fetch(target);
  } catch (error) {
    fetched = ProbeFetch(error: error.toString());
  }
  stopwatch.stop();
  return analyzeProbe(
    targetId: target.id,
    description: target.description,
    markerKey: target.markerKey,
    payload: fetched.payload,
    statusCode: fetched.statusCode,
    error: fetched.error,
    latencyMs: stopwatch.elapsedMilliseconds,
    at: DateTime.now(),
  );
}

/// 顺序跑完全部探针（默认不中断，一次看全量问题）。
Future<ProbeReport> runProbes(
  List<ProbeTarget> targets,
  ProbeFetcher fetch, {
  bool stopOnFailure = false,
}) async {
  final startedAt = DateTime.now();
  final results = <ProbeResult>[];
  for (final target in targets) {
    final result = await runProbe(target, fetch);
    results.add(result);
    if (stopOnFailure && !result.ok) break;
  }
  return ProbeReport(results: results, startedAt: startedAt);
}

/// 进程退出码：全部通过返回 0，否则 1（供定时任务/CI 使用）。
int probeExitCode(ProbeReport report) => report.healthy ? 0 : 1;
