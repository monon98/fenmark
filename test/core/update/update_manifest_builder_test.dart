import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../../tool/update_manifest_builder.dart';

void main() {
  const changelog = '''
# 更新日志

## [Unreleased]

- 未发布

## [0.1.1] - 2026-12-20

### 修复

- 修复 **更新** 问题，见 [说明](https://example.com)
- 优化 `下载`

## [0.1.0]

- 初始版本
''';

  test('提取纯文本更新说明', () {
    final notes = extractReleaseNotes(changelog, '0.1.1');
    expect(notes, contains('• 修复 更新 问题，见 说明'));
    expect(notes, contains('• 优化 下载'));
    expect(notes, isNot(contains('初始版本')));
    expect(notes, isNot(contains('##')));
  });

  test('生成清单：校验和/大小/仓库地址/发布时间', () async {
    final dir = await Directory.systemTemp.createTemp('fenmark_manifest_');
    addTearDown(() => dir.delete(recursive: true));
    for (final abi in ['arm64-v8a', 'armeabi-v7a', 'x86_64']) {
      await File('${dir.path}/Fenmark_0.1.1_app-$abi-release.apk')
          .writeAsBytes(List<int>.filled(32, 1));
    }
    final json = await buildUpdateManifestJson(
      version: '0.1.1',
      tag: 'v0.1.1',
      build: 12,
      repository: 'monon98/fenmark',
      distDir: dir,
      changelog: changelog,
      publishedAt: DateTime.utc(2026, 12, 20),
    );
    final data = jsonDecode(json) as Map<String, dynamic>;
    expect(data['schemaVersion'], 1);
    expect(data['version'], '0.1.1');
    expect(data['build'], 12);
    expect(data['publishedAt'], '2026-12-20T00:00:00.000Z');
    expect(
      data['releaseUrl'],
      'https://github.com/monon98/fenmark/releases/tag/v0.1.1',
    );
    final apks = data['apks'] as List<dynamic>;
    expect(apks, hasLength(3));
    final first = apks.first as Map<String, dynamic>;
    expect(first['abi'], 'arm64-v8a');
    expect(first['size'], 32);
    expect(first['sha256'], matches(RegExp(r'^[0-9a-f]{64}$')));
    expect(
      first['url'],
      'https://github.com/monon98/fenmark/releases/download/'
      'v0.1.1/Fenmark_0.1.1_app-arm64-v8a-release.apk',
    );
  });

  test('缺少任一 ABI APK / CHANGELOG 章节 / tag 不匹配时报错', () async {
    final dir = await Directory.systemTemp.createTemp('fenmark_manifest_');
    addTearDown(() => dir.delete(recursive: true));
    await File('${dir.path}/Fenmark_0.1.1_app-arm64-v8a-release.apk')
        .writeAsBytes(<int>[1]);
    await expectLater(
      buildUpdateManifestJson(
        version: '0.1.1',
        tag: 'v0.1.1',
        build: 1,
        repository: 'monon98/fenmark',
        distDir: dir,
        changelog: changelog,
      ),
      throwsA(isA<UpdateManifestBuildException>()),
    );
    expect(
      () => extractReleaseNotes(changelog, '9.9.9'),
      throwsA(isA<UpdateManifestBuildException>()),
    );
    await expectLater(
      buildUpdateManifestJson(
        version: '0.1.1',
        tag: 'v0.1.2',
        build: 1,
        repository: 'monon98/fenmark',
        distDir: dir,
        changelog: changelog,
      ),
      throwsA(isA<UpdateManifestBuildException>()),
    );
  });
}
