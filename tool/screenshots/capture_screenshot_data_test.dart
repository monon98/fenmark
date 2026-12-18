import 'dart:io';

import 'package:dio/dio.dart';
import 'package:fenmark/core/config/app_config.dart';
import 'package:fenmark/core/network/hithink_client.dart';
import 'package:flutter_test/flutter_test.dart';

import 'screenshot_data.dart';

/// 阶段 1：真实抓取截图快照（手动执行，不进默认 `flutter test`）。
///
/// 运行：
///   dart.exe D:/Software/flutter/bin/cache/flutter_tools.snapshot test \
///     tool/screenshots/capture_screenshot_data_test.dart
///
/// Key 从 `tmp/hithink_key.txt` 读取（`tmp/` 已忽略，禁止提交）；快照写到
/// `tmp/screenshots/snapshot.json`，同样不入库。生成阶段只读该快照、不联网。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('抓取真实截图数据到本地快照', () async {
    final keyFile = File('tmp/hithink_key.txt');
    final key = keyFile.existsSync()
        ? keyFile.readAsStringSync().trim()
        : AppConfig.devApiKey;
    if (key.isEmpty) {
      fail('缺少 API Key：请在 tmp/hithink_key.txt 写入本机 Key（不入库）');
    }

    // flutter_test 默认把所有 HttpClient 请求替换为 400；这是手动抓取工具，
    // 显式恢复真实网络。
    HttpOverrides.global = null;

    final recorder = ScreenshotRecorder();
    final dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        sendTimeout: AppConfig.sendTimeout,
        headers: <String, dynamic>{
          AppConfig.apiKeyHeader: key,
          Headers.acceptHeader: Headers.jsonContentType,
        },
      ),
    )..interceptors.add(recorder);
    final client = HithinkFinanceClient(dio: dio);
    final asOf = DateTime.now();
    final data = await fetchScreenshotData(client, asOf: asOf);

    final snapshot = ScreenshotSnapshot(
      capturedAt: asOf,
      responses: recorder.responses,
    );
    snapshot.save(File(kScreenshotSnapshotPath));

    // 防呆：打印关键信息便于核对；不输出 API Key / 请求头。
    // ignore: avoid_print
    print(
      'snapshot: $kScreenshotSnapshotPath '
      '(${snapshot.responses.length} responses, ${File(kScreenshotSnapshotPath).lengthSync()} bytes) '
      'asOf=${asOf.toIso8601String()} '
      'indexQuotes=${data.indexQuotes.length} '
      'stockBars=${data.stockBars.length} '
      'fundBars=${data.fundPriceKlines.length} '
      'fundNav=${data.fundNav.points.length} '
      'hotNews=${data.hotNews.articles.length} '
      'flash=${data.flashItems.length}',
    );
  }, timeout: const Timeout(Duration(minutes: 3)));
}
