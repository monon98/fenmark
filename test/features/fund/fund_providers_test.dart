import 'package:dio/dio.dart';
import 'package:fenmark/core/di/providers.dart';
import 'package:fenmark/core/error/app_error.dart';
import 'package:fenmark/core/models/quote.dart';
import 'package:fenmark/core/network/hithink_client.dart';
import 'package:fenmark/features/fund/application/fund_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// 只覆写基金快照的假客户端；其余方法不会被这些用例调用。
class _FakeClient extends HithinkFinanceClient {
  _FakeClient(this.behavior) : super(dio: Dio());

  final Future<Quote?> Function() behavior;

  @override
  Future<Quote?> fetchFundSnapshot(String thscode) => behavior();
}

class _SequenceClient extends HithinkFinanceClient {
  _SequenceClient(this.behaviors) : super(dio: Dio());

  final List<Future<Quote?> Function()> behaviors;
  int calls = 0;

  @override
  Future<Quote?> fetchFundSnapshot(String thscode) {
    final index = calls++;
    final safeIndex = index < behaviors.length ? index : behaviors.length - 1;
    return behaviors[safeIndex]();
  }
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

  test('场内基金快照自动刷新取新值，失败保留旧行情', () async {
    var step = 0;
    final client = _SequenceClient([
      () async {
        step++;
        return const Quote(thscode: '510300.SH', lastPrice: 4.0);
      },
      () async {
        step++;
        return const Quote(thscode: '510300.SH', lastPrice: 4.1);
      },
      () async {
        step++;
        throw const AppException(NetworkError());
      },
    ]);
    final container = ProviderContainer(
      overrides: [hithinkClientProvider.overrideWithValue(client)],
    );
    addTearDown(container.dispose);

    final provider = fundSnapshotProvider('510300.SH');
    final sub = container.listen(provider, (_, _) {});
    addTearDown(sub.close);

    final first = await container.read(provider.future);
    expect(first?.lastPrice, 4.0);
    expect(step, 1);

    await container.read(provider.notifier).refreshQuotes();
    expect(container.read(provider).valueOrNull?.lastPrice, 4.1);
    expect(step, 2);

    // 刷新失败：保留旧行情，不置为错误态。
    await container.read(provider.notifier).refreshQuotes();
    expect(container.read(provider).valueOrNull?.lastPrice, 4.1);
    expect(step, 3);
  });

  test('场外基金（快照为 null）自动刷新不发请求', () async {
    final client = _SequenceClient([
      () async => throw const AppException(
        BusinessError(code: 3004, message: 'no market data'),
      ),
    ]);
    final container = ProviderContainer(
      overrides: [hithinkClientProvider.overrideWithValue(client)],
    );
    addTearDown(container.dispose);

    final provider = fundSnapshotProvider('012619.OF');
    final sub = container.listen(provider, (_, _) {});
    addTearDown(sub.close);

    expect(await container.read(provider.future), isNull);
    expect(client.calls, 1);

    await container.read(provider.notifier).refreshQuotes();
    expect(client.calls, 1);
  });
}
