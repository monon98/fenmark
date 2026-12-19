import 'dart:convert';

import 'package:fenmark/core/update/update_manifest.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, Object?> _valid({
  String version = '1.2.3',
  String? tag,
  String? releaseUrl,
  String? apkUrl,
  String apkName = 'Fenmark_1.2.3_app-arm64-v8a-release.apk',
}) => <String, Object?>{
  'schemaVersion': 1,
  'version': version,
  'tag': tag ?? 'v$version',
  'build': 7,
  'publishedAt': '2026-12-18T00:00:00Z',
  'notes': 'notes',
  'releaseUrl':
      releaseUrl ?? 'https://github.com/monon98/fenmark/releases/tag/v$version',
  'apks': [
    {
      'abi': 'arm64-v8a',
      'name': apkName,
      'url':
          apkUrl ??
          'https://github.com/monon98/fenmark/releases/download/'
              'v$version/$apkName',
      'size': 1024,
      'sha256': 'a' * 64,
    },
  ],
};

void main() {
  const repository = 'monon98/fenmark';

  UpdateManifest parse(Map<String, Object?> value) =>
      UpdateManifest.parse(jsonEncode(value), repository: repository);

  test('解析合法清单并按设备 ABI 顺序选择', () {
    final value = _valid();
    (value['apks'] as List).add({
      'abi': 'x86_64',
      'name': 'Fenmark_1.2.3_app-x86_64-release.apk',
      'url':
          'https://github.com/monon98/fenmark/releases/download/'
          'v1.2.3/Fenmark_1.2.3_app-x86_64-release.apk',
      'size': 2048,
      'sha256': 'b' * 64,
    });
    final manifest = parse(value);
    expect(manifest.version, '1.2.3');
    expect(manifest.apks, hasLength(2));
    expect(manifest.selectApk(['x86_64', 'arm64-v8a'])?.abi, 'x86_64');
    expect(manifest.selectApk(['armeabi-v7a']), isNull);
    expect(manifest.selectApk(['mips']), isNull);
    expect(manifest.selectApk(<String>[]), isNull);
  });

  test('拒绝非 GitHub https / 非白名单仓库 / tag 不匹配', () {
    expect(
      () => parse(
        _valid(
          apkUrl:
              'http://github.com/monon98/fenmark/releases/download/'
              'v1.2.3/Fenmark_1.2.3_app-arm64-v8a-release.apk',
        ),
      ),
      throwsA(isA<UpdateManifestFormatException>()),
    );
    expect(
      () => parse(
        _valid(
          apkUrl:
              'https://github.com/other/fenmark/releases/download/'
              'v1.2.3/Fenmark_1.2.3_app-arm64-v8a-release.apk',
        ),
      ),
      throwsA(isA<UpdateManifestFormatException>()),
    );
    expect(
      () => parse(
        _valid(
          releaseUrl: 'https://github.com/monon98/fenmark/releases/tag/v9.9.9',
        ),
      ),
      throwsA(isA<UpdateManifestFormatException>()),
    );
    expect(
      () => parse(
        _valid(
          apkUrl:
              'https://github.com/monon98/fenmark/releases/download/'
              'v9.9.9/Fenmark_1.2.3_app-arm64-v8a-release.apk',
        ),
      ),
      throwsA(isA<UpdateManifestFormatException>()),
    );
  });

  test('拒绝非法 schema、版本、tag、sha 与文件名不匹配', () {
    final cases = <Map<String, Object?>>[
      _valid()..['schemaVersion'] = 2,
      _valid(version: '1.2')..['tag'] = 'v1.2',
      _valid()..['tag'] = 'v1.2.4',
      _valid(
        apkUrl: 'https://github.com/monon98/fenmark/releases/download/v1.2.3/other.apk',
      ),
      _valid()..['apks'] = const <Object>[],
      _valid()
        ..['apks'] = [
          {
            'abi': 'arm64-v8a',
            'name': 'x.apk',
            'url':
                'https://github.com/monon98/fenmark/releases/download/'
                'v1.2.3/x.apk',
            'size': 1,
            'sha256': 'bad',
          },
        ],
    ];
    for (final value in cases) {
      expect(
        () => parse(value),
        throwsA(isA<UpdateManifestFormatException>()),
        reason: jsonEncode(value),
      );
    }
  });

  test('semver 比较只比较 major.minor.patch', () {
    expect(compareAppVersions('0.10.0', '0.9.9'), greaterThan(0));
    expect(compareAppVersions('1.0.0', '0.99.99'), greaterThan(0));
    expect(compareAppVersions('0.1.0', '0.1.0'), 0);
    expect(compareAppVersions('0.1.0', '0.1.1'), lessThan(0));
  });
}
