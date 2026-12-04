import 'dart:convert';
import 'dart:io';

import 'package:fin_pulse/core/push/probe_result.dart';
import 'package:fin_pulse/core/push/probe_runner.dart';
import 'package:fin_pulse/core/push/probe_targets.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _fixture(String name) =>
    jsonDecode(File('test/fixtures/api/$name').readAsStringSync())
        as Map<String, dynamic>;

ProbeResult _analyze(
  Map<String, dynamic>? payload, {
  int? statusCode,
  String? error,
  String markerKey = 'thscode',
}) => analyzeProbe(
  targetId: 'probe',
  description: '测试探针',
  markerKey: markerKey,
  payload: payload,
  statusCode: statusCode,
  error: error,
  latencyMs: 42,
);

void main() {
  group('analyzeProbe', () {
    test('有真实样本时通过并统计条数', () {
      final result = _analyze(_fixture('snapshot_ok.json'));
      expect(result.ok, isTrue);
      expect(result.markerFound, isTrue);
      expect(result.emptyDataset, isFalse);
      expect(result.sampleCount, 2);
      expect(result.code, 0);
      expect(result.risks, isEmpty);
      expect(result.summary, contains('样本 2 条'));
    });

    test('code=0 但集合为空 → 静默空数据，不算通过', () {
      final result = _analyze({
        'code': 0,
        'message': 'success',
        'data': {'item': []},
      });
      expect(result.ok, isFalse);
      expect(result.emptyDataset, isTrue);
      expect(result.emptyReason, contains('thscode'));
      expect(result.summary, contains('空数据'));
    });

    test('限流业务码归入风险', () {
      final result = _analyze(_fixture('error_rate_limit.json'));
      expect(result.code, 429);
      expect(result.risks.join(), contains('限流'));
      expect(result.ok, isFalse);
    });

    test('参数错误业务码归入风险', () {
      final result = _analyze(_fixture('error_missing_param.json'));
      expect(result.risks.join(), contains('参数错误'));
    });

    test('HTTP 400 提示 URL 过长', () {
      final result = _analyze(null, statusCode: 400, error: 'HTTP 400');
      expect(result.risks.join(), contains('URL 过长'));
    });

    test('HTTP 403 归类为鉴权失败', () {
      final result = _analyze(null, statusCode: 403, error: 'HTTP 403');
      expect(result.risks.join(), contains('鉴权'));
    });

    test('端内专用接口 2004 单独说明', () {
      final result = _analyze({'code': 2004, 'message': '端内专用'});
      expect(result.risks.join(), contains('端内专用'));
    });

    test('标记字段存在但值为空字符串时仍视为无数据', () {
      final result = _analyze({
        'code': 0,
        'data': {
          'item': [
            {'thscode': ''},
          ],
        },
      });
      expect(result.markerFound, isFalse);
      expect(result.ok, isFalse);
    });
  });

  group('runProbes', () {
    test('按顺序汇总，异常不中断并计入失败', () async {
      final report = await runProbes(kProbeTargets.sublist(0, 2), (
        target,
      ) async {
        if (target.id == 'index_snapshot') {
          throw StateError('boom');
        }
        return const ProbeFetch(
          payload: {
            'code': 0,
            'data': {
              'item': [
                {'thscode': '600519.SH'},
              ],
            },
          },
        );
      });
      expect(report.total, 2);
      expect(report.passed, 1);
      expect(report.failed, 1);
      expect(report.healthy, isFalse);
      expect(report.warnings.single.targetId, 'index_snapshot');
    });

    test('stopOnFailure 在第一条失败后终止', () async {
      final calls = <String>[];
      final report = await runProbes(kProbeTargets.sublist(0, 3), (
        target,
      ) async {
        calls.add(target.id);
        return const ProbeFetch(error: 'network');
      }, stopOnFailure: true);
      expect(calls, ['quote_snapshot']);
      expect(report.total, 1);
    });

    test('报告 markdown 含每个探针行与汇总', () async {
      final report = await runProbes(
        kProbeTargets.sublist(0, 2),
        (target) async => const ProbeFetch(
          payload: {
            'code': 0,
            'data': {
              'item': [
                {'thscode': '600519.SH'},
              ],
            },
          },
        ),
      );
      final markdown = report.toMarkdown();
      expect(markdown, contains('quote_snapshot'));
      expect(markdown, contains('通过 2 / 2'));
      expect(probeExitCode(report), 0);
    });

    test('空数据会让退出码变成 1', () async {
      final report = await runProbes(
        kProbeTargets.sublist(0, 1),
        (target) async => const ProbeFetch(
          payload: {
            'code': 0,
            'data': {'item': []},
          },
        ),
      );
      expect(probeExitCode(report), 1);
      expect(report.toJson()['healthy'], isFalse);
    });
  });

  test('探针清单包含所有实时数据源且字段唯一', () {
    final ids = kProbeTargets.map((t) => t.id).toSet();
    expect(ids.length, kProbeTargets.length);
    expect(
      ids,
      containsAll(['quote_snapshot', 'news_hot_list', 'fund_holdings']),
    );
    for (final target in kProbeTargets) {
      expect(target.markerKey, isNotEmpty);
      expect(target.path, startsWith('/api/'));
    }
  });
}
