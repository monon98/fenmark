import 'package:flutter/foundation.dart';

import '../../../core/models/instrument.dart';
import '../../../core/network/hithink_client.dart';

/// 场内基金（ETF / LOF）全量代码表。
///
/// `meta/tickers/list` 每页最多 10000 条，全表约 7.9 万条；这里翻页到末尾，
/// 只保留 [AssetType.fund]，结果缓存 6 小时（同一容器内复用）。
class FundUniverseRepository {
  FundUniverseRepository({
    required HithinkFinanceClient client,
    int pageSize = 10000,
  }) : _client = client,
       _pageSize = pageSize;

  final HithinkFinanceClient _client;
  final int _pageSize;

  static const int _maxOffset = 200000;
  static const Duration _ttl = Duration(hours: 6);

  List<Instrument>? _cache;
  DateTime? _cachedAt;
  Future<List<Instrument>>? _inflight;

  /// 场内基金列表（ETF/LOF/REITs，均映射为 [AssetType.fund]）。
  Future<List<Instrument>> tradedFunds() {
    final cache = _cache;
    final at = _cachedAt;
    if (cache != null && at != null && DateTime.now().difference(at) < _ttl) {
      return Future<List<Instrument>>.value(cache);
    }
    return _inflight ??= _load().whenComplete(() => _inflight = null);
  }

  Future<List<Instrument>> _load() async {
    final funds = <Instrument>[];
    var offset = 0;
    while (offset < _maxOffset) {
      final page = await _client.fetchTickerList(
        limit: _pageSize,
        offset: offset,
      );
      funds.addAll(page.where((item) => item.assetType == AssetType.fund));
      if (page.length < _pageSize) {
        break;
      }
      offset += _pageSize;
    }
    debugPrint('[fund-universe] 场内基金 ${funds.length} 只');
    _cache = funds;
    _cachedAt = DateTime.now();
    return funds;
  }
}
