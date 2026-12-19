import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:fenmark/core/update/app_update_service.dart';
import 'package:fenmark/core/update/update_manifest.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) => handler(options);

  @override
  void close({bool force = false}) {}
}

void main() {
  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('fenmark_service_');
  });
  tearDown(() async {
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  String manifestJson() => jsonEncode(<String, Object?>{
    'schemaVersion': 1,
    'version': '0.2.0',
    'tag': 'v0.2.0',
    'build': 12,
    'notes': 'notes',
    'releaseUrl': 'https://github.com/monon98/fenmark/releases/tag/v0.2.0',
    'apks': [
      {
        'abi': 'arm64-v8a',
        'name': 'Fenmark_0.2.0_app-arm64-v8a-release.apk',
        'url':
            'https://github.com/monon98/fenmark/releases/download/'
            'v0.2.0/Fenmark_0.2.0_app-arm64-v8a-release.apk',
        'size': 4,
        'sha256': 'a' * 64,
      },
    ],
  });

  Dio dioWith(_FakeAdapter adapter) => Dio()..httpClientAdapter = adapter;

  test('拉取并解析清单；非法 JSON / HTTP 错误抛 UpdateCheckException', () async {
    final ok = DioAppUpdateService(
      dio: dioWith(
        _FakeAdapter(
          (options) async => ResponseBody.fromBytes(
            utf8.encode(manifestJson()),
            200,
            headers: {
              Headers.contentTypeHeader: ['application/json'],
            },
          ),
        ),
      ),
    );
    final manifest = await ok.fetchManifest();
    expect(manifest.version, '0.2.0');

    final invalid = DioAppUpdateService(
      dio: dioWith(
        _FakeAdapter(
          (options) async =>
              ResponseBody.fromBytes(utf8.encode('not json'), 200),
        ),
      ),
    );
    await expectLater(
      invalid.fetchManifest(),
      throwsA(isA<UpdateCheckException>()),
    );

    final notFound = DioAppUpdateService(
      dio: dioWith(
        _FakeAdapter(
          (options) async => ResponseBody.fromBytes(utf8.encode('no'), 404),
        ),
      ),
    );
    await expectLater(
      notFound.fetchManifest(),
      throwsA(isA<UpdateCheckException>()),
    );
  });

  test('流式下载：写 part → 校验 SHA-256 → 改名，报告进度', () async {
    final bytes = List<int>.generate(200 * 1024, (i) => i % 251);
    final digest = sha256.convert(bytes).toString();
    final apk = UpdateApk(
      abi: 'arm64-v8a',
      name: 'Fenmark_0.2.0_app-arm64-v8a-release.apk',
      url:
          'https://github.com/monon98/fenmark/releases/download/'
          'v0.2.0/Fenmark_0.2.0_app-arm64-v8a-release.apk',
      size: bytes.length,
      sha256: digest,
    );
    final chunks = <Uint8List>[
      for (var i = 0; i < bytes.length; i += 64 * 1024)
        Uint8List.fromList(
          bytes.sublist(
            i,
            i + 64 * 1024 > bytes.length ? bytes.length : i + 64 * 1024,
          ),
        ),
    ];
    final adapter = _FakeAdapter(
      (options) async => ResponseBody(
        Stream<Uint8List>.fromIterable(chunks),
        200,
        headers: {
          Headers.contentLengthHeader: [bytes.length.toString()],
        },
      ),
    );
    final service = DioAppUpdateService(dio: dioWith(adapter));
    final target = '${tempDir.path}/${apk.name}';
    final progress = <String>[];
    final file = await service.downloadApk(
      apk: apk,
      targetPath: target,
      cancelToken: CancelToken(),
      onProgress: (received, total) => progress.add('$received/$total'),
    );
    expect(file.path, target);
    expect(await file.readAsBytes(), bytes);
    expect(progress, isNotEmpty);
    expect(progress.last, '${bytes.length}/${bytes.length}');
    expect(File('$target.part').existsSync(), isFalse);
  });

  test('下载校验失败 / 大小不符 / HTTP 错误清理 part 并抛出对应异常', () async {
    final bytes = List<int>.filled(64, 7);
    UpdateApk apkWith({required int size, required String sha}) => UpdateApk(
      abi: 'arm64-v8a',
      name: 'Fenmark_0.2.0_app-arm64-v8a-release.apk',
      url:
          'https://github.com/monon98/fenmark/releases/download/'
          'v0.2.0/Fenmark_0.2.0_app-arm64-v8a-release.apk',
      size: size,
      sha256: sha,
    );
    await expectLater(
      DioAppUpdateService(
        dio: dioWith(
          _FakeAdapter(
            (options) async => ResponseBody(
              Stream<Uint8List>.fromIterable([Uint8List.fromList(bytes)]),
              200,
            ),
          ),
        ),
      ).downloadApk(
        apk: apkWith(size: bytes.length, sha: 'b' * 64),
        targetPath: '${tempDir.path}/checksum.apk',
        cancelToken: CancelToken(),
      ),
      throwsA(isA<UpdateChecksumException>()),
    );
    expect(File('${tempDir.path}/checksum.apk.part').existsSync(), isFalse);

    await expectLater(
      DioAppUpdateService(
        dio: dioWith(
          _FakeAdapter(
            (options) async => ResponseBody(
              Stream<Uint8List>.fromIterable([Uint8List.fromList(bytes)]),
              200,
            ),
          ),
        ),
      ).downloadApk(
        apk: apkWith(size: bytes.length + 1, sha: 'a' * 64),
        targetPath: '${tempDir.path}/size.apk',
        cancelToken: CancelToken(),
      ),
      throwsA(isA<UpdateDownloadException>()),
    );
    expect(File('${tempDir.path}/size.apk.part').existsSync(), isFalse);
  });

  test('下载 HTTP 错误抛 UpdateDownloadException 并清理 part', () async {
    final bytes = List<int>.filled(32, 3);
    final apk = UpdateApk(
      abi: 'arm64-v8a',
      name: 'Fenmark_0.2.0_app-arm64-v8a-release.apk',
      url:
          'https://github.com/monon98/fenmark/releases/download/'
          'v0.2.0/Fenmark_0.2.0_app-arm64-v8a-release.apk',
      size: bytes.length,
      sha256: 'a' * 64,
    );
    final target = '${tempDir.path}/not-found.apk';
    final service = DioAppUpdateService(
      dio: dioWith(
        _FakeAdapter(
          (options) async => ResponseBody(
            Stream<Uint8List>.fromIterable([Uint8List.fromList(bytes)]),
            404,
          ),
        ),
      ),
    );
    await expectLater(
      service.downloadApk(
        apk: apk,
        targetPath: target,
        cancelToken: CancelToken(),
      ),
      throwsA(isA<UpdateDownloadException>()),
    );
    expect(File('$target.part').existsSync(), isFalse);
  });
}
