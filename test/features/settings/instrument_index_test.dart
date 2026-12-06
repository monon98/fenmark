import 'package:dio/dio.dart';
import 'package:fin_pulse/core/data/instrument_repository.dart';
import 'package:fin_pulse/core/di/providers.dart';
import 'package:fin_pulse/core/models/instrument.dart';
import 'package:fin_pulse/core/network/hithink_client.dart';
import 'package:fin_pulse/core/storage/app_database.dart';
import 'package:fin_pulse/features/settings/application/instrument_index_controller.dart';
import 'package:fin_pulse/features/settings/application/settings_providers.dart';
import 'package:fin_pulse/features/settings/data/settings_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// 只实现目录分页的假客户端：第一页 3 条（小于页大小即视为最后一页）。
class _CatalogClient extends HithinkFinanceClient {
  _CatalogClient() : super(dio: Dio());

  int calls = 0;

  @override
  Future<List<Instrument>> fetchTickerCatalogPage({
    int limit = 10000,
    int offset = 0,
  }) async {
    calls++;
    if (offset > 0) {
      return const <Instrument>[];
    }
    return const <Instrument>[
      Instrument(
        thscode: '600519.SH',
        ticker: '600519',
        name: '贵州茅台',
        assetType: AssetType.stock,
        sourceAssetType: 'a-share',
      ),
      Instrument(
        thscode: '510300.SH',
        ticker: '510300',
        name: '沪深300ETF',
        assetType: AssetType.fund,
        sourceAssetType: 'fund-etf',
      ),
      Instrument(
        thscode: '885000.TI',
        ticker: '885000',
        name: '测试板块',
        assetType: AssetType.marketIndex,
        sourceAssetType: 'a-share-index',
      ),
    ];
  }
}

void main() {
  sqfliteFfiInit();

  test('开启后自动构建，写库并标记完成，本地可按名称/类型搜索', () async {
    final database = AppDatabase(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    final client = _CatalogClient();
    final container = ProviderContainer(
      overrides: [
        appDatabaseProvider.overrideWithValue(database),
        hithinkClientProvider.overrideWithValue(client),
        instrumentRepositoryProvider.overrideWith(
          (ref) => InstrumentRepository(client: client, database: database),
        ),
        settingsStoreProvider.overrideWithValue(SettingsStore(database)),
      ],
    );
    addTearDown(container.dispose);

    final notifier = container.read(instrumentIndexProvider.notifier);
    expect((await notifier.future).ready, isFalse);

    await notifier.setEnabled(true);
    final state = container.read(instrumentIndexProvider).valueOrNull!;
    expect(state.ready, isTrue);
    expect(state.count, 3);
    expect(state.progress, 1);
    expect(client.calls, greaterThan(0));

    final settings = SettingsStore(database);
    expect(
      await settings.readInt(InstrumentIndexController.builtAtKey),
      isNotNull,
    );

    final repository = container.read(instrumentRepositoryProvider);
    final byName = await repository.searchLocal('茅台');
    expect(byName.single.thscode, '600519.SH');
    expect(byName.single.typeLabel, 'A股');
    final byType = await repository.searchLocal('510300');
    expect(byType.single.sourceAssetType, 'fund-etf');
    expect(byType.single.typeLabel, 'ETF');
  });
}
