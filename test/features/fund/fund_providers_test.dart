import 'package:dio/dio.dart';
import 'package:fin_pulse/core/di/providers.dart';
import 'package:fin_pulse/core/error/app_error.dart';
import 'package:fin_pulse/core/models/quote.dart';
import 'package:fin_pulse/core/network/hithink_client.dart';
import 'package:fin_pulse/features/fund/application/fund_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 只覆写基金快照的假客户端；其余方法不会被这些用例调用。
class _FakeClient extends HithinkFinanceClient {
  _FakeClient(this.behavior) : super(dio: Dio());

  final Future<Quote?> Function() behavior;

  @override
  Future<Quote?> fetchFundSnapshot(String thscode) => behavior();
}

void main() {
  test('场外基金 3004「无行情」→ 返回 null，不整页报错', () async {
    final container = ProviderContainer(
      overrides: [
        hithinkClientProvider.overrideWithValue(
          _FakeClient(
            () async => throw const AppException(
              BusinessError(
                code: 3004,
                message: 'This fund does not support market data',
              ),
            ),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    final value = await container.read(
      fundSnapshotProvider('012619.OF').future,
    );
    expect(value, isNull);
  });

  test('其它业务错误仍然上抛', () async {
    final container = ProviderContainer(
      overrides: [
        hithinkClientProvider.overrideWithValue(
          _FakeClient(
            () async => throw const AppException(
              BusinessError(code: 5001, message: 'boom'),
            ),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    await expectLater(
      container.read(fundSnapshotProvider('510300.SH').future),
      throwsA(isA<AppException>()),
    );
  });
}
