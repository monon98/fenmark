import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:fin_pulse/app/theme/app_theme.dart';
import 'package:fin_pulse/core/di/providers.dart';
import 'package:fin_pulse/core/network/hithink_client.dart';
import 'package:fin_pulse/features/market/presentation/special_data_pages.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/stub_adapter.dart';

void main() {
  testWidgets('异动监控：当前与历史切换，监控中标记与总数', (tester) async {
    final adapter = StubAdapter((options) async {
      expect(options.path, '/api/a-share/special-data/abnormal-monitor-list');
      final state = options.queryParameters['state'];
      final items = state == 'history'
          ? [
              {
                'thscode': '600519.SH',
                'name': '贵州茅台',
                'start_date_ms': 1764000000000,
                'end_date_ms': 1764604800000,
                'monitor_type': 1,
                'monitor_label': '严重异动',
              },
            ]
          : [
              {
                'thscode': '002065.SZ',
                'name': '东华软件',
                'start_date_ms': 1764000000000,
                'end_date_ms': null,
                'monitor_type': 2,
                'monitor_label': '重点监控',
              },
            ];
      return ResponseBody.fromString(
        jsonEncode({
          'code': 0,
          'message': 'ok',
          'request_id': 'req-test',
          'data': {
            'item': items,
            'pagination': {
              'page': 1,
              'size': 30,
              'total': items.length,
              'has_next': false,
            },
          },
        }),
        200,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    });
    final client = HithinkFinanceClient(
      dio: Dio(BaseOptions(baseUrl: 'https://api.example.com'))
        ..httpClientAdapter = adapter,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [hithinkClientProvider.overrideWithValue(client)],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const AbnormalMonitorPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('东华软件'), findsOneWidget);
    expect(find.text('重点监控 · 监控中'), findsOneWidget);
    expect(find.text('共 1 条'), findsOneWidget);

    await tester.tap(find.text('历史'));
    await tester.pumpAndSettle();

    expect(find.text('贵州茅台'), findsOneWidget);
    expect(find.text('严重异动'), findsOneWidget);
  });
}
