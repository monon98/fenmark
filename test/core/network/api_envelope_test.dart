import 'package:fin_pulse/core/error/app_error.dart';
import 'package:fin_pulse/core/network/api_envelope.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ApiEnvelope.parse', () {
    test('code=0 且 data 为 Map 时正常返回', () {
      final envelope = ApiEnvelope.parse<Map<String, dynamic>>({
        'code': 0,
        'message': 'ok',
        'request_id': 'req-1',
        'data': {'timestamp': 1700000000000, 'item': <Object>[]},
      }, (raw) => Map<String, dynamic>.from(raw as Map));

      expect(envelope.isSuccess, isTrue);
      expect(envelope.requestId, 'req-1');
      expect(envelope.data?['timestamp'], 1700000000000);
    });

    test('业务错误码映射为 BusinessError 并保留 message', () {
      expect(
        () => ApiEnvelope.parse<Map<String, dynamic>>({
          'code': 3001,
          'message': '参数不合法',
          'data': null,
        }, (raw) => Map<String, dynamic>.from(raw as Map)),
        throwsA(
          isA<AppException>().having(
            (e) => e.error,
            'error',
            isA<BusinessError>()
                .having((e) => e.code, 'code', 3001)
                .having((e) => e.message, 'message', '参数不合法'),
          ),
        ),
      );
    });

    test('code=2003（Key 无效/吊销）映射为 AuthError', () {
      expect(
        () => ApiEnvelope.parse<Map<String, dynamic>>({
          'code': 2003,
          'message': 'Invalid or revoked API key',
          'request_id': 'req-2',
          'data': null,
        }, (raw) => Map<String, dynamic>.from(raw as Map)),
        throwsA(
          isA<AppException>().having(
            (e) => e.error,
            'error',
            isA<AuthError>().having((e) => e.code, 'code', 2003),
          ),
        ),
      );
    });
    test('空 data 且未允许时抛 EmptyDataError', () {
      expect(
        () => ApiEnvelope.parse<List<dynamic>>({
          'code': 0,
          'message': 'ok',
          'data': null,
        }, (raw) => raw as List<dynamic>),
        throwsA(
          isA<AppException>().having(
            (e) => e.error,
            'error',
            isA<EmptyDataError>(),
          ),
        ),
      );
    });

    test('非 Map 负载视为未知错误', () {
      expect(
        () => ApiEnvelope.parse<Map<String, dynamic>>('bad', (raw) => {}),
        throwsA(isA<AppException>()),
      );
    });
  });
}
