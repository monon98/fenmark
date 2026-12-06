import 'package:fin_pulse/core/storage/token_store.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => FlutterSecureStorage.setMockInitialValues(<String, String>{}));

  test('读写清与 hasToken', () async {
    final store = TokenStore();

    expect(await store.read(), isNull);
    expect(await store.hasToken(), isFalse);

    await store.write('abc123');
    expect(await store.read(), 'abc123');
    expect(await store.hasToken(), isTrue);

    await store.clear();
    expect(await store.read(), isNull);
  });

  test('空字符串按未设置处理', () async {
    await const FlutterSecureStorage().write(
      key: TokenStore.storageKey,
      value: '',
    );
    expect(await TokenStore().read(), isNull);
  });

  test('mask 保留末 4 位；过短全部打码', () {
    expect(TokenStore.mask('12345678'), '****5678');
    expect(TokenStore.mask('1234'), '****');
    expect(TokenStore.mask('ab'), '****');
  });

  test('devFallback 在没有 dart-define 时为空', () {
    expect(TokenStore.devFallback(), isNull);
  });
}
