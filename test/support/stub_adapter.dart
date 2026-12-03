import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

/// 极简 `HttpClientAdapter` 桩：按请求返回预置 JSON。
///
/// 用于在不引入额外 mock 依赖的前提下覆盖 HTTP 层的信封解析、查询参数与错误映射。
class StubAdapter implements HttpClientAdapter {
  StubAdapter(this.handler);

  final Future<Object?> Function(RequestOptions options) handler;

  /// 记录所有发出的请求，供断言路径与查询参数。
  final List<RequestOptions> requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final result = await handler(options);
    if (result is ResponseBody) {
      return result;
    }
    return ResponseBody.fromString(
      jsonEncode(result),
      200,
      headers: <String, List<String>>{
        Headers.contentTypeHeader: <String>[Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
