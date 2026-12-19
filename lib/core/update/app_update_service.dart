import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';

import '../config/app_config.dart';
import 'update_manifest.dart';

/// 检查更新或下载过程中的可展示错误。
class UpdateCheckException implements Exception {
  const UpdateCheckException(this.message);

  final String message;
}

class UpdateDownloadException implements Exception {
  const UpdateDownloadException(this.message);

  final String message;
}

class UpdateChecksumException implements Exception {
  const UpdateChecksumException();
}

class UpdateCancelledException implements Exception {
  const UpdateCancelledException();
}

/// 更新清单与 APK 下载能力；测试可注入 fake。
abstract class AppUpdateService {
  Future<UpdateManifest> fetchManifest();

  Future<File> downloadApk({
    required UpdateApk apk,
    required String targetPath,
    required CancelToken cancelToken,
    void Function(int received, int total)? onProgress,
  });
}

/// 通过应用内 Dio 前台下载：清单只读稳定 URL，APK 跟随 GitHub 302 重定向。
class DioAppUpdateService implements AppUpdateService {
  DioAppUpdateService({Dio? dio}) : _dio = dio ?? _buildDio();

  final Dio _dio;

  static Dio _buildDio() => Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 30),
      followRedirects: true,
      maxRedirects: 5,
      headers: <String, Object?>{
        'Accept': 'application/json',
        'User-Agent': 'Fenmark/${AppConfig.appVersion} (Android)',
      },
    ),
  );

  @override
  Future<UpdateManifest> fetchManifest() async {
    try {
      final response = await _dio.get<String>(
        AppConfig.updateManifestUrl,
        options: Options(responseType: ResponseType.plain),
      );
      final data = response.data;
      if (data == null || data.isEmpty) {
        throw const UpdateCheckException('empty manifest');
      }
      return UpdateManifest.parse(data, repository: AppConfig.updateRepository);
    } on UpdateCheckException {
      rethrow;
    } on UpdateManifestFormatException catch (error) {
      throw UpdateCheckException(error.message);
    } on DioException catch (error) {
      throw UpdateCheckException(error.message ?? 'network error');
    } on Object catch (error) {
      throw UpdateCheckException('$error');
    }
  }

  @override
  Future<File> downloadApk({
    required UpdateApk apk,
    required String targetPath,
    required CancelToken cancelToken,
    void Function(int received, int total)? onProgress,
  }) async {
    final target = File(targetPath);
    final part = File('$targetPath.part');
    IOSink? sink;
    try {
      await target.parent.create(recursive: true);
      if (await target.exists()) await target.delete();
      if (await part.exists()) await part.delete();
      final response = await _dio.get<ResponseBody>(
        apk.url,
        cancelToken: cancelToken,
        options: Options(
          responseType: ResponseType.stream,
          receiveTimeout: const Duration(minutes: 5),
          headers: const <String, Object?>{'Accept': '*/*'},
        ),
      );
      final body = response.data;
      if (body == null) {
        throw const UpdateDownloadException('empty response');
      }
      sink = part.openWrite();
      final digestSink = _DigestSink();
      final digestInput = sha256.startChunkedConversion(digestSink);
      var received = 0;
      var lastPercent = -1;
      void report() {
        final total = apk.size > 0 ? apk.size : received;
        final percent = total == 0 ? 100 : (received * 100 ~/ total);
        if (percent > lastPercent) {
          lastPercent = percent;
          onProgress?.call(received, total);
        }
      }

      report();
      await for (final Uint8List chunk in body.stream) {
        if (cancelToken.isCancelled) {
          throw const UpdateCancelledException();
        }
        received += chunk.length;
        if (received > apk.size) {
          throw const UpdateDownloadException('file size exceeded');
        }
        sink.add(chunk);
        digestInput.add(chunk);
        report();
      }
      await sink.close();
      sink = null;
      if (received != apk.size) {
        throw const UpdateDownloadException('file size mismatch');
      }
      digestInput.close();
      final actual = (digestSink.value ?? sha256.convert(const <int>[]))
          .toString();
      if (actual.toLowerCase() != apk.sha256.toLowerCase()) {
        throw const UpdateChecksumException();
      }
      await part.rename(target.path);
      onProgress?.call(received, apk.size);
      return target;
    } on UpdateDownloadException {
      await _cleanup(sink, part);
      rethrow;
    } on UpdateChecksumException {
      await _cleanup(sink, part);
      rethrow;
    } on UpdateCancelledException {
      await _cleanup(sink, part);
      rethrow;
    } on DioException catch (error) {
      await _cleanup(sink, part);
      if (CancelToken.isCancel(error)) {
        throw const UpdateCancelledException();
      }
      throw UpdateDownloadException(error.message ?? 'network error');
    } on Object catch (error) {
      await _cleanup(sink, part);
      throw UpdateDownloadException('$error');
    }
  }

  Future<void> _cleanup(IOSink? sink, File part) async {
    try {
      await sink?.close();
    } on Object {
      // 忽略关闭失败，继续删除临时文件。
    }
    try {
      if (await part.exists()) await part.delete();
    } on Object {
      // 清理失败不覆盖原始错误。
    }
  }
}

class _DigestSink implements Sink<Digest> {
  Digest? value;

  @override
  void add(Digest data) {
    value = data;
  }

  @override
  void close() {}
}
